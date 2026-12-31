/* QDB_CMD_RM with an empty path, fed through the vchan handler, and
 * qubesdb_remove() on the same input and on ordinary keys.
 * Build with -fsanitize=address,undefined to catch the read before the path. */
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <qubesdb.h>
#include "buffer.h"
#include "qubesdb_internal.h"

struct libvchan {
    unsigned char buf[1024];
    size_t len;
    size_t pos;
};

int libvchan_data_ready(libvchan_t *ctrl) { return (int)(ctrl->len - ctrl->pos); }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 4096; }
int libvchan_is_open(libvchan_t *ctrl) { (void)ctrl; return 1; }
int libvchan_fd_for_select(libvchan_t *ctrl) { (void)ctrl; return -1; }
void libvchan_close(libvchan_t *ctrl) { (void)ctrl; }
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    if (ctrl->pos + size > ctrl->len)
        return -1;
    memcpy(data, ctrl->buf + ctrl->pos, size);
    ctrl->pos += size;
    return (int)size;
}
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) {
    return libvchan_recv(ctrl, data, size);
}
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl; (void)data; return (int)size;
}
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl; (void)data; return (int)size;
}

static void put(struct qubesdb *db, const char *path) {
    char p[QDB_MAX_PATH], v[] = "v";
    strcpy(p, path);
    assert(qubesdb_write(db, p, v, 1));
}

static int rm(struct qubesdb *db, const char *path) {
    char *copy = strdup(path);
    int ret = qubesdb_remove(db, copy);
    free(copy);
    return ret;
}

int main(void) {
    struct db_daemon_data d;
    struct libvchan vc;
    struct qdb_hdr hdr;

    memset(&d, 0, sizeof(d));
    d.db = qubesdb_init(NULL);
    d.vchan_buffer = buffer_create();
    d.vchan_pending_hdr.type = QDB_INVALID_CMD;
    d.remote_name = "peer";
    d.remote_connected = 1;
    put(d.db, "/a/b");
    put(d.db, "/a/c");

    memset(&vc, 0, sizeof(vc));
    memset(&hdr, 0, sizeof(hdr));
    hdr.type = QDB_CMD_RM;
    memcpy(vc.buf, &hdr, sizeof(hdr));
    vc.len = sizeof(hdr);
    d.vchan = &vc;
    assert(handle_vchan_data(&d) == 1);
    assert(vc.pos == vc.len);
    printf("vchan RM with empty path: handled\n");

    assert(rm(d.db, "") == 0);
    printf("qubesdb_remove(\"\"): 0\n");

    assert(rm(d.db, "/a/b") == 1);
    assert(rm(d.db, "/a/b") == 0);
    assert(rm(d.db, "/a/") == 1);
    assert(rm(d.db, "/a/c") == 0);
    printf("ordinary removals unchanged\n");
    buffer_free(d.vchan_buffer);
    qubesdb_destroy(d.db);
    return 0;
}
