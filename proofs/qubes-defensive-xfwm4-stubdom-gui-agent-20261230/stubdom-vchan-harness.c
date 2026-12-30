/*
 * Links the real gui-common/txrx-vchan.c and gui-common/double-buffer.c
 * against a scripted libvchan. Every scenario runs in a child process,
 * because the code under test calls exit(). A scenario that does not end
 * within two seconds counts as a hang. Exits with the number of failures.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <signal.h>
#include <sys/wait.h>
#include <libvchan.h>
#include "txrx.h"

struct libvchan { int unused; };

static int read_results[8], read_pos, read_open = 1;
static int space_results[8], space_pos;
static char wire[256];
static int wire_len;

int libvchan_read(libvchan_t *ctrl, void *data, size_t size)
{
    int ret = read_results[read_pos < 7 ? read_pos++ : read_pos];
    (void) ctrl;
    if (ret > 0)
        memset(data, 'r', (size_t) ret < size ? (size_t) ret : size);
    return ret;
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    (void) ctrl;
    memcpy(wire + wire_len, data, size);
    wire_len += size;
    return size;
}

int libvchan_buffer_space(libvchan_t *ctrl)
{
    (void) ctrl;
    return space_results[space_pos < 7 ? space_pos++ : space_pos];
}

int libvchan_is_open(libvchan_t *ctrl)
{
    (void) ctrl;
    return read_open;
}

int libvchan_fd_for_select(libvchan_t *ctrl) { (void) ctrl; return 0; }
int libvchan_wait(libvchan_t *ctrl) { (void) ctrl; return 0; }

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min)
{
    static struct libvchan v;
    (void) domain; (void) port; (void) read_min; (void) write_min;
    return &v;
}

struct xs_handle *xs_open(unsigned long flags) { (void) flags; return NULL; }
void *xs_read(struct xs_handle *h, unsigned int t, const char *path, unsigned int *len)
{
    (void) h; (void) t; (void) path; (void) len;
    return NULL;
}
void xs_close(struct xs_handle *h) { (void) h; }

static libvchan_t *vchan;
static char buf[16];

static void s_read_eof(void)
{
    /* 4 bytes arrive, then the peer closes: read returns 0 and the channel is closed */
    read_results[0] = 4;
    read_open = 0;
    read_data(vchan, buf, 8);
    exit(42);
}

static void s_read_error(void)
{
    read_results[0] = -1;
    read_data(vchan, buf, 8);
    exit(42);
}

static void s_read_ok(void)
{
    read_results[0] = 3;
    read_results[1] = 5;
    exit(read_data(vchan, buf, 8) == 8 && !memcmp(buf, "rrrrrrrr", 8) ? 0 : 43);
}

static void s_flush_empty(void)
{
    space_results[0] = 100;
    write_data(vchan, NULL, 0);
    exit(0);
}

static void s_flush_keeps_data(void)
{
    space_results[0] = 4;
    space_results[1] = 100;
    write_data(vchan, "0123456789", 10);
    write_data(vchan, NULL, 0);
    exit(wire_len == 10 && !memcmp(wire, "0123456789", 10) ? 0 : 43);
}

static void s_negative_space(void)
{
    space_results[0] = -1;
    space_results[1] = 100;
    write_data(vchan, "abc", 3);
    write_data(vchan, "def", 3);
    exit(wire_len == 0 ? 42 : 43);
}

static const struct {
    const char *name;
    void (*fn)(void);
    int exit_code;
    const char *stderr_text;
} scenarios[] = {
    { "read: peer closes after 4 bytes", s_read_eof, 0, "EOF" },
    { "read: error on an open channel", s_read_error, 1, "Error while vchan read data" },
    { "read: data in two pieces", s_read_ok, 0, "" },
    { "write: flush with no data", s_flush_empty, 0, "" },
    { "write: data kept for the next flush", s_flush_keeps_data, 0, "" },
    { "write: negative buffer space", s_negative_space, 1, "Error while vchan get buffer space" },
};

int main(void)
{
    unsigned i;
    int failures = 0;

    setvbuf(stdout, NULL, _IONBF, 0);
    for (i = 0; i < sizeof(scenarios) / sizeof(scenarios[0]); i++) {
        int errpipe[2], status, n;
        char err[512] = "";
        pid_t pid;

        if (pipe(errpipe))
            return 99;
        fflush(NULL);
        pid = fork();
        if (pid == 0) {
            dup2(errpipe[1], 2);
            close(errpipe[0]);
            alarm(2);
            vchan = peer_server_init(0, 1);
            scenarios[i].fn();
            _exit(44);
        }
        close(errpipe[1]);
        waitpid(pid, &status, 0);
        n = read(errpipe[0], err, sizeof(err) - 1);
        err[n > 0 ? n : 0] = 0;
        close(errpipe[0]);
        if (WIFEXITED(status) && WEXITSTATUS(status) == scenarios[i].exit_code &&
            strstr(err, scenarios[i].stderr_text)) {
            printf("ok   %s\n", scenarios[i].name);
        } else {
            failures++;
            if (WIFSIGNALED(status))
                printf("FAIL %s: killed by signal %d%s\n", scenarios[i].name,
                       WTERMSIG(status), WTERMSIG(status) == SIGALRM ? " (hang)" : "");
            else
                printf("FAIL %s: exit %d, stderr \"%.60s\"\n", scenarios[i].name,
                       WEXITSTATUS(status), err);
        }
    }
    printf("%d failed\n", failures);
    return failures;
}
