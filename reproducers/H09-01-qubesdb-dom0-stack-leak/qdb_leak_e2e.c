/*
 * h09 harness: does dom0 client stack data reach the VM through QubesDB
 * write/rm replication?
 *
 * Links the real client/qdb-client.c (as used by qubesd through the Python
 * binding) and the real daemon/db-cmds.c, db-core.c, buffer.c running in
 * dom0 mode (remote_name set, remote_connected=1 as after the VM synced).
 * The vchan to the VM is a stub that records every byte sent to the VM.
 *
 * The client stack is pre-dirtied with a marker pattern (stand-in for
 * whatever earlier C calls left there), then qdb_write()/qdb_rm() are called
 * with short paths, exactly like qubesd does.
 */
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#include "buffer.h"
#include "qubesdb.h"
#include "qubesdb_internal.h"
#include "qubesdb-client.h"

/* ---- vchan stub: records what dom0's daemon sends to the VM ---- */
struct libvchan { int x; };
static struct libvchan vm_link;
static uint8_t to_vm[1 << 16];
static size_t to_vm_len;
int libvchan_write(libvchan_t *c, const void *d, size_t n) {
    (void)c;
    memcpy(to_vm + to_vm_len, d, n);
    to_vm_len += n;
    return (int)n;
}
int libvchan_send(libvchan_t *c, const void *d, size_t n) { return libvchan_write(c, d, n); }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 65536; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_recv(libvchan_t *c, void *d, size_t n) { (void)c; (void)d; (void)n; return -1; }
int libvchan_read(libvchan_t *c, void *d, size_t n) { (void)c; (void)d; (void)n; return -1; }
void libvchan_close(libvchan_t *c) { (void)c; }

/* ---- client side: qdb_open() normally connects to a UNIX socket;
 * we hand it a socketpair by overriding connect() through the handle ---- */
struct qdb_handle_shadow { int fd; char *vmname; int connected; void *watch_list; };

static struct db_daemon_data d;
static struct client dom0_client;

static void *daemon_thread(void *arg) {
    (void)arg;
    char first;
    for (;;) {
        ssize_t r = read(dom0_client.fd, &first, 1);
        if (r <= 0)
            break;
        if (!handle_client_data(&d, &dom0_client, &first, 1))
            break;
    }
    return NULL;
}

__attribute__((noinline)) static void dirty_stack(uint8_t pat) {
    volatile uint8_t junk[16384];
    for (size_t i = 0; i < sizeof(junk); i++)
        junk[i] = pat;
}

static size_t dump_hdr_tail(const char *what, const uint8_t *h) {
    size_t plen = strnlen((const char *)h + 1, 64);
    size_t marker = 0, total = 0, nonzero = 0;
    for (size_t i = 1 + plen + 1; i < 68; i++, total++) {
        if (h[i] == 0xA5)
            marker++;
        if (h[i] != 0)
            nonzero++;
    }
    printf("%-6s type=%u path=\"%s\" bytes-after-NUL+padding=%zu, carrying client-stack marker 0xA5: %zu, nonzero=%zu\n",
           what, h[0], (const char *)h + 1, total, marker, nonzero);
    printf("       raw[%zu..71]:", 1 + plen + 1);
    for (size_t i = 1 + plen + 1; i < 72; i++)
        printf(" %02x", h[i]);
    printf("\n");
    return nonzero;
}

int main(void) {
    int sv[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv))
        return 1;

    memset(&d, 0, sizeof(d));
    d.remote_name = "victim-vm";
    d.remote_domid = 9;
    d.db = qubesdb_init(write_client_buffered);
    d.vchan = &vm_link;
    d.vchan_buffer = buffer_create();
    d.vchan_pending_hdr.type = QDB_INVALID_CMD;
    d.remote_connected = 1;          /* VM daemon already synced */
    dom0_client.fd = sv[0];
    dom0_client.can_write = 1;
    dom0_client.write_queue = buffer_create();

    pthread_t th;
    pthread_create(&th, NULL, daemon_thread, NULL);

    /* qdb_open() would connect(); build an equivalent connected handle */
    qdb_handle_t h = calloc(1, 64);
    ((struct qdb_handle_shadow *)h)->fd = sv[1];
    ((struct qdb_handle_shadow *)h)->connected = 1;

    dirty_stack(0xA5);
    if (!qdb_write(h, "/qubes-ip", "10.137.0.9", 10)) { puts("write failed"); return 1; }
    dirty_stack(0xA5);
    if (!qdb_rm(h, "/qubes-ip")) { puts("rm failed"); return 1; }

    close(sv[1]);
    pthread_join(th, NULL);

    printf("dom0 daemon sent %zu bytes to the VM vchan\n", to_vm_len);
    size_t off = 0;
    size_t write_frames = 0, rm_frames = 0, leaked_bytes = 0;
    while (off + 72 <= to_vm_len) {
        const uint8_t *hdr = to_vm + off;
        uint32_t dl;
        memcpy(&dl, hdr + 68, 4);
        if (hdr[0] == QDB_CMD_WRITE || hdr[0] == QDB_CMD_RM) {
            leaked_bytes += dump_hdr_tail(hdr[0] == QDB_CMD_WRITE ? "WRITE" : "RM", hdr);
            if (hdr[0] == QDB_CMD_WRITE)
                write_frames++;
            else
                rm_frames++;
        } else {
            dump_hdr_tail("OTHER", hdr);
        }
        off += 72 + dl;
    }
    if (write_frames != 1 || rm_frames != 1) {
        fprintf(stderr, "FAIL_MISSING_QDB_REPLICATION: expected one WRITE and one RM, observed %zu WRITE and %zu RM\n",
                write_frames, rm_frames);
        return 2;
    }
    if (leaked_bytes) {
        fprintf(stderr, "FAIL_UNINIT_STACK_LEAKED_TO_VM: %zu nonzero header-tail bytes\n", leaked_bytes);
        return 1;
    }
    puts("PASS_ZERO_UNINIT_LEAK");
    return 0;
}
