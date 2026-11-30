/*
 * A VM keeps sending the same one-byte WRITE over vchan and never reads the
 * replies (the vchan ring has no space). Drive the dom0-side daemon's
 * handle_vchan_data() until it stops returning 1, and report why.
 * Build against daemon/ of the ref under test; see logs/vm-not-reading-replies-demo.log.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <qubesdb.h>
#include "qubesdb_internal.h"

static char vin[8192];
static size_t vin_len, vin_off;

int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)c; (void)d; (void)s; return 0; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) {
    (void)c;
    if (vin_len - vin_off < s) { errno = EIO; return -1; }
    memcpy(d, vin + vin_off, s);
    vin_off += s;
    return (int)s;
}
int libvchan_data_ready(libvchan_t *c) { (void)c; return (int)(vin_len - vin_off); }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 0; }   /* the VM never reads */
void libvchan_close(libvchan_t *c) { (void)c; }

int main(void) {
    struct db_daemon_data d;
    struct qdb_hdr h;
    long i;

    memset(&d, 0, sizeof(d));
    d.db = qubesdb_init(NULL);
    d.vchan = (libvchan_t *)&d;
    d.vchan_buffer = buffer_create();
    d.vchan_pending_hdr.type = QDB_INVALID_CMD;
    d.remote_name = "test-vm";              /* dom0-side daemon of a VM */
    memset(&h, 0, sizeof(h));
    h.type = QDB_CMD_WRITE;
    strcpy(h.path, "/vm/k");
    h.data_len = 1;
    for (i = 1; i <= 400000; i++) {
        int ret;
        vin_len = vin_off = 0;
        memcpy(vin, &h, sizeof(h));
        vin[sizeof(h)] = 'x';
        vin_len = sizeof(h) + 1;
        ret = handle_vchan_data(&d);
        if (ret != 1) {
            printf("message %ld: handle_vchan_data() returned %d (%s) with %d bytes queued for the VM\n",
                   i, ret, ret == 0 ? "fatal: the main loop calls exit(1)" : "wait: no new message taken",
                   buffer_datacount(d.vchan_buffer));
            break;
        }
    }
    if (i > 400000)
        printf("no stop after %ld messages: %d bytes queued for the VM\n", i - 1, buffer_datacount(d.vchan_buffer));
    fflush(stdout);
    qubesdb_destroy(d.db);
    buffer_free(d.vchan_buffer);
    return 0;
}
