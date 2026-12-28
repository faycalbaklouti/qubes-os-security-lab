/*
 * Integration test for the "window is not responding" dialog of xfwm4.
 *
 * It drives a running xfwm4 on $DISPLAY the way a Qubes user and a VM do. A
 * window labeled like a VM window never answers _NET_WM_PING, the user closes
 * it, xfwm4 starts helper-dialog after the ping timeout, and then the window
 * goes away or the dialog is answered with real key presses. The test checks
 * that xfwm4 keeps running and managing windows, that helper-dialog ends and
 * that xfwm4 is left with the same file descriptors it started with.
 *
 * Environment:
 *   DISPLAY    the X server xfwm4 manages
 *   XFWM4_PID  the pid of that xfwm4
 *
 * Usage: xfwm4_dialog_test <scenario>
 *   destroy         the window is destroyed while the dialog is open
 *   unmap           the window is unmapped while the dialog is open
 *   dialog-actions  "No" keeps the window, a second dialog "Yes" ends it
 *   responsive      a window that answers the ping closes without a dialog
 *   churn           many windows come and go, no dialog is ever started
 *
 * Build: gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *            xfwm4_dialog_test.c -lX11 -lXtst
 */
#define _GNU_SOURCE

#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/extensions/XTest.h>
#include <X11/keysym.h>
#include <dirent.h>
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define PING_TIMEOUT_MS 3000          /* CLIENT_PING_TIMEOUT in xfwm4 */
#define DIALOG_WAIT_MS (PING_TIMEOUT_MS + 15000)
#define WAIT_MS 10000
#define MAX_FDS 256
#define CHURN_WINDOWS 50

typedef struct {
    int n;
    int fd[MAX_FDS];
    char target[MAX_FDS][64];
} FdSet;

typedef struct {
    Display *dpy;
    Window root;
    pid_t wm_pid;
    int wm_pidfd;                    /* readable once xfwm4 has exited */
    Atom a_wm_check;
    Atom a_client_list;
    Atom a_frame_extents;
    Atom a_close_window;
    int failures;
    int checks;
} Test;

typedef struct {
    pid_t pid;
    Window win;
    int pidfd;                       /* readable once the process has exited */
} Victim;

typedef struct {
    pid_t pid;
    int pidfd;
} Helper;

typedef struct {
    Window victim;
    Window dialog;
} DialogCtx;

typedef enum { WAIT_OK, WAIT_TIMEOUT, WAIT_WM_DIED } WaitResult;

static int64_t now_ms(void)
{
    struct timespec ts;

    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (int64_t) ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static int ignore_x_error(Display *dpy, XErrorEvent *ev)
{
    (void) dpy;
    (void) ev;
    return 0;
}

static int pidfd_open_(pid_t pid)
{
    return (int) syscall(SYS_pidfd_open, pid, 0);
}

static bool fd_ready(int fd)
{
    struct pollfd pfd = { .fd = fd, .events = POLLIN };

    return poll(&pfd, 1, 0) == 1;
}

static bool check(Test *t, bool cond, const char *label, const char *fmt, ...)
{
    va_list ap;

    t->checks++;
    if (cond) {
        printf("PASS: %s\n", label);
        fflush(stdout);
        return true;
    }
    t->failures++;
    printf("FAIL: %s: ", label);
    va_start(ap, fmt);
    vprintf(fmt, ap);
    va_end(ap);
    printf("\n");
    fflush(stdout);
    return false;
}

static void note(const char *fmt, ...)
{
    va_list ap;

    printf("  ");
    va_start(ap, fmt);
    vprintf(fmt, ap);
    va_end(ap);
    printf("\n");
    fflush(stdout);
}

/*
 * The properties qubes-gui-daemon sets in mkwindow(). pid > 0 also sets
 * _NET_WM_PID and WM_CLIENT_MACHINE like a local application, so that "End
 * Process" has a process to end; windows of a VM have neither.
 */
static void set_vm_props(Display *dpy, Window win, pid_t pid)
{
    Atom protocols[2];
    const char *vmname = "[work] ";
    unsigned char label = 3;
    char host[256];

    XStoreName(dpy, win, "[work] victim");
    protocols[0] = XInternAtom(dpy, "WM_DELETE_WINDOW", False);
    protocols[1] = XInternAtom(dpy, "_NET_WM_PING", False);
    XSetWMProtocols(dpy, win, protocols, 2);
    XChangeProperty(dpy, win, XInternAtom(dpy, "_QUBES_VMNAME", False),
                    XInternAtom(dpy, "UTF8_STRING", False), 8, PropModeReplace,
                    (const unsigned char *) vmname, (int) strlen(vmname));
    XChangeProperty(dpy, win, XInternAtom(dpy, "_QUBES_LABEL", False),
                    XA_CARDINAL, 8, PropModeReplace, &label, 1);
    if (pid > 0) {
        unsigned long p = (unsigned long) pid;

        XChangeProperty(dpy, win, XInternAtom(dpy, "_NET_WM_PID", False),
                        XA_CARDINAL, 32, PropModeReplace, (unsigned char *) &p, 1);
        gethostname(host, sizeof(host));
        host[sizeof(host) - 1] = 0;
        XChangeProperty(dpy, win, XA_WM_CLIENT_MACHINE, XA_STRING, 8,
                        PropModeReplace, (unsigned char *) host, (int) strlen(host));
    }
}

/* The application behind the window runs in its own process, so xfwm4 can end it. */
static void victim_main(int wfd, bool responsive)
{
    Display *dpy = XOpenDisplay(NULL);
    Window root, win;
    Atom wm_protocols, wm_delete, net_wm_ping;

    if (!dpy)
        _exit(2);
    prctl(PR_SET_PDEATHSIG, SIGKILL);
    root = DefaultRootWindow(dpy);
    wm_protocols = XInternAtom(dpy, "WM_PROTOCOLS", False);
    wm_delete = XInternAtom(dpy, "WM_DELETE_WINDOW", False);
    net_wm_ping = XInternAtom(dpy, "_NET_WM_PING", False);

    win = XCreateSimpleWindow(dpy, root, 100, 100, 300, 200, 0, 0, 0);
    set_vm_props(dpy, win, getpid());
    XMapWindow(dpy, win);
    XSync(dpy, False);
    if (write(wfd, &win, sizeof(win)) != (ssize_t) sizeof(win))
        _exit(3);
    close(wfd);

    if (!responsive) {
        /* Never reads its events, so the _NET_WM_PING of xfwm4 stays unanswered. */
        for (;;)
            pause();
    }
    for (;;) {
        XEvent ev;

        XNextEvent(dpy, &ev);
        if (ev.type != ClientMessage || ev.xclient.message_type != wm_protocols)
            continue;
        if ((Atom) ev.xclient.data.l[0] == net_wm_ping) {
            ev.xclient.window = root;
            XSendEvent(dpy, root, False,
                       SubstructureNotifyMask | SubstructureRedirectMask, &ev);
            XFlush(dpy);
        } else if ((Atom) ev.xclient.data.l[0] == wm_delete) {
            XDestroyWindow(dpy, win);
            XSync(dpy, False);
            _exit(0);
        }
    }
}

static bool spawn_victim(Test *t, Victim *v, int *rfd, bool responsive)
{
    int fds[2];

    if (pipe(fds) < 0)
        return false;
    v->pid = fork();
    if (v->pid < 0)
        return false;
    if (v->pid == 0) {
        /* The application has its own X connection and must not share ours. */
        close(ConnectionNumber(t->dpy));
        close(t->wm_pidfd);
        close(fds[0]);
        victim_main(fds[1], responsive);
        _exit(0);
    }
    close(fds[1]);
    *rfd = fds[0];
    v->pidfd = pidfd_open_(v->pid);
    return v->pidfd >= 0;
}

static void drain_events(Test *t)
{
    while (XPending(t->dpy) > 0) {
        XEvent ev;

        XNextEvent(t->dpy, &ev);
    }
}

static bool wm_died(Test *t)
{
    return fd_ready(t->wm_pidfd);
}

/* Woken by X events or by xfwm4 exiting, never by a timer; the timeout only bounds the wait. */
static WaitResult wait_until(Test *t, bool (*pred)(Test *, void *), void *ctx, int timeout_ms)
{
    int64_t deadline = now_ms() + timeout_ms;

    for (;;) {
        drain_events(t);
        if (pred(t, ctx))
            return WAIT_OK;
        if (wm_died(t))
            return WAIT_WM_DIED;
        if (XPending(t->dpy) > 0)
            continue;

        int remain = (int) (deadline - now_ms());
        if (remain <= 0)
            return WAIT_TIMEOUT;
        struct pollfd pfd[2] = {
            { .fd = ConnectionNumber(t->dpy), .events = POLLIN },
            { .fd = t->wm_pidfd, .events = POLLIN },
        };
        if (poll(pfd, 2, remain) < 0 && errno != EINTR)
            return WAIT_TIMEOUT;
    }
}

/* Waits for a process to end, and gives up early when xfwm4 itself ends first. */
static WaitResult wait_process(Test *t, int pidfd, int timeout_ms)
{
    struct pollfd pfd[2] = {
        { .fd = pidfd, .events = POLLIN },
        { .fd = t->wm_pidfd, .events = POLLIN },
    };
    int r = poll(pfd, 2, timeout_ms);

    if (r > 0 && (pfd[0].revents & POLLIN))
        return WAIT_OK;
    if (r > 0)
        return WAIT_WM_DIED;
    return WAIT_TIMEOUT;
}

static const char *wait_name(WaitResult r)
{
    switch (r) {
    case WAIT_OK: return "ok";
    case WAIT_TIMEOUT: return "timed out";
    default: return "xfwm4 exited";
    }
}

static bool get_client_list(Test *t, Window **list, unsigned long *n)
{
    Atom type;
    int format;
    unsigned long bytes_left = 0;
    unsigned char *data = NULL;

    *list = NULL;
    *n = 0;
    if (XGetWindowProperty(t->dpy, t->root, t->a_client_list, 0, 4096, False,
                           XA_WINDOW, &type, &format, n, &bytes_left,
                           &data) != Success || type != XA_WINDOW || format != 32) {
        if (data)
            XFree(data);
        *n = 0;
        return false;
    }
    *list = (Window *) data;
    return true;
}

static bool is_managed(Test *t, Window w)
{
    Window *list;
    unsigned long n;
    bool found = false;

    if (!get_client_list(t, &list, &n))
        return false;
    for (unsigned long i = 0; i < n; i++)
        found |= list[i] == w;
    XFree(list);
    return found;
}

static bool framed_pred(Test *t, void *p)
{
    Window w = *(Window *) p;
    Window root_ret, parent_ret, *children = NULL;
    unsigned int nchildren = 0;
    Atom type;
    int format;
    unsigned long nitems = 0, bytes_left = 0;
    unsigned char *data = NULL;
    bool ok;

    if (XGetWindowProperty(t->dpy, w, t->a_frame_extents, 0, 4, False,
                           XA_CARDINAL, &type, &format, &nitems, &bytes_left,
                           &data) != Success)
        return false;
    ok = type == XA_CARDINAL && format == 32 && nitems == 4;
    if (data)
        XFree(data);
    if (!ok || !XQueryTree(t->dpy, w, &root_ret, &parent_ret, &children, &nchildren))
        return false;
    if (children)
        XFree(children);
    return parent_ret != t->root;
}

static bool gone_pred(Test *t, void *p)
{
    return !is_managed(t, *(Window *) p);
}

static bool wm_ready_pred(Test *t, void *p)
{
    Atom type;
    int format;
    unsigned long nitems = 0, bytes_left = 0;
    unsigned char *data = NULL;
    bool ok;

    (void) p;
    if (XGetWindowProperty(t->dpy, t->root, t->a_wm_check, 0, 1, False, XA_WINDOW,
                           &type, &format, &nitems, &bytes_left, &data) != Success)
        return false;
    ok = type == XA_WINDOW && nitems == 1;
    if (data)
        XFree(data);
    return ok;
}

/* The dialog is a managed, viewable window that is transient for the victim. */
static bool dialog_pred(Test *t, void *p)
{
    DialogCtx *d = p;
    Window *list;
    unsigned long n;
    bool found = false;

    if (!get_client_list(t, &list, &n))
        return false;
    for (unsigned long i = 0; i < n; i++) {
        Window w = list[i], transient_for = None;
        XWindowAttributes attr;

        if (w == d->victim || !XGetTransientForHint(t->dpy, w, &transient_for) ||
            transient_for != d->victim)
            continue;
        XSelectInput(t->dpy, w, StructureNotifyMask);
        if (XGetWindowAttributes(t->dpy, w, &attr) && attr.map_state == IsViewable) {
            d->dialog = w;
            found = true;
        }
    }
    XFree(list);
    return found;
}

/*
 * The live helper-dialog processes. GLib starts the helper through an
 * intermediate process, so init is its parent and not xfwm4; a killed helper
 * that init has not reaped yet does not count.
 */
static int find_helpers(pid_t *out, int max)
{
    DIR *d = opendir("/proc");
    struct dirent *e;
    int n = 0;

    if (!d)
        return 0;
    while ((e = readdir(d)) != NULL && n < max) {
        char path[300], buf[512], state = 0;
        pid_t ppid = 0;
        char *lp, *rp;
        FILE *f;
        size_t len;

        if (e->d_name[0] < '0' || e->d_name[0] > '9')
            continue;
        snprintf(path, sizeof(path), "/proc/%s/stat", e->d_name);
        f = fopen(path, "r");
        if (!f)
            continue;
        len = fread(buf, 1, sizeof(buf) - 1, f);
        fclose(f);
        buf[len] = 0;
        lp = strchr(buf, '(');
        rp = strrchr(buf, ')');
        if (!lp || !rp || sscanf(rp + 2, "%c %d", &state, &ppid) != 2)
            continue;
        *rp = 0;
        if (state != 'Z' && strcmp(lp + 1, "helper-dialog") == 0)
            out[n++] = atoi(e->d_name);
    }
    closedir(d);
    return n;
}

static pid_t window_pid(Test *t, Window w)
{
    Atom type, a_pid = XInternAtom(t->dpy, "_NET_WM_PID", False);
    int format;
    unsigned long nitems = 0, bytes_left = 0;
    unsigned char *data = NULL;
    pid_t pid = 0;

    if (XGetWindowProperty(t->dpy, w, a_pid, 0, 1, False, XA_CARDINAL, &type,
                           &format, &nitems, &bytes_left, &data) == Success &&
        type == XA_CARDINAL && format == 32 && nitems == 1)
        pid = (pid_t) *(unsigned long *) data;
    if (data)
        XFree(data);
    return pid;
}

/* Every process named like the helper, for a failed check. */
static void describe_processes(void)
{
    DIR *d = opendir("/proc");
    struct dirent *e;

    if (!d)
        return;
    while ((e = readdir(d)) != NULL) {
        char path[300], buf[512], state = 0;
        pid_t ppid = 0;
        char *lp, *rp;
        FILE *f;
        size_t len;

        if (e->d_name[0] < '0' || e->d_name[0] > '9')
            continue;
        snprintf(path, sizeof(path), "/proc/%s/stat", e->d_name);
        f = fopen(path, "r");
        if (!f)
            continue;
        len = fread(buf, 1, sizeof(buf) - 1, f);
        fclose(f);
        buf[len] = 0;
        lp = strchr(buf, '(');
        rp = strrchr(buf, ')');
        if (!lp || !rp || sscanf(rp + 2, "%c %d", &state, &ppid) != 2)
            continue;
        *rp = 0;
        if (strstr(lp + 1, "helper"))
            note("process %s (%s) state %c parent %d", e->d_name, lp + 1, state, ppid);
    }
    closedir(d);
}

static int cmp_int(const void *a, const void *b)
{
    return *(const int *) a - *(const int *) b;
}

static void snapshot_fds(pid_t pid, FdSet *s)
{
    char dir[64], path[96];
    DIR *d;
    struct dirent *e;
    int order[MAX_FDS];

    memset(s, 0, sizeof(*s));
    snprintf(dir, sizeof(dir), "/proc/%d/fd", pid);
    d = opendir(dir);
    if (!d)
        return;
    while ((e = readdir(d)) != NULL && s->n < MAX_FDS) {
        if (e->d_name[0] < '0' || e->d_name[0] > '9')
            continue;
        order[s->n++] = atoi(e->d_name);
    }
    closedir(d);
    qsort(order, (size_t) s->n, sizeof(int), cmp_int);
    for (int i = 0; i < s->n; i++) {
        ssize_t len;

        s->fd[i] = order[i];
        snprintf(path, sizeof(path), "/proc/%d/fd/%d", pid, order[i]);
        len = readlink(path, s->target[i], sizeof(s->target[i]) - 1);
        s->target[i][len > 0 ? len : 0] = 0;
    }
}

static bool fds_equal(const FdSet *a, const FdSet *b)
{
    if (a->n != b->n)
        return false;
    for (int i = 0; i < a->n; i++) {
        if (a->fd[i] != b->fd[i] || strcmp(a->target[i], b->target[i]) != 0)
            return false;
    }
    return true;
}

static bool fd_in(const FdSet *s, int fd, const char *target)
{
    for (int i = 0; i < s->n; i++) {
        if (s->fd[i] == fd && !strcmp(s->target[i], target))
            return true;
    }
    return false;
}

static void check_fds(Test *t, const FdSet *before, const char *label)
{
    FdSet after;
    bool same;

    snapshot_fds(t->wm_pid, &after);
    same = fds_equal(before, &after);
    check(t, same, label, "xfwm4 has %d file descriptors, had %d", after.n, before->n);
    if (same)
        return;
    for (int i = 0; i < after.n; i++) {
        if (!fd_in(before, after.fd[i], after.target[i]))
            note("new fd %d -> %s", after.fd[i], after.target[i]);
    }
    for (int i = 0; i < before->n; i++) {
        if (!fd_in(&after, before->fd[i], before->target[i]))
            note("lost fd %d -> %s", before->fd[i], before->target[i]);
    }
}

/* What a taskbar close button sends; the title bar button and Alt+F4 end in the same clientClose(). */
static void request_close(Test *t, Window win)
{
    XEvent ev;

    memset(&ev, 0, sizeof(ev));
    ev.xclient.type = ClientMessage;
    ev.xclient.window = win;
    ev.xclient.message_type = t->a_close_window;
    ev.xclient.format = 32;
    ev.xclient.data.l[0] = CurrentTime;
    ev.xclient.data.l[1] = 2;        /* source indication: pager */
    XSendEvent(t->dpy, t->root, False,
               SubstructureNotifyMask | SubstructureRedirectMask, &ev);
    XSync(t->dpy, False);
}

static void tap_key(Test *t, KeySym ks)
{
    KeyCode kc = XKeysymToKeycode(t->dpy, ks);

    XTestFakeKeyEvent(t->dpy, kc, True, CurrentTime);
    XTestFakeKeyEvent(t->dpy, kc, False, CurrentTime);
}

/* "No" is the default answer of the dialog, "Yes" has the mnemonic Alt+Y. */
static void answer_dialog(Test *t, Window dialog, bool yes)
{
    XSetInputFocus(t->dpy, dialog, RevertToParent, CurrentTime);
    if (yes) {
        KeyCode alt = XKeysymToKeycode(t->dpy, XK_Alt_L);

        XTestFakeKeyEvent(t->dpy, alt, True, CurrentTime);
        tap_key(t, XK_y);
        XTestFakeKeyEvent(t->dpy, alt, False, CurrentTime);
    } else {
        tap_key(t, XK_Return);
    }
    XSync(t->dpy, False);
}

/* A window made by this process: shows that xfwm4 still manages windows. */
static void probe_window(Test *t, const char *label)
{
    Window win = XCreateSimpleWindow(t->dpy, t->root, 200, 200, 120, 80, 0, 0, 0);
    WaitResult r;
    bool ok;

    set_vm_props(t->dpy, win, 0);
    XSelectInput(t->dpy, win, StructureNotifyMask | PropertyChangeMask);
    XMapWindow(t->dpy, win);
    XSync(t->dpy, False);
    r = wait_until(t, framed_pred, &win, WAIT_MS);
    ok = check(t, r == WAIT_OK, label, "probe window not framed: %s", wait_name(r));
    XDestroyWindow(t->dpy, win);
    XSync(t->dpy, False);
    if (ok) {
        r = wait_until(t, gone_pred, &win, WAIT_MS);
        check(t, r == WAIT_OK, "the probe window is released again", "%s", wait_name(r));
    }
}

static void check_alive(Test *t, const char *label)
{
    check(t, !wm_died(t), label, "xfwm4 has exited");
}

static void check_no_helper(Test *t, const char *label)
{
    pid_t helpers[4];
    int n = find_helpers(helpers, 4);

    check(t, n == 0, label, "%d helper-dialog process(es) left, first pid %d", n, helpers[0]);
}

static bool adopt_victim(Test *t, Victim *v, int rfd)
{
    struct pollfd pfd = { .fd = rfd, .events = POLLIN };
    WaitResult r;

    if (poll(&pfd, 1, WAIT_MS) != 1 ||
        read(rfd, &v->win, sizeof(v->win)) != (ssize_t) sizeof(v->win)) {
        check(t, false, "the application creates its window", "no window was reported");
        return false;
    }
    close(rfd);
    XSelectInput(t->dpy, v->win, StructureNotifyMask | PropertyChangeMask);
    r = wait_until(t, framed_pred, &v->win, WAIT_MS);
    return check(t, r == WAIT_OK, "xfwm4 frames the window of the application",
                 "window not framed: %s", wait_name(r));
}

/* Closes the victim and waits for the dialog xfwm4 starts once the ping stays unanswered. */
static bool open_dialog(Test *t, Victim *v, DialogCtx *d, Helper *h)
{
    pid_t helpers[4];
    int64_t start = now_ms();
    WaitResult r;
    int n;

    memset(d, 0, sizeof(*d));
    memset(h, 0, sizeof(*h));
    h->pidfd = -1;
    d->victim = v->win;
    request_close(t, v->win);
    r = wait_until(t, dialog_pred, d, DIALOG_WAIT_MS);
    if (!check(t, r == WAIT_OK, "the dialog opens when the window does not answer the ping",
               "no dialog: %s", wait_name(r)))
        return false;
    note("dialog window 0x%lx opened %d ms after the close request (ping timeout %d ms)",
         d->dialog, (int) (now_ms() - start), PING_TIMEOUT_MS);

    n = find_helpers(helpers, 4);
    if (!check(t, n == 1, "exactly one helper-dialog process runs", "%d running", n)) {
        describe_processes();
        return false;
    }
    h->pid = helpers[0];
    h->pidfd = pidfd_open_(h->pid);
    check(t, window_pid(t, d->dialog) == h->pid, "the dialog window belongs to that process",
          "_NET_WM_PID of the window is %d, the process is %d", window_pid(t, d->dialog), h->pid);
    note("helper-dialog pid %d", h->pid);
    return h->pidfd >= 0;
}

static void scenario_window_gone(Test *t, Victim *v, bool destroy)
{
    DialogCtx d;
    Helper h;
    FdSet fds;
    WaitResult r;

    snapshot_fds(t->wm_pid, &fds);
    if (!open_dialog(t, v, &d, &h))
        return;

    if (destroy)
        XDestroyWindow(t->dpy, v->win);
    else
        XUnmapWindow(t->dpy, v->win);
    XSync(t->dpy, False);

    r = wait_process(t, h.pidfd, WAIT_MS);
    check(t, r == WAIT_OK, "helper-dialog is ended when its window goes away", "%s", wait_name(r));
    r = wait_until(t, gone_pred, &d.dialog, WAIT_MS);
    check(t, r == WAIT_OK, "the dialog window is released", "%s", wait_name(r));
    probe_window(t, "xfwm4 still manages new windows");
    check_alive(t, "xfwm4 is still running");
    check_no_helper(t, "no helper-dialog process is left");
    check_fds(t, &fds, "xfwm4 has the file descriptors it had before the dialog");
}

static bool victim_ended_by_sigkill(Test *t, Victim *v)
{
    WaitResult r = wait_process(t, v->pidfd, WAIT_MS);
    int status = 0;

    if (r != WAIT_OK)
        return check(t, false, "End Process ends the application", "%s", wait_name(r));
    if (waitpid(v->pid, &status, WNOHANG) != v->pid)
        return check(t, false, "End Process ends the application", "the process was not reaped");
    return check(t, WIFSIGNALED(status) && WTERMSIG(status) == SIGKILL,
                 "End Process ends the application with SIGKILL", "wait status 0x%x", status);
}

static void scenario_dialog_actions(Test *t, Victim *v)
{
    DialogCtx d1, d2;
    Helper h1, h2;
    FdSet fds;
    WaitResult r;

    snapshot_fds(t->wm_pid, &fds);

    if (!open_dialog(t, v, &d1, &h1))
        return;
    answer_dialog(t, d1.dialog, false);
    r = wait_process(t, h1.pidfd, WAIT_MS);
    check(t, r == WAIT_OK, "Keep Waiting closes the dialog", "%s", wait_name(r));
    r = wait_until(t, gone_pred, &d1.dialog, WAIT_MS);
    check(t, r == WAIT_OK, "the dialog window is released after Keep Waiting", "%s", wait_name(r));
    check(t, is_managed(t, v->win) && kill(v->pid, 0) == 0,
          "Keep Waiting keeps the window and the application", "window or application is gone");
    check_no_helper(t, "no helper-dialog process is left after Keep Waiting");
    check_fds(t, &fds, "no file descriptor is left after Keep Waiting");

    if (!open_dialog(t, v, &d2, &h2))
        return;
    check(t, h2.pid != h1.pid, "a second close request opens a new dialog",
          "same helper-dialog pid %d", h2.pid);
    answer_dialog(t, d2.dialog, true);
    r = wait_process(t, h2.pidfd, WAIT_MS);
    check(t, r == WAIT_OK, "End Process closes the dialog", "%s", wait_name(r));
    victim_ended_by_sigkill(t, v);
    r = wait_until(t, gone_pred, &v->win, WAIT_MS);
    check(t, r == WAIT_OK, "the window of the ended application is released", "%s", wait_name(r));
    probe_window(t, "xfwm4 still manages new windows");
    check_alive(t, "xfwm4 is still running");
    check_no_helper(t, "no helper-dialog process is left after End Process");
    check_fds(t, &fds, "no file descriptor is left after End Process");
}

static void scenario_responsive(Test *t, Victim *v)
{
    FdSet fds;
    int status = 0;
    WaitResult r;

    snapshot_fds(t->wm_pid, &fds);
    request_close(t, v->win);
    r = wait_until(t, gone_pred, &v->win, WAIT_MS);
    check(t, r == WAIT_OK, "a window that answers the ping closes normally", "%s", wait_name(r));
    check(t, waitpid(v->pid, &status, 0) == v->pid && WIFEXITED(status) && WEXITSTATUS(status) == 0,
          "the application handled WM_DELETE_WINDOW and exited", "wait status 0x%x", status);
    probe_window(t, "xfwm4 still manages new windows");
    check_alive(t, "xfwm4 is still running");
    check_no_helper(t, "no helper-dialog process was ever needed");
    check_fds(t, &fds, "xfwm4 has the file descriptors it had before");
}

static void scenario_churn(Test *t)
{
    Window wins[CHURN_WINDOWS];
    FdSet fds;
    bool framed = true, released = true;

    snapshot_fds(t->wm_pid, &fds);
    for (int i = 0; i < CHURN_WINDOWS; i++) {
        wins[i] = XCreateSimpleWindow(t->dpy, t->root, 10 + i, 10 + i, 100, 80, 0, 0, 0);
        set_vm_props(t->dpy, wins[i], 0);
        XSelectInput(t->dpy, wins[i], StructureNotifyMask | PropertyChangeMask);
        XMapWindow(t->dpy, wins[i]);
    }
    XSync(t->dpy, False);
    for (int i = 0; i < CHURN_WINDOWS; i++)
        framed &= wait_until(t, framed_pred, &wins[i], WAIT_MS) == WAIT_OK;
    check(t, framed, "xfwm4 frames all windows", "a window was not framed");
    for (int i = 0; i < CHURN_WINDOWS; i++)
        XDestroyWindow(t->dpy, wins[i]);
    XSync(t->dpy, False);
    for (int i = 0; i < CHURN_WINDOWS; i++)
        released &= wait_until(t, gone_pred, &wins[i], WAIT_MS) == WAIT_OK;
    check(t, released, "xfwm4 releases all windows", "a window was not released");
    probe_window(t, "xfwm4 still manages new windows");
    check_alive(t, "xfwm4 is still running");
    check_fds(t, &fds, "xfwm4 has the file descriptors it had before");
}

static void usage(void)
{
    fprintf(stderr, "usage: xfwm4_dialog_test destroy|unmap|dialog-actions|responsive|churn\n");
    exit(2);
}

int main(int argc, char **argv)
{
    const char *scenario, *wm_pid_env = getenv("XFWM4_PID");
    bool needs_victim, responsive;
    Victim victim = { .pid = -1, .pidfd = -1 };
    int rfd = -1;
    Test t;

    if (argc != 2 || !wm_pid_env)
        usage();
    scenario = argv[1];
    if (strcmp(scenario, "destroy") && strcmp(scenario, "unmap") &&
        strcmp(scenario, "dialog-actions") && strcmp(scenario, "responsive") &&
        strcmp(scenario, "churn"))
        usage();
    needs_victim = strcmp(scenario, "churn") != 0;
    responsive = strcmp(scenario, "responsive") == 0;

    memset(&t, 0, sizeof(t));
    XSetErrorHandler(ignore_x_error);
    t.dpy = XOpenDisplay(NULL);
    if (!t.dpy) {
        fprintf(stderr, "cannot open the display\n");
        return 2;
    }
    {
        int ev, err, major, minor;

        if (!XTestQueryExtension(t.dpy, &ev, &err, &major, &minor)) {
            fprintf(stderr, "the X server has no XTEST extension\n");
            return 2;
        }
    }
    t.root = DefaultRootWindow(t.dpy);
    t.a_wm_check = XInternAtom(t.dpy, "_NET_SUPPORTING_WM_CHECK", False);
    t.a_client_list = XInternAtom(t.dpy, "_NET_CLIENT_LIST", False);
    t.a_frame_extents = XInternAtom(t.dpy, "_NET_FRAME_EXTENTS", False);
    t.a_close_window = XInternAtom(t.dpy, "_NET_CLOSE_WINDOW", False);
    t.wm_pid = atoi(wm_pid_env);
    t.wm_pidfd = pidfd_open_(t.wm_pid);
    if (t.wm_pidfd < 0) {
        fprintf(stderr, "cannot watch xfwm4 (pid %d): %s\n", t.wm_pid, strerror(errno));
        return 2;
    }
    XSelectInput(t.dpy, t.root, PropertyChangeMask);

    printf("scenario %s, xfwm4 pid %d\n", scenario, t.wm_pid);
    fflush(stdout);
    if (wait_until(&t, wm_ready_pred, NULL, WAIT_MS) != WAIT_OK) {
        fprintf(stderr, "xfwm4 is not the window manager of this display\n");
        return 2;
    }
    if (needs_victim && !spawn_victim(&t, &victim, &rfd, responsive)) {
        fprintf(stderr, "cannot start the application\n");
        return 2;
    }
    if (!needs_victim || adopt_victim(&t, &victim, rfd)) {
        if (!strcmp(scenario, "destroy"))
            scenario_window_gone(&t, &victim, true);
        else if (!strcmp(scenario, "unmap"))
            scenario_window_gone(&t, &victim, false);
        else if (!strcmp(scenario, "dialog-actions"))
            scenario_dialog_actions(&t, &victim);
        else if (!strcmp(scenario, "responsive"))
            scenario_responsive(&t, &victim);
        else
            scenario_churn(&t);
    }

    if (victim.pid > 0) {
        kill(victim.pid, SIGKILL);
        waitpid(victim.pid, NULL, 0);
    }
    printf("RESULT: %d checks, %d failures\n", t.checks, t.failures);
    return t.failures || !t.checks ? 1 : 0;
}
