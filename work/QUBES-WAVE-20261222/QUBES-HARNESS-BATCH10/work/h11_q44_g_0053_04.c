#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <signal.h>
#include <errno.h>
#include <pthread.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <qubesdb.h>
#include <qubesdb-client.h>

struct path_list {
    struct path_list *next;
    char *path;
};

struct qdb_handle {
    int fd;
    char *vmname;
    int connected;
    struct path_list *watch_list;
};

static volatile sig_atomic_t got_alrm = 0;
static void on_alrm(int sig) { (void)sig; got_alrm = 1; }

struct srv_args {
    int fd;
    int mode;
};

static void *mock_daemon(void *arg) {
    struct srv_args *sa = (struct srv_args *)arg;
    struct qdb_hdr req;
    if (read(sa->fd, &req, sizeof(req)) != (ssize_t)sizeof(req)) return NULL;
    if (req.type == QDB_CMD_LIST) {
        struct qdb_hdr resp;
        for (int i = 0; i < 5; i++) {
            memset(&resp, 0, sizeof(resp));
            resp.type = QDB_RESP_LIST;
            snprintf(resp.path, sizeof(resp.path), "/k/%d", i);
            if (sa->mode == 1 && i == 2) {
                usleep(120000);
            }
            if (sa->mode == 2 && i == 1) {
                (void)!write(sa->fd, &resp, 10);
                usleep(80000);
                (void)!write(sa->fd, ((char *)&resp) + 10, sizeof(resp) - 10);
                continue;
            }
            (void)!write(sa->fd, &resp, sizeof(resp));
        }
        memset(&resp, 0, sizeof(resp));
        resp.type = QDB_RESP_LIST;
        (void)!write(sa->fd, &resp, sizeof(resp));
    }
    if (read(sa->fd, &req, sizeof(req)) == (ssize_t)sizeof(req)) {
        struct qdb_hdr resp;
        memset(&resp, 0, sizeof(resp));
        resp.type = QDB_RESP_READ;
        resp.data_len = 2;
        (void)!write(sa->fd, &resp, sizeof(resp));
        (void)!write(sa->fd, "ok", 2);
    }
    return NULL;
}

static void run_desync_case(const char *label, int mode) {
    fflush(stdout);
    fflush(stderr);
    pid_t pid = fork();
    if (pid == 0) {
        int sv[2];
        if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) != 0) _exit(2);
        struct srv_args sa = { .fd = sv[1], .mode = mode };
        pthread_t th;
        pthread_create(&th, NULL, mock_daemon, &sa);

        struct qdb_handle *h = calloc(1, sizeof(*h));
        h->fd = sv[0];
        h->connected = 1;

        if (mode == 1) {
            struct sigaction act;
            memset(&act, 0, sizeof(act));
            act.sa_handler = on_alrm;
            act.sa_flags = 0;
            sigaction(SIGALRM, &act, NULL);
            ualarm(40000, 0);
        }

        unsigned int n = 999;
        errno = 0;
        char **res = qdb_list(h, "/k/", &n);
        int saved_errno = errno;
        printf("%s: qdb_list=%p errno=%d(%s) h->fd=%d h->connected=%d\n",
               label, (void *)res, saved_errno, strerror(saved_errno), h->fd, h->connected);
        fflush(stdout);

        usleep(160000);
        unsigned int vlen = 0;
        char *val = qdb_read(h, "/test", &vlen);
        printf("%s: UNEXPECTED_NO_ABORT qdb_read=%p\n", label, (void *)val);
        fflush(stdout);
        pthread_join(th, NULL);
        _exit(0);
    }
    int st = 0;
    waitpid(pid, &st, 0);
    printf("%s: child_result signaled=%d sig=%d exited=%d code=%d\n",
           label, WIFSIGNALED(st), WIFSIGNALED(st) ? WTERMSIG(st) : 0,
           WIFEXITED(st), WIFEXITED(st) ? WEXITSTATUS(st) : -1);
}

int main(void) {
    run_desync_case("CASE_EINTR_MID_LIST", 1);
    run_desync_case("CASE_PARTIAL_HDR_MID_LIST", 2);

    struct qdb_handle h = { .fd = -1, .vmname = NULL, .connected = 0, .watch_list = NULL };
    errno = ENOENT;
    unsigned int n = 0;
    char **r = qdb_list(&h, "no-leading-slash", &n);
    printf("CASE_VERIFY_PATH_STALE_ERRNO: ret=%p errno=%d(%s)\n", (void *)r, errno, strerror(errno));
    return 0;
}
