/* Scratch check, not part of the PR: drives handle_vchan_data() of a dom0-side
 * daemon (fuzz harness stubs, remote_name set) and checks the size limit at its
 * boundary, the reply type and that the same stream keeps being served. */
#include <stdio.h>
#include <string.h>
#include <qubesdb.h>
#include "qubesdb_internal.h"
#include "buffer.h"

extern const uint8_t *fuzz_data;
extern size_t fuzz_size;
extern int fuzz_offset;

static int last_resp = -1;
int __real_libvchan_write(libvchan_t *ctrl, const void *data, size_t size);
int __wrap_libvchan_write(libvchan_t *ctrl, const void *data, size_t size) {
    if (size == sizeof(struct qdb_hdr))
        last_resp = ((const struct qdb_hdr *)data)->type;
    return __real_libvchan_write(ctrl, data, size);
}

static struct db_daemon_data d;
static unsigned char msg[sizeof(struct qdb_hdr) + QDB_MAX_DATA];
static int fails;
#define CHECK(cond) do { if (!(cond)) { printf("FAIL line %d: %s (size=%zu)\n", __LINE__, #cond, d.db->size); fails++; } } while (0)

/* send one QDB_CMD_WRITE from the VM; return handle_vchan_data() result */
static int vm_write(const char *path, int len) {
    struct qdb_hdr hdr = { 0 };
    hdr.type = QDB_CMD_WRITE;
    strncpy(hdr.path, path, sizeof(hdr.path) - 1);
    hdr.data_len = len;
    memcpy(msg, &hdr, sizeof(hdr));
    memset(msg + sizeof(hdr), 'v', len);
    fuzz_data = msg;
    fuzz_size = sizeof(hdr) + len;
    fuzz_offset = 0;
    last_resp = -1;
    return handle_vchan_data(&d);
}

static int vlen(const char *path) {
    struct qubesdb_entry *e = qubesdb_search(d.db, (char *)path, 1);
    return e ? e->value_len : -1;
}

int main(void) {
    const size_t e = sizeof(struct qubesdb_entry);
    char path[QDB_MAX_PATH];
    int n = 0, room;

    d.remote_name = "test";
    d.db = qubesdb_init(write_client_buffered);
    d.vchan = (libvchan_t *)1;
    d.vchan_buffer = buffer_create();
    d.vchan_pending_hdr.type = QDB_INVALID_CMD;

    for (; n < 20000; n++) {
        snprintf(path, sizeof(path), "/f/%d", n);
        CHECK(vm_write(path, 3000) == 1);
        if (vlen(path) < 0)
            break;
        CHECK(last_resp == QDB_RESP_OK);
    }
    printf("stored %d entries of 3000 bytes, size %zu of %d\n", n, d.db->size, QDB_VM_MAX_SIZE);
    CHECK(last_resp == QDB_RESP_ERROR);
    CHECK(fuzz_size == 0);                       /* refused payload consumed */
    CHECK(d.db->size <= QDB_VM_MAX_SIZE);
    CHECK(d.db->size + e + 3000 > QDB_VM_MAX_SIZE);

    CHECK(vm_write("/f/1", 3000) == 1);          /* equal-size replacement at the cap */
    CHECK(last_resp == QDB_RESP_OK);
    CHECK(vm_write("/f/0", 0) == 1);             /* shrinking replacement at the cap */
    CHECK(last_resp == QDB_RESP_OK && vlen("/f/0") == 0);

    room = (int)(QDB_VM_MAX_SIZE - d.db->size - e);
    while (room > QDB_MAX_DATA - 1) {
        snprintf(path, sizeof(path), "/g/%d", room);
        CHECK(vm_write(path, QDB_MAX_DATA - 1) == 1);
        CHECK(last_resp == QDB_RESP_OK);
        room = (int)(QDB_VM_MAX_SIZE - d.db->size - e);
    }
    CHECK(vm_write("/exact", room) == 1);        /* exact fit */
    CHECK(last_resp == QDB_RESP_OK && d.db->size == QDB_VM_MAX_SIZE);
    CHECK(vm_write("/over", 0) == 1);            /* one entry over */
    CHECK(last_resp == QDB_RESP_ERROR && vlen("/over") < 0);
    CHECK(vm_write("/exact", room) == 1);        /* replace at exactly the cap */
    CHECK(last_resp == QDB_RESP_OK);
    CHECK(vm_write("/exact", room + 1) == 1);    /* growing past the cap */
    CHECK(last_resp == QDB_RESP_ERROR && vlen("/exact") == room);
    CHECK(vm_write("/exact", room) == 1);        /* next request on the same stream */
    CHECK(last_resp == QDB_RESP_OK);

    CHECK(qubesdb_remove(d.db, "/f/"));          /* freed room is reused */
    CHECK(vm_write("/after-rm", 3000) == 1);
    CHECK(last_resp == QDB_RESP_OK && vlen("/after-rm") == 3000);

    qubesdb_destroy(d.db);
    printf("%s\n", fails ? "FAILED" : "admission checks OK");
    return fails != 0;
}
