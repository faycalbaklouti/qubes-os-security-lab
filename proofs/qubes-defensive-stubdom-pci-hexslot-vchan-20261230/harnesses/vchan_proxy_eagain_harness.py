#!/usr/bin/env python3
"""Check for helpers/vchan-socket-proxy.c of qubes-vmm-xen-stubdom-linux.

Usage: REPO_DIR=<qubes-vmm-xen-stubdom-linux checkout> python3 vchan_proxy_eagain_harness.py

The proxy is built with AddressSanitizer and UBSan against a small stand-in
for libxenvchan, so no Xen is needed. The stand-in also wraps read(), so that
the first read from the UNIX socket fails with EAGAIN, as it does when select()
reported the socket readable and another reader took the data first.
"""
import os
import select
import socket
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])
TIMEOUT = 10

MOCK = r"""
#define _GNU_SOURCE
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <xenstore.h>
#include <xenctrl.h>
#include <libxenvchan.h>

struct xs_handle *xs_open(unsigned long f) { (void)f; return (struct xs_handle *)1; }
void xs_close(struct xs_handle *h) { (void)h; }
bool xs_watch(struct xs_handle *h, const char *p, const char *t) { (void)h; (void)p; (void)t; return true; }
bool xs_write(struct xs_handle *h, xs_transaction_t t, const char *p, const void *d, unsigned int l) {
    (void)h; (void)t; (void)p; (void)d; (void)l;
    return true;
}
char **xs_read_watch(struct xs_handle *h, unsigned int *n) { (void)h; (void)n; return NULL; }
xc_interface *xc_interface_open(xentoollog_logger *a, xentoollog_logger *b, unsigned c) {
    (void)a; (void)b; (void)c;
    return NULL;
}
int xc_interface_close(xc_interface *x) { (void)x; return 0; }
int xc_domain_getinfo_single(xc_interface *x, uint32_t d, xc_domaininfo_t *i);
int xc_domain_getinfo_single(xc_interface *x, uint32_t d, xc_domaininfo_t *i) {
    (void)x; (void)d; (void)i;
    return -1;
}

/* MOCK_IN_FD: data from the vchan peer, MOCK_OUT_FD: data to the vchan peer,
 * MOCK_EVT_FD: one byte per vchan event, MOCK_EAGAIN_ONCE: the first read()
 * that is not for the event pipe fails with EAGAIN */
static int in_fd, out_fd, evt_fd;

static struct libxenvchan *init_common(void) {
    in_fd = atoi(getenv("MOCK_IN_FD"));
    out_fd = atoi(getenv("MOCK_OUT_FD"));
    evt_fd = atoi(getenv("MOCK_EVT_FD"));
    return calloc(1, sizeof(struct libxenvchan));
}
struct libxenvchan *libxenvchan_server_init(struct xentoollog_logger *l, int d, const char *p, size_t r, size_t w) {
    (void)l; (void)d; (void)p; (void)r; (void)w;
    return init_common();
}
struct libxenvchan *libxenvchan_client_init(struct xentoollog_logger *l, int d, const char *p) {
    (void)l; (void)d; (void)p;
    return init_common();
}
void libxenvchan_close(struct libxenvchan *c) { free(c); }
int libxenvchan_fd_for_select(struct libxenvchan *c) { (void)c; return evt_fd; }
int libxenvchan_is_open(struct libxenvchan *c) { (void)c; return 1; }
int libxenvchan_wait(struct libxenvchan *c) {
    char b;
    (void)c;
    if (read(evt_fd, &b, 1) <= 0)
        exit(3);
    return 0;
}
int libxenvchan_data_ready(struct libxenvchan *c) {
    char b;
    (void)c;
    return recv(in_fd, &b, 1, MSG_PEEK | MSG_DONTWAIT) > 0;
}
int libxenvchan_read(struct libxenvchan *c, void *data, size_t size) {
    ssize_t r = recv(in_fd, data, size, MSG_DONTWAIT);
    (void)c;
    return (r < 0 && errno == EAGAIN) ? 0 : (int)r;
}
int libxenvchan_write(struct libxenvchan *c, const void *data, size_t size) {
    (void)c;
    return (int)write(out_fd, data, size);
}

ssize_t __real_read(int fd, void *buf, size_t count);
ssize_t __wrap_read(int fd, void *buf, size_t count) {
    static int failed;
    if (!failed && fd != evt_fd && getenv("MOCK_EAGAIN_ONCE")) {
        failed = 1;
        errno = EAGAIN;
        return -1;
    }
    return __real_read(fd, buf, count);
}
"""


# the helper calls xc_domain_getinfo_single(), which older xenctrl.h lack
COMPAT = """
#define _GNU_SOURCE
#include <stdint.h>
#include <xenctrl.h>
int xc_domain_getinfo_single(xc_interface *xch, uint32_t domid, xc_domaininfo_t *info);
"""


class Proxy(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._build = tempfile.TemporaryDirectory()
        build = Path(cls._build.name)
        (build / "mock.c").write_text(MOCK)
        (build / "compat.h").write_text(COMPAT)
        cls.binary = build / "vchan-socket-proxy"
        subprocess.run(
            ["gcc", "-g", "-O1", "-Wall", "-Wextra", "-Werror",
             "-fsanitize=address,undefined", "-U_FORTIFY_SOURCE",
             "-Wl,--wrap=read",
             "-include", str(build / "compat.h"),
             str(REPO_DIR / "helpers/vchan-socket-proxy.c"),
             str(build / "mock.c"), "-o", str(cls.binary)],
            check=True,
        )

    @classmethod
    def tearDownClass(cls):
        cls._build.cleanup()

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.tmp = Path(self._tmp.name)
        self.peer, self.proxy_in = socket.socketpair()
        self.vchan_out_r, self.vchan_out_w = os.pipe()
        self.evt_r, self.evt_w = os.pipe()
        for fd in (self.peer, self.proxy_in):
            self.addCleanup(fd.close)
        for fd in (self.vchan_out_r, self.vchan_out_w, self.evt_r, self.evt_w):
            self.addCleanup(os.close, fd)
        self.listener = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.addCleanup(self.listener.close)
        self.socket_path = str(self.tmp / "qmp.sock")
        self.listener.bind(self.socket_path)
        self.listener.listen(4)
        self.listener.settimeout(TIMEOUT)

    def start(self, eagain):
        env = {
            **os.environ,
            "ASAN_OPTIONS": "detect_leaks=0",
            "MOCK_IN_FD": str(self.proxy_in.fileno()),
            "MOCK_OUT_FD": str(self.vchan_out_w),
            "MOCK_EVT_FD": str(self.evt_r),
        }
        if eagain:
            env["MOCK_EAGAIN_ONCE"] = "1"
        proc = subprocess.Popen(
            [str(self.binary), "--mode=server", "--verbose", "0", "/qmp",
             self.socket_path],
            env=env,
            pass_fds=(self.proxy_in.fileno(), self.vchan_out_w, self.evt_r),
            stderr=subprocess.PIPE, stdout=subprocess.DEVNULL,
        )
        self.addCleanup(proc.wait)
        self.addCleanup(proc.kill)
        self.addCleanup(proc.stderr.close)
        return proc

    def forwarded(self, proc, want):
        """Read from the vchan until want has arrived, as long as proxy lives."""
        got = b""
        while len(got) < len(want):
            ready, _, _ = select.select([self.vchan_out_r], [], [], TIMEOUT)
            self.assertTrue(ready, f"only {got!r} reached the vchan, proxy "
                            f"status {proc.poll()}")
            got += os.read(self.vchan_out_r, 64)
        self.assertEqual(got, want)

    def test_data_reaches_the_vchan_without_a_failed_read(self):
        proc = self.start(eagain=False)
        client = self.listener.accept()[0]
        self.addCleanup(client.close)
        client.sendall(b"HELLO")
        self.forwarded(proc, b"HELLO")

    def test_data_reaches_the_vchan_after_a_read_with_EAGAIN(self):
        proc = self.start(eagain=True)
        client = self.listener.accept()[0]
        self.addCleanup(client.close)
        client.sendall(b"HELLO")
        self.forwarded(proc, b"HELLO")
        self.assertIsNone(proc.poll(), "the proxy ended")


if __name__ == "__main__":
    unittest.main()
