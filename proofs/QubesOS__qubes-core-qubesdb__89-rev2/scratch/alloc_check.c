/* Scratch check, not part of the PR.
 *
 * Drives handle_vchan_data() of a dom0-side daemon (remote_name set) with
 * the vchan stubs of fuzz/db-daemon_fuzzer.c, the way a qube's write
 * arrives. malloc() is wrapped (-Wl,--wrap=malloc) to fail for one size
 * only, so the value allocation in qubesdb_write() fails.
 *
 * Each case runs in a child process; the parent prints how it ended.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
#include <qubesdb.h>
#include "qubesdb_internal.h"

#define FAIL_SIZE 2999

extern const uint8_t *fuzz_data;
extern size_t fuzz_size;
extern int fuzz_offset;

void *__real_malloc(size_t size);
void *__wrap_malloc(size_t size) {
    if (size == FAIL_SIZE) {
        fprintf(stderr, "  injected: malloc(%zu) returns NULL\n", size);
        return NULL;
    }
    return __real_malloc(size);
}

static unsigned char msg[sizeof(struct qdb_hdr) + QDB_MAX_DATA];

/* one QDB_CMD_WRITE from the qube, then the stored value length */
static int vm_write(struct db_daemon_data *d, const char *path, int len) {
    struct qdb_hdr hdr = { 0 };
    struct qubesdb_entry *e;

    hdr.type = QDB_CMD_WRITE;
    strncpy(hdr.path, path, sizeof(hdr.path) - 1);
    hdr.data_len = len;
    memcpy(msg, &hdr, sizeof(hdr));
    memset(msg + sizeof(hdr), 'v', len);
    fuzz_data = msg;
    fuzz_size = sizeof(hdr) + len;
    fuzz_offset = 0;
    if (!handle_vchan_data(d))
        return -2;
    e = qubesdb_search(d->db, (char *)path, 1);
    return e ? e->value_len : -1;
}

static void run(const char *name, int len) {
    pid_t pid;
    int status;

    fflush(stdout);
    pid = fork();
    if (pid == 0) {
        struct db_daemon_data d = { 0 };

        d.remote_name = "test";
        d.db = qubesdb_init(write_client_buffered);
        d.vchan = (libvchan_t *)1;
        d.vchan_buffer = buffer_create();
        d.vchan_pending_hdr.type = QDB_INVALID_CMD;
        printf("  %s: stored value_len=%d\n", name, vm_write(&d, "/k", len));
        fflush(stdout);
        _exit(0);
    }
    waitpid(pid, &status, 0);
    if (WIFSIGNALED(status))
        printf("%s (%d bytes): killed by signal %d (%s)\n", name, len,
               WTERMSIG(status), strsignal(WTERMSIG(status)));
    else
        printf("%s (%d bytes): exit status %d\n", name, len,
               WEXITSTATUS(status));
}

int main(void) {
    run("normal write", 10);
    run("empty write", 0);
    run("write whose value allocation fails", FAIL_SIZE);
    return 0;
}
