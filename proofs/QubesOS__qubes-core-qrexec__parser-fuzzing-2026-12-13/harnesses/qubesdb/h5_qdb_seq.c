/*
 * qrexec-fuzz H5: dom0 qubesdb-daemon handling of a qube's vchan messages, with
 * state the upstream db-daemon_fuzzer does not model: a real vchan write
 * queue, a prepopulated database, local dom0 clients holding watches and
 * write queues, messages that arrive in pieces (pending-header path), both
 * values of remote_connected/multiread_requested, and dom0 client requests
 * interleaved with the qube's messages.  Oracles: ASan/UBSan, LeakSanitizer
 * per input (the dom0 daemon is long-lived), and database invariants after
 * every step.
 */
#include <errno.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "qubesdb.h"
#include "qubesdb_internal.h"
#include "buffer.h"

ssize_t u21q_read(int fd, void *buf, size_t count);
ssize_t u21q_write(int fd, const void *buf, size_t count);
int u21q_fcntl(int fd, int cmd, ...);

static const uint8_t *dp;
static size_t dn;
static const uint8_t *vp;
static size_t vn, arrived;
static const uint8_t *crp;
static size_t crn;

#define CLIENT_RW_FD 1001
#define CLIENT_RO_FD 1002

static uint8_t d8(uint8_t dflt)
{
    if (!dn)
        return dflt;
    dn--;
    return *dp++;
}

static void _Noreturn fail(const char *msg)
{
    fprintf(stderr, "U21 ORACLE FAILURE: %s\n", msg);
    abort();
}

static volatile uint8_t sink[256];

static void touch(const void *buf, size_t count)
{
    const uint8_t *b = buf;
    for (size_t i = 0; i < count; i += sizeof(sink)) {
        size_t n = count - i < sizeof(sink) ? count - i : sizeof(sink);
        memcpy((void *)sink, b + i, n);
    }
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    (void)ctrl;
    touch(data, size);
    return (int)size;
}

int libvchan_send(libvchan_t *ctrl, const void *data, size_t size)
{
    return libvchan_write(ctrl, data, size);
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size)
{
    (void)ctrl;
    if (size > vn) {
        vn = arrived = 0;
        errno = EIO;
        return -1;
    }
    memcpy(data, vp, size);
    vp += size;
    vn -= size;
    arrived = arrived > size ? arrived - size : 0;
    return (int)size;
}

int libvchan_read(libvchan_t *ctrl, void *data, size_t size)
{
    if (size > vn)
        size = vn;
    return size ? libvchan_recv(ctrl, data, size) : 0;
}

int libvchan_data_ready(libvchan_t *ctrl)
{
    (void)ctrl;
    uint8_t d = d8(0xff);
    size_t now = d == 0xff ? vn : (size_t)d * 8;
    if (now > vn)
        now = vn;
    if (now > arrived)
        arrived = now;
    return (int)arrived;
}

int libvchan_buffer_space(libvchan_t *ctrl)
{
    (void)ctrl;
    uint8_t d = d8(0xff);
    return d == 0xff ? 65536 : (d & 1 ? 0 : d * 16);
}

int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return 0; }
void libvchan_close(libvchan_t *ctrl) { (void)ctrl; }
int libvchan_is_open(libvchan_t *ctrl) { (void)ctrl; return 1; }

ssize_t u21q_read(int fd, void *buf, size_t count)
{
    if (fd != CLIENT_RW_FD && fd != CLIENT_RO_FD) {
        errno = EBADF;
        return -1;
    }
    if (count > crn)
        count = crn;
    memcpy(buf, crp, count);
    crp += count;
    crn -= count;
    return (ssize_t)count;
}

ssize_t u21q_write(int fd, const void *buf, size_t count)
{
    if (fd != CLIENT_RW_FD && fd != CLIENT_RO_FD) {
        errno = EBADF;
        return -1;
    }
    uint8_t d = d8(0xff);
    if (d != 0xff && d < 32) {
        errno = EAGAIN;
        return -1;
    }
    if (d != 0xff && d < 36) {
        errno = EPIPE;
        return -1;
    }
    size_t n = count;
    if (d != 0xff && n > (size_t)(d - 36) * 7 + 1)
        n = (size_t)(d - 36) * 7 + 1;
    touch(buf, n);
    return (ssize_t)n;
}

int u21q_fcntl(int fd, int cmd, ...)
{
    (void)fd; (void)cmd;
    return 0;
}

static const char *const dict[] = {
    "/name", "/qubes-ip", "/qubes-netvm-gateway", "/qubes-firewall/", "/qubes-firewall/10.137.0.5",
    "/qubes-service/", "/qubes-service/cups", "/a", "/a/", "/a/b", "/b", "", "/", "/qubes-keyboard",
};
#define NDICT (sizeof(dict) / sizeof(dict[0]))

static struct client clients[2];

static void check_invariants(struct db_daemon_data *d)
{
    struct qubesdb_entry *head = d->db->entries, *p;
    int n = 0;
    for (p = head->next; p != head; p = p->next) {
        if (p->next->prev != p || p->prev->next != p)
            fail("entry list links are inconsistent");
        if (!memchr(p->path, 0, QDB_MAX_PATH))
            fail("entry path not NUL-terminated");
        if (p->prev != head && strcmp(p->prev->path, p->path) >= 0)
            fail("entries not strictly sorted (duplicate or misplaced key)");
        if (p->value_len < 0 || p->value_len >= QDB_MAX_DATA)
            fail("entry value_len out of range");
        if (p->value_len && memchr(p->value, 0, (size_t)p->value_len))
            fail("entry value contains a NUL byte");
        if (++n > 1000000)
            fail("entry list does not terminate");
    }
    for (struct qubesdb_watch *w = d->db->watches; w; w = w->next) {
        if (!memchr(w->path, 0, QDB_MAX_PATH))
            fail("watch path not NUL-terminated");
        if (w->cmp_len < 0 || (size_t)w->cmp_len > strlen(w->path) + 1)
            fail("watch cmp_len longer than its path plus terminator");
        if (w->client != &clients[0] && w->client != &clients[1])
            fail("watch points to an unknown client");
    }
    if (d->vchan_buffer && buffer_datacount(d->vchan_buffer) < 0)
        fail("negative vchan write queue");
}

static void local_request(struct db_daemon_data *d, uint8_t op)
{
    static const uint8_t types[] = {
        QDB_CMD_READ, QDB_CMD_WRITE, QDB_CMD_RM, QDB_CMD_MULTIREAD, QDB_CMD_LIST, QDB_CMD_WATCH, QDB_CMD_UNWATCH,
    };
    struct {
        struct qdb_hdr hdr;
        char data[64];
    } req;
    memset(&req, 0, sizeof(req));
    req.hdr.type = types[op % 7];
    snprintf(req.hdr.path, sizeof(req.hdr.path), "%s", dict[d8(0) % NDICT]);
    size_t dlen = 0;
    if (req.hdr.type == QDB_CMD_WRITE) {
        dlen = d8(0) % sizeof(req.data);
        for (size_t i = 0; i < dlen; i++)
            req.data[i] = (char)('a' + (i % 26));
    }
    req.hdr.data_len = (uint32_t)dlen;
    crp = (const uint8_t *)&req;
    crn = sizeof(req.hdr) + dlen;
    struct client *c = &clients[(op >> 3) & 1];
    if (!handle_client_data(d, c, NULL, 0)) {
        qubesdb_remove_watch(d->db, NULL, c);
    }
    crn = 0;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    if (size < 3)
        return 0;
    size_t dlen = (size_t)(data[0] | (data[1] << 8));
    if (dlen > size - 2)
        dlen = size - 2;
    dp = data + 2;
    dn = dlen;
    vp = data + 2 + dlen;
    vn = size - 2 - dlen;
    arrived = 0;

    struct db_daemon_data d;
    memset(&d, 0, sizeof(d));
    d.remote_name = "untrusted-vm";
    d.remote_domid = 7;
    d.db = qubesdb_init(write_client_buffered);
    d.vchan = (libvchan_t *)1;
    d.vchan_buffer = buffer_create();
    d.vchan_pending_hdr.type = QDB_INVALID_CMD;

    uint8_t cfg = d8(0);
    d.remote_connected = cfg & 1;
    d.multiread_requested = (cfg >> 1) & 1;
    for (int i = 0; i < 2; i++) {
        clients[i].fd = i ? CLIENT_RO_FD : CLIENT_RW_FD;
        clients[i].can_write = !i;
        clients[i].write_queue = buffer_create();
        clients[i].next = NULL;
    }
    d.client_list = &clients[0];
    clients[0].next = &clients[1];

    static const char *const seed_keys[] = { "/name", "/qubes-ip", "/qubes-service/cups", "/a/b" };
    for (int i = 0; i < 4; i++) {
        char path[QDB_MAX_PATH], val[16];
        snprintf(path, sizeof(path), "%s", seed_keys[i]);
        snprintf(val, sizeof(val), "v%d", i);
        if (cfg & (4 << (i & 1)))
            qubesdb_write(d.db, path, val, (int)strlen(val));
    }
    uint8_t nw = d8(0) % 4;
    for (uint8_t i = 0; i < nw; i++) {
        char path[QDB_MAX_PATH];
        snprintf(path, sizeof(path), "%s", dict[d8(0) % NDICT]);
        qubesdb_add_watch(d.db, path, &clients[i & 1]);
    }
    check_invariants(&d);

    for (int steps = 0; steps < 512; steps++) {
        uint8_t op = d8(0xff);
        if (op == 0xff && vn == 0)
            break;
        if (op < 0xc0 || op == 0xff) {
            if (!d.vchan)
                break;
            int r = handle_vchan_data(&d);
            check_invariants(&d);
            if (r == 0)
                break;
            if (r == 2 && op == 0xff && arrived == vn)
                break;
        } else {
            local_request(&d, op);
            check_invariants(&d);
        }
    }

    qubesdb_remove_watch(d.db, NULL, &clients[0]);
    qubesdb_remove_watch(d.db, NULL, &clients[1]);
    qubesdb_destroy(d.db);
    buffer_free(d.vchan_buffer);
    for (int i = 0; i < 2; i++)
        buffer_free(clients[i].write_queue);
    return 0;
}
