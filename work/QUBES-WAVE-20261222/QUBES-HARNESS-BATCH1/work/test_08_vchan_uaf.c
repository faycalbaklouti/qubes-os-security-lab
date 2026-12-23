#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "libvchan.h"
#include "double-buffer.h"
#include "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/include/txrx.h"

void double_buffer_append(const char *buf, int size) { (void)buf; (void)size; }
int double_buffer_datacount(void) { return 0; }
char *double_buffer_data(void) { return NULL; }
void double_buffer_substract(int count) { (void)count; }

static int g_pipe[2];
int libvchan_is_open(libvchan_t *ctrl) { return ctrl->open_state; }
void libvchan_close(libvchan_t *ctrl) {
    fprintf(stderr, "[libvchan_close] ctrl=%p magic=0x%x\n", (void*)ctrl, ctrl ? ctrl->magic : 0);
    ctrl->closed_count++;
    free(ctrl);
}
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_data_ready(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_fd_for_select(libvchan_t *ctrl) { return ctrl->fd; }
int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return 0; }

/* Minimal X11 stubs reproducing xside.c:250-279, 5175-5178, 5202-5214 */
typedef void Display;
typedef struct { unsigned char request_code; unsigned char error_code; unsigned long resourceid; } XErrorEvent;
typedef int (*XErrorHandler)(Display *, XErrorEvent *);
#define X_DestroyWindow 4
#define X_UnmapWindow 10
#define X_ConfigureWindow 12
#define X_GetProperty 20
#define X_SendEvent 25
#define X_GetWindowAttributes 3
#define BadWindow 3
#define BadValue 2
#define MAKE_X11_ERRORS_FATAL

static XErrorHandler g_xerr = NULL;
static void XSetErrorHandler(XErrorHandler h) { g_xerr = h; }
static void dummy_handler(Display *dpy, XErrorEvent *ev) {
    (void)dpy;
    fprintf(stderr, "[dummy_handler] X11 error req=%u err=%u\n", ev->request_code, ev->error_code);
}
static void XFree(void *p) { free(p); }
static void unset_alive_flag(void) {}

struct {
    Display *display;
    unsigned long root_win;
    libvchan_t *vchan;
    struct { char *value; } hostname;
    int inter_appviewer_lock_fd;
} ghandles;

static int g_xclose_triggers_error = 1;
static void XCloseDisplay(Display *dpy) {
    fprintf(stderr, "[XCloseDisplay] flushing pending X11 requests before close\n");
    if (g_xclose_triggers_error && g_xerr) {
        XErrorEvent ev = { .request_code = 1 /* X_CreateWindow */, .error_code = BadValue, .resourceid = 0 };
        g_xerr(dpy, &ev);
    }
}

/* Exact functions from r44/qubes-gui-daemon/gui-daemon/xside.c */
#line 250 "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
static int x11_error_handler(Display * dpy, XErrorEvent * ev)
{
    /* log the error */
    dummy_handler(dpy, ev);
    if ((ev->request_code == X_DestroyWindow
         || ev->request_code == X_UnmapWindow
         || ev->request_code == X_ConfigureWindow
         || ev->request_code == X_GetProperty)
            && ev->error_code == BadWindow) {
        fprintf(stderr, "  someone else already destroyed this window, ignoring\n");
        return 0;
    }
    if (ev->request_code == X_SendEvent && ev->error_code == BadWindow) {
        fprintf(stderr, "  likely window manager restart in progress, ignoring\n");
        return 0;
    }
    /* Permit XGetWindowAttributes errors, as long as they're not for root_win */
    if (ev->request_code == X_GetWindowAttributes &&
        ev->error_code == BadWindow &&
        ev->resourceid != ghandles.root_win) {

        fprintf(stderr, "  someone else already destroyed this window, ignoring\n");
        return 0;
    }

#ifdef MAKE_X11_ERRORS_FATAL
    exit(1);
#endif
    return 0;
}

#line 5175 "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
static void vchan_close()
{
    libvchan_close(ghandles.vchan);
}

#line 5202 "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
static void cleanup() {
    XFree(ghandles.hostname.value);
    XCloseDisplay(ghandles.display);
    unset_alive_flag();
    close(ghandles.inter_appviewer_lock_fd);
}

static char** restart_argv;
static void restart_guid() {
    cleanup();
    execv("/usr/bin/qubes-guid", restart_argv);
    perror("execv");
}


int main(int argc, char **argv) {
    const char *mode = (argc > 1) ? argv[1] : "x11_error";
    if (pipe(g_pipe) != 0) return 2;
    ghandles.vchan = calloc(1, sizeof(libvchan_t));
    ghandles.vchan->open_state = 0; /* EOF from guest */
    ghandles.vchan->fd = g_pipe[0];
    ghandles.vchan->magic = 0x5643484E;
    ghandles.hostname.value = strdup("test");
    ghandles.inter_appviewer_lock_fd = -1;
    static char *fake_argv[] = { "/nonexistent/qubes-guid-test", NULL };
    restart_argv = fake_argv;

    XSetErrorHandler(x11_error_handler);
    atexit(vchan_close);
    vchan_register_at_eof(restart_guid);

    if (strcmp(mode, "x11_error") == 0) {
        fprintf(stderr, "=== Mode 1: vchan EOF -> libvchan_close -> restart_guid -> cleanup -> XCloseDisplay -> x11_error_handler -> exit(1) -> atexit(vchan_close) ===\n");
        g_xclose_triggers_error = 1;
        wait_for_vchan_or_argfd_once(ghandles.vchan, -1, 0);
    } else if (strcmp(mode, "execv_fail") == 0) {
        fprintf(stderr, "=== Mode 2: vchan EOF -> libvchan_close -> restart_guid -> execv fails -> returns -> next main loop libvchan_data_ready/exit -> UAF/double-free ===\n");
        g_xclose_triggers_error = 0;
        wait_for_vchan_or_argfd_once(ghandles.vchan, -1, 0);
        fprintf(stderr, "[main] restart_guid returned with dangling ghandles.vchan=%p; exiting triggers atexit(vchan_close)\n", (void*)ghandles.vchan);
        return 0;
    }
    return 0;
}
