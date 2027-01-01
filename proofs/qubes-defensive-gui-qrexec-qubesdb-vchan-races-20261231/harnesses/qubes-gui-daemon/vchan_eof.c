/*
 * Check for the vchan end-of-file timer in pulse/pacat-simple-vchan.c. The
 * test includes the real pacat-simple-vchan.c and replaces libvchan and
 * QubesDB, so that the state of both vchans can be set.
 *
 * The daemon has a playback and a recording vchan. If either one is closed,
 * it has to stop so that it gets restarted. A closed recording vchan used to
 * go unnoticed while the playback one was open or still connecting, and
 * the daemon then idled for ever without a connection to the audio server.
 */
#include <stdio.h>
#include <string.h>

#define main pacat_main
#include PACAT_SOURCE
#undef main

static int failures;

#define CHECK(cond, what) do {                                          \
    int ok_ = !!(cond);                                                 \
    printf("%s: %s\n", ok_ ? "ok" : "FAIL", what);                      \
    if (!ok_)                                                           \
        failures++;                                                     \
} while (0)

struct vchan_stub { int state; };

int libvchan_is_open(libvchan_t *c) { return ((struct vchan_stub *)c)->state; }
int libvchan_data_ready(libvchan_t *c) { (void)c; abort(); }
int libvchan_buffer_space(libvchan_t *c) { (void)c; abort(); }
int libvchan_write(libvchan_t *c, const void *d, size_t s) {
    (void)c; (void)d; (void)s;
    abort();
}
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    abort();
}
int libvchan_wait(libvchan_t *c) { (void)c; abort(); }
EVTCHN libvchan_fd_for_select(libvchan_t *c) { (void)c; abort(); }
int libvchan_client_init_async_finish(libvchan_t *c, bool blocking) {
    (void)c; (void)blocking;
    abort();
}
libvchan_t *libvchan_client_init_async(int domain, int port, EVTCHN *watch_fd) {
    (void)domain; (void)port; (void)watch_fd;
    abort();
}
qdb_handle_t qdb_open(char *vmname) { (void)vmname; abort(); }
int qdb_watch(qdb_handle_t h, char *path) { (void)h; (void)path; abort(); }
int qdb_watch_fd(qdb_handle_t h) { (void)h; abort(); }
int qdb_write(qdb_handle_t h, char *p, char *v, unsigned int l) {
    (void)h; (void)p; (void)v; (void)l;
    abort();
}
char *qdb_read(qdb_handle_t h, char *p, unsigned int *l) {
    (void)h; (void)p; (void)l;
    abort();
}
char *qdb_read_watch(qdb_handle_t h) { (void)h; abort(); }
void qdb_close(qdb_handle_t h) { (void)h; abort(); }

static int restarts;

static void time_restart(pa_time_event *e, const struct timeval *tv) {
    (void)e; (void)tv;
    restarts++;
}

/* Run the timer once; true if the daemon decided to stop. */
static bool timer_stops(int play_state, int rec_state) {
    struct vchan_stub play = { play_state }, rec = { rec_state };
    struct userdata u;
    struct pa_mainloop_api api;

    memset(&u, 0, sizeof(u));
    memset(&api, 0, sizeof(api));
    u.play_ctrl = (libvchan_t *)&play;
    u.rec_ctrl = (libvchan_t *)&rec;
    u.loop = g_main_loop_new(NULL, FALSE);
    u.ret = 42;
    api.time_restart = time_restart;
    restarts = 0;

    check_vchan_eof_timer(&api, NULL, NULL, &u);

    g_main_loop_unref(u.loop);
    return u.ret == 0 && restarts == 0;
}

int main(void) {
    CHECK(!timer_stops(VCHAN_CONNECTED, VCHAN_CONNECTED),
            "both vchans open: keeps running");
    CHECK(!timer_stops(VCHAN_WAITING, VCHAN_WAITING),
            "both vchans still connecting: keeps running");
    CHECK(!timer_stops(VCHAN_WAITING, VCHAN_CONNECTED),
            "recording open, playback connecting: keeps running");
    CHECK(timer_stops(VCHAN_DISCONNECTED, VCHAN_CONNECTED),
            "playback closed: stops");
    CHECK(timer_stops(VCHAN_CONNECTED, VCHAN_DISCONNECTED),
            "recording closed while playback is open: stops");
    CHECK(timer_stops(VCHAN_WAITING, VCHAN_DISCONNECTED),
            "recording closed while playback is connecting: stops");

    printf("%s\n", failures ? "vchan eof checks FAILED" :
            "vchan eof checks passed");
    return failures != 0;
}
