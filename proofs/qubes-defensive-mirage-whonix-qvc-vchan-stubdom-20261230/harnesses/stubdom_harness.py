#!/usr/bin/env python3
"""Checks for qubes-vmm-xen-stubdom-linux: audio scripts, SeaBIOS patch and
helpers/vchan-socket-proxy.c.

Usage: REPO_DIR=<qubes-vmm-xen-stubdom-linux checkout> python3 stubdom_harness.py

vchan-socket-proxy is built with AddressSanitizer and UBSan against a small
stand-in for libxenvchan, so no Xen is needed.
"""
import os
import re
import select
import socket
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])
TIMEOUT = 10

MOCK_LIBXENVCHAN = r"""
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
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

/* only used in client mode, which these checks do not start */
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
 * MOCK_EVT_FD: one byte per vchan event, MOCK_HOLD_WRITES: how many first
 * libxenvchan_write() calls find the ring full and write nothing */
static int in_fd, out_fd, evt_fd, hold_writes;

static struct libxenvchan *init_common(void) {
    in_fd = atoi(getenv("MOCK_IN_FD"));
    out_fd = atoi(getenv("MOCK_OUT_FD"));
    evt_fd = atoi(getenv("MOCK_EVT_FD"));
    if (getenv("MOCK_HOLD_WRITES"))
        hold_writes = atoi(getenv("MOCK_HOLD_WRITES"));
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
    if (hold_writes > 0) {
        hold_writes--;
        return 0;
    }
    return (int)write(out_fd, data, size);
}
"""


def sh(script, args=(), env=None, **kwargs):
    return subprocess.run(
        ["sh", "-c", script, "sh", *args],
        capture_output=True, text=True, timeout=TIMEOUT,
        env={**os.environ, **(env or {})}, **kwargs,
    )


class SetAudioVM(unittest.TestCase):
    """rootfs/qubes.SetAudioVM with a fake pactl that keeps a module list."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.tmp = Path(self._tmp.name)
        self.modules = self.tmp / "modules"
        self.modules.write_text("")
        pactl = self.tmp / "pactl"
        pactl.write_text(
            f"""#!/bin/sh
state={self.modules}
case "$1" in
load-module) echo "$2" >> "$state" ;;
unload-module)
    grep -qx "$2" "$state" || {{ echo "Failure: No such entity" >&2; exit 1; }}
    grep -vx "$2" "$state" > "$state.new"; mv "$state.new" "$state" ;;
*) ;;
esac
"""
        )
        pactl.chmod(0o755)
        self.env = {"PATH": f"{self.tmp}:{os.environ['PATH']}"}

    def run_script(self, *args):
        return subprocess.run(
            ["sh", str(REPO_DIR / "rootfs/qubes.SetAudioVM"), *args],
            capture_output=True, text=True, timeout=TIMEOUT,
            env={**os.environ, **self.env},
        )

    def test_attach_when_no_audio_qube_was_loaded(self):
        proc = self.run_script("5")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertIn("module-vchan-sink", self.modules.read_text().split())

    def test_detach_when_no_audio_qube_was_loaded(self):
        proc = self.run_script("-1")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertNotIn("module-vchan-sink", self.modules.read_text().split())

    def test_switch_between_audio_qubes(self):
        self.modules.write_text("module-vchan-sink\n")
        proc = self.run_script("7")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(self.modules.read_text().split().count("module-vchan-sink"), 1)


class InitAudiodev(unittest.TestCase):
    """The line of rootfs/init that adds audiodev= to the audio devices."""

    def audio_args(self, dm_args):
        line = next(
            l for l in (REPO_DIR / "rootfs/init").read_text().splitlines()
            if l.strip().startswith("dm_args=$(") and "audiodev=qemupa" in l
        )
        proc = sh(f'dm_args="$1"; {line}; printf "%s" "$dm_args"', [dm_args])
        self.assertEqual(proc.returncode, 0, proc.stderr)
        return proc.stdout.split("\n")

    def test_every_device_that_has_an_audiodev_property_gets_one(self):
        for model in ("hda-duplex", "ac97", "adlib", "es1370", "cs4231a", "gus", "sb16"):
            self.assertEqual(
                self.audio_args(f"-device\n{model}\n-vnc"),
                ["-device", f"{model},audiodev=qemupa", "-vnc"], model)

    def test_the_hda_controller_and_other_arguments_stay(self):
        self.assertEqual(
            self.audio_args("-device\nintel-hda\n-device\nhda-duplex"),
            ["-device", "intel-hda", "-device", "hda-duplex,audiodev=qemupa"])


class SeabiosModes(unittest.TestCase):
    def test_vbe_mode_numbers_are_unique(self):
        patch = (REPO_DIR / "qemu/patches/seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch").read_text()
        numbers = re.findall(r"^\+\s*\{\s*(0x[0-9a-f]+),", patch, re.M | re.I)
        self.assertGreater(len(numbers), 50)
        duplicates = sorted({n for n in numbers if numbers.count(n) > 1})
        self.assertEqual(duplicates, [])


class Proxy(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._build = tempfile.TemporaryDirectory()
        build = Path(cls._build.name)
        (build / "mock.c").write_text(MOCK_LIBXENVCHAN)
        cls.binary = build / "vchan-socket-proxy"
        subprocess.run(
            ["gcc", "-g", "-O1", "-Wall", "-fsanitize=address,undefined",
             str(REPO_DIR / "helpers/vchan-socket-proxy.c"), str(build / "mock.c"),
             "-o", str(cls.binary)],
            check=True,
        )

    @classmethod
    def tearDownClass(cls):
        cls._build.cleanup()

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.tmp = Path(self._tmp.name)
        # the vchan peer: data it sends, data it receives, events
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

    def start(self, *options, hold_writes=0):
        proc = subprocess.Popen(
            [str(self.binary), "--mode=server", *options, "--verbose", "0",
             "/qmp", self.socket_path],
            env={
                **os.environ,
                "ASAN_OPTIONS": "detect_leaks=0",
                "MOCK_IN_FD": str(self.proxy_in.fileno()),
                "MOCK_OUT_FD": str(self.vchan_out_w),
                "MOCK_EVT_FD": str(self.evt_r),
                "MOCK_HOLD_WRITES": str(hold_writes),
            },
            pass_fds=(self.proxy_in.fileno(), self.vchan_out_w, self.evt_r),
            stderr=subprocess.PIPE, stdout=subprocess.DEVNULL, bufsize=0,
        )
        self.addCleanup(proc.wait)
        self.addCleanup(proc.kill)
        self.addCleanup(proc.stderr.close)
        return proc

    def wait_for_log(self, proc, text):
        """Read the proxy's verbose log until a line has text in it."""
        while True:
            ready, _, _ = select.select([proc.stderr], [], [], TIMEOUT)
            self.assertTrue(ready, f"{text!r} was not logged")
            line = proc.stderr.readline().decode()
            self.assertTrue(line, f"the proxy ended before it logged {text!r}")
            if text in line:
                return

    def test_short_option_r_is_accepted(self):
        proc = subprocess.run(
            [str(self.binary), "-r", "300", "0", "/x", "-"],
            capture_output=True, text=True, timeout=TIMEOUT,
            env={**os.environ, "ASAN_OPTIONS": "detect_leaks=0"},
        )
        self.assertIn("invalid argument for --reconnect-marker", proc.stderr)

    def test_socket_eof_after_the_data_was_written(self):
        proc = self.start(hold_writes=1)
        client = self.listener.accept()[0]
        self.addCleanup(client.close)
        client.sendall(b"HELLO")
        # the first write finds the vchan ring full, so HELLO stays buffered
        self.wait_for_log(proc, "wrote 0 bytes to vchan")
        client.close()
        self.assertEqual(os.read(self.vchan_out_r, 16), b"HELLO")
        # all of it is written and no event follows: the proxy has to go on
        # and serve the next connection
        second = self.listener.accept()[0]
        second.close()

    def test_reconnect_marker_drops_data_of_the_old_session(self):
        # the ring stays full until the new peer reads: two writes find it full
        proc = self.start("--reconnect-marker=1", hold_writes=2)
        old = self.listener.accept()[0]
        self.addCleanup(old.close)
        # the marker of the first connection is skipped
        self.peer.sendall(b"\x01INIT")
        os.write(self.evt_w, b"!")
        self.assertEqual(old.recv(16), b"INIT")
        # the vchan ring is full, so this stays buffered in the proxy
        old.sendall(b"STALE")
        self.wait_for_log(proc, "wrote 0 bytes to vchan")
        # the vchan peer reconnects
        self.peer.sendall(b"\x01NEW")
        os.write(self.evt_w, b"!")
        new = self.listener.accept()[0]
        self.addCleanup(new.close)
        self.assertEqual(new.recv(16), b"NEW")
        new.sendall(b"SENTINEL")
        self.wait_for_log(proc, "from-unix: SENTINEL")
        os.write(self.evt_w, b"!")
        got = b""
        while not got.endswith(b"SENTINEL"):
            ready, _, _ = select.select([self.vchan_out_r], [], [], TIMEOUT)
            self.assertTrue(ready, f"only {got!r} reached the vchan")
            got += os.read(self.vchan_out_r, 64)
        self.assertEqual(got, b"SENTINEL")


if __name__ == "__main__":
    unittest.main(verbosity=2)
