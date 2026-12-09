#define _GNU_SOURCE
#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <qubesdb.h>
#include <qubesdb-client.h>

/* Match struct qdb_handle layout in client/qdb-client.c on Linux */
struct fake_qdb_handle {
    int fd;
    char *vmname;
    int connected;
    void *watch_list;
};

static void run_case(const char *label, uint8_t resp_type, uint32_t resp_dlen) {
    signal(SIGPIPE, SIG_IGN);
    int sv[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) != 0) {
        perror("socketpair");
        exit(2);
    }
    pid_t pid = fork();
    if (pid < 0) {
        perror("fork");
        exit(2);
    }
    if (pid == 0) {
        struct rlimit rl = { 0, 0 };
        setrlimit(RLIMIT_CORE, &rl);
        close(sv[0]);
        fclose(stderr);
        struct fake_qdb_handle fh = { .fd = sv[1], .vmname = NULL, .connected = 1, .watch_list = NULL };
        errno = 0;
        char *val = qdb_read((qdb_handle_t)&fh, "/s6/wire-test", NULL);
        int saved_err = errno;
        close(sv[1]);
        if (val == NULL && saved_err == EPROTO)
            _exit(0);
        if (val == NULL)
            _exit(100 + (saved_err & 0x3f));
        free(val);
        _exit(99);
    }
    close(sv[1]);
    struct qdb_hdr req;
    if (read(sv[0], &req, sizeof(req)) == (ssize_t)sizeof(req)) {
        struct qdb_hdr resp;
        memset(&resp, 0, sizeof(resp));
        resp.type = resp_type;
        strcpy(resp.path, "/s6/wire-test");
        resp.data_len = resp_dlen;
        if (write(sv[0], &resp, sizeof(resp)) == (ssize_t)sizeof(resp) && resp_dlen > 0) {
            char chunk[4096];
            memset(chunk, 'A', sizeof(chunk));
            for (int i = 0; i < 64; i++) {
                if (write(sv[0], chunk, sizeof(chunk)) <= 0)
                    break;
            }
        }
    }
    close(sv[0]);
    int st = 0;
    waitpid(pid, &st, 0);
    if (WIFSIGNALED(st)) {
        printf("[S6-WIRE] %-28s => CRASHED signal=%d (%s)\n",
               label, WTERMSIG(st), strsignal(WTERMSIG(st)));
    } else if (WIFEXITED(st) && WEXITSTATUS(st) == 0) {
        printf("[S6-WIRE] %-28s => CLEAN_REJECT qdb_read()=NULL errno=EPROTO(%d)\n",
               label, EPROTO);
    } else {
        printf("[S6-WIRE] %-28s => UNHANDLED exit=%d (missing EPROTO bounds check)\n",
               label, WIFEXITED(st) ? WEXITSTATUS(st) : -1);
    }
}

int main(void) {
    run_case("bad_hdr_type(0xfe)", 0xfe, 0);
    run_case("oversized_dlen(0xFFFFFFFF)", QDB_RESP_READ, 0xFFFFFFFFU);
    return 0;
}
