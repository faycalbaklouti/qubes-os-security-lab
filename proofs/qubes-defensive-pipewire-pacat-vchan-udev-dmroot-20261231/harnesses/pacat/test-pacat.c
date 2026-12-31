/*
 * Compiles the real pulse/pacat-simple-vchan.c into this program and runs
 * it against in-process stand-ins for libvchan and QubesDB, with the real
 * libpulse and GLib main loop.  Each scenario runs in a child process with
 * an alarm, so a crash or a hang is reported as a failed check.  Prints one
 * PASS or FAIL line per check and exits with the number of failures.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#define main pacat_main
#include "pacat-simple-vchan.h"
#undef PACAT_PIDFILE_PATH_TPL
#define PACAT_PIDFILE_PATH_TPL "pacat-test.%d"
#include "pacat-simple-vchan.c"
#undef main

#define TIMEOUT_SECONDS 5

/* state shared between the child processes and the checks in the parent */
struct results {
    int client_init_calls;
    int second_session_seen;
    int draining;
    int pending_play_cork;
    int rec_connect_in_progress;
    int qdb_pointer_left;
    int path_pointer_left;
    int event_pointer_left;
    int double_close;
    int play_corked;
    int pending_after_cork;
};
static struct results *res;

enum scenario { SETUP_FAILS, RECONNECT };
static enum scenario scenario;

/* ---- QubesDB stand-ins: a handle is just a pipe read end ---- */

struct fake_qdb { int fd; };

qdb_handle_t qdb_open(char *vmname)
{
    struct fake_qdb *h;
    int p[2];

    (void)vmname;
    if (scenario == SETUP_FAILS)
        return NULL;
    h = calloc(1, sizeof(*h));
    if (pipe(p) != 0)
        abort();
    h->fd = p[0];
    return (qdb_handle_t)h;
}

void qdb_close(qdb_handle_t h)
{
    struct fake_qdb *f = (struct fake_qdb *)h;

    if (close(f->fd) != 0)
        res->double_close++;
    free(f);
}

char *qdb_read(qdb_handle_t h, char *path, unsigned int *len)
{
    (void)h; (void)path; (void)len;
    errno = ENOENT;
    return NULL;
}

char *qdb_read_watch(qdb_handle_t h) { (void)h; return NULL; }
int qdb_watch(qdb_handle_t h, char *path) { (void)h; (void)path; return 1; }
int qdb_watch_fd(qdb_handle_t h) { return ((struct fake_qdb *)h)->fd; }
int qdb_write(qdb_handle_t h, char *path, char *value, unsigned int len)
{
    (void)h; (void)path; (void)value; (void)len;
    return 1;
}

/* ---- libvchan stand-ins ---- */

static int dummy_vchan;
static unsigned int queued_cmds[4];
static int queued_count;

static gboolean end_first_session(gpointer data)
{
    struct userdata *u = data;

    /* what a drain and a recording start interrupted by the disconnect leave */
    u->draining = true;
    u->pending_play_cork = true;
    u->rec_stream_connect_in_progress = true;
    quit(u, 0);
    return G_SOURCE_REMOVE;
}

libvchan_t *libvchan_client_init_async(int domain, int port, int *watch_fd)
{
    int p[2];

    (void)domain;
    if (pipe(p) != 0)
        abort();
    *watch_fd = p[0];
    if (port == QUBES_PA_SINK_VCHAN_PORT) {
        struct userdata *u = (struct userdata *)((char *)watch_fd -
                offsetof(struct userdata, play_watch_fd));

        res->client_init_calls++;
        if (scenario == SETUP_FAILS) {
            /* a working daemon never gets here twice */
        } else if (res->client_init_calls == 1) {
            g_idle_add(end_first_session, u);
        } else {
            res->second_session_seen = 1;
            res->draining = u->draining;
            res->pending_play_cork = u->pending_play_cork;
            res->rec_connect_in_progress = u->rec_stream_connect_in_progress;
            res->qdb_pointer_left = u->qdb != NULL || u->watch_qdb != NULL;
            res->path_pointer_left = u->qdb_config_path != NULL ||
                u->qdb_status_path != NULL || u->qdb_request_path != NULL;
            res->event_pointer_left = u->control_socket_event != NULL;
            return NULL;
        }
    }
    return (libvchan_t *)&dummy_vchan;
}

int libvchan_client_init_async_finish(libvchan_t *c, bool blocking)
{
    (void)c; (void)blocking;
    return 1;
}

void libvchan_close(libvchan_t *c) { (void)c; }
int libvchan_wait(libvchan_t *c) { (void)c; return 0; }
int libvchan_is_open(libvchan_t *c) { (void)c; return VCHAN_WAITING; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 0; }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)c; (void)d; return (int)s; }

int libvchan_data_ready(libvchan_t *c)
{
    (void)c;
    return queued_count * (int)sizeof(queued_cmds[0]);
}

int libvchan_read(libvchan_t *c, void *data, size_t size)
{
    (void)c;
    if (queued_count == 0 || size != sizeof(queued_cmds[0]))
        return -1;
    memcpy(data, &queued_cmds[0], size);
    memmove(&queued_cmds[0], &queued_cmds[1],
            (size_t)(queued_count - 1) * sizeof(queued_cmds[0]));
    queued_count--;
    return (int)size;
}

/* ---- scenarios, each run in a child process ---- */

static int run_main(void)
{
    char *argv[] = { (char *)"pacat-simple-vchan", (char *)"3", (char *)"test", NULL };

    return pacat_main(3, argv);
}

static int scenario_cork_without_stream(void)
{
    struct userdata u;

    memset(&u, 0, sizeof(u));
    u.rec_ctrl = (libvchan_t *)&dummy_vchan;
    u.play_ctrl = (libvchan_t *)&dummy_vchan;

    queued_cmds[0] = QUBES_PA_SINK_CORK_CMD;
    queued_count = 1;
    vchan_rec_callback(NULL, NULL, 0, 0, &u);
    res->play_corked = u.play_corked;

    queued_cmds[0] = QUBES_PA_SINK_UNCORK_CMD;
    queued_count = 1;
    vchan_rec_callback(NULL, NULL, 0, 0, &u);
    res->pending_after_cork = u.pending_play_cork;
    return u.play_corked ? 1 : 0;
}

static int failures;

static void check(int ok, const char *name)
{
    printf("%s: %s\n", ok ? "PASS" : "FAIL", name);
    if (!ok)
        failures++;
}

/* Run fn in a child; returns its exit status, or -1 if it was killed. */
static int run_in_child(int (*fn)(void))
{
    int status;
    pid_t pid;

    fflush(NULL);
    pid = fork();
    if (pid < 0)
        abort();
    if (pid == 0) {
        alarm(TIMEOUT_SECONDS);
        _exit(fn());
    }
    if (waitpid(pid, &status, 0) < 0)
        abort();
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

int main(void)
{
    char dir[] = "/tmp/pacat-test.XXXXXX";
    int rc;

    verbose = 0;
    res = mmap(NULL, sizeof(*res), PROT_READ | PROT_WRITE,
               MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (res == MAP_FAILED || mkdtemp(dir) == NULL || chdir(dir) != 0)
        abort();

    res->pending_after_cork = 1; /* overwritten by the child on success */
    rc = run_in_child(scenario_cork_without_stream);
    check(rc == 0, "cork and uncork commands without a playback stream do not crash");
    check(res->play_corked, "a cork command without a stream is remembered");
    check(!res->pending_after_cork, "an uncork command without a stream clears the cork request");

    scenario = SETUP_FAILS;
    rc = run_in_child(run_main);
    check(rc == 1, "the daemon exits when the control setup fails");

    memset(res, 0, sizeof(*res));
    scenario = RECONNECT;
    run_in_child(run_main);
    check(res->second_session_seen, "the daemon reconnects after the qube closes the vchan");
    check(res->double_close == 0, "the QubesDB watch descriptor is closed once");
    check(!res->draining, "a drain interrupted by the disconnect does not block later drains");
    check(!res->pending_play_cork, "a pending cork request is dropped on reconnect");
    check(!res->rec_connect_in_progress, "a recording start in progress is dropped on reconnect");
    check(!res->qdb_pointer_left && !res->path_pointer_left && !res->event_pointer_left,
          "no freed control state is kept for the next session");

    unlink("pacat-test.3");
    return failures;
}
