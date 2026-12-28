/*
 * Integration test for Alt+Tab window cycling of xfwm4.
 *
 * It drives a running xfwm4 on $DISPLAY with real key presses and pointer
 * motion (XTEST) while windows come and go, the way a Qubes user and a VM do.
 * Windows labeled like VM windows are created, destroyed, unmapped and
 * minimized by this process, standing in for qubes-guid. The test checks which
 * window is activated at the end, that xfwm4 keeps running and managing
 * windows, and that it released the keyboard.
 *
 * Environment:
 *   DISPLAY    the X server xfwm4 manages
 *   XFWM4_PID  the pid of that xfwm4
 *
 * Usage: xfwm4_alttab_test <scenario>
 *   multi_unmap       the selected window of two is unmapped
 *   multi_destroy     the selected window of two is destroyed
 *   multi_minimized   a minimized window in the list is unmapped
 *   single_last_unmap the only window is unmapped
 *   flush_over_root   a window is destroyed after Alt is released with the
 *                     pointer over the bare desktop
 *   hovered_destroy   the window under the pointer is destroyed, then the
 *                     list is clicked
 *   switch            Alt+Tab activates the previous window
 *   switch_twice      Alt+Tab+Tab activates the one before
 *   switch_reverse    Alt+Shift+Tab activates the last one
 *   cancel            Escape keeps the window
 *   remove_other      a window that is not selected is destroyed
 *   remove_selected   the selected window of three is destroyed
 *   click_icon        clicking an icon activates its window
 *
 * No sleeps: every wait is an X event or the end of xfwm4, and every step that
 * needs xfwm4 to have handled earlier events asks it a question it answers from
 * its main loop (_NET_REQUEST_FRAME_EXTENTS). The timeouts only bound the waits.
 *
 * Build: gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *            xfwm4_alttab_test.c -lX11 -lXtst
 */
#define _GNU_SOURCE

#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/extensions/XTest.h>
#include <X11/keysym.h>
#include <errno.h>
#include <poll.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

#define WAIT_MS 10000
#define WIN_W 240
#define WIN_H 140
#define PARK_X 100
#define PARK_Y 700

typedef struct {
    Display *dpy;
    Window root;
    pid_t wm_pid;
    int wm_pidfd;
    Atom a_wm_check;
    Atom a_client_list;
    Atom a_active;
    Atom a_frame_extents;
    Atom a_request_extents;
    Atom a_wm_state;
    KeyCode alt, tab, shift, escape;
    Window popup;
    bool popup_armed;
    bool popup_unmapped;
    int ungrabs;
    int failures;
    int checks;
} Test;

typedef enum { WAIT_OK, WAIT_TIMEOUT, WAIT_WM_DIED } WaitResult;
typedef enum { GONE_WITHDRAW, GONE_DESTROY } Gone;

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

/* A failed step ends the scenario: what follows would only repeat the failure. */
#define REQUIRE(t, cond, label, ...) \
    do { if (!check((t), (cond), (label), __VA_ARGS__)) return; } while (0)

static const char *wait_name(WaitResult r)
{
    switch (r) {
    case WAIT_OK: return "ok";
    case WAIT_TIMEOUT: return "timed out";
    default: return "xfwm4 exited";
    }
}

static bool wm_died(Test *t)
{
    return fd_ready(t->wm_pidfd);
}

/*
 * The Alt+Tab window is the override-redirect window of xfwm4 that is mapped
 * once a cycle was asked for (its outline window is called xfwm4-wireframe);
 * its unmapping ends the cycle.
 */
static bool is_tabwin(Test *t, Window w)
{
    XClassHint ch = { NULL, NULL };
    bool tabwin = XGetClassHint(t->dpy, w, &ch) && ch.res_name && !strcmp(ch.res_name, "xfwm4");

    if (ch.res_name)
        XFree(ch.res_name);
    if (ch.res_class)
        XFree(ch.res_class);
    return tabwin;
}

static void handle_event(Test *t, const XEvent *ev)
{
    switch (ev->type) {
    case MapNotify:
        if (t->popup_armed && t->popup == None && ev->xmap.override_redirect &&
            is_tabwin(t, ev->xmap.window))
            t->popup = ev->xmap.window;
        break;
    case UnmapNotify:
        if (t->popup != None && ev->xunmap.window == t->popup)
            t->popup_unmapped = true;
        break;
    case DestroyNotify:
        if (t->popup != None && ev->xdestroywindow.window == t->popup)
            t->popup_unmapped = true;
        break;
    case FocusIn:
        if (ev->xfocus.mode == NotifyUngrab)
            t->ungrabs++;
        break;
    default:
        break;
    }
}

static void drain_events(Test *t)
{
    while (XPending(t->dpy) > 0) {
        XEvent ev;

        XNextEvent(t->dpy, &ev);
        handle_event(t, &ev);
    }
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

static Window get_window_prop(Test *t, Window w, Atom prop)
{
    Atom type;
    int format;
    unsigned long n = 0, left = 0;
    unsigned char *data = NULL;
    Window value = None;

    if (XGetWindowProperty(t->dpy, w, prop, 0, 1, False, XA_WINDOW, &type, &format,
                           &n, &left, &data) == Success &&
        type == XA_WINDOW && format == 32 && n == 1)
        value = *(Window *) data;
    if (data)
        XFree(data);
    return value;
}

static bool is_managed(Test *t, Window w)
{
    Atom type;
    int format;
    unsigned long n = 0, left = 0;
    unsigned char *data = NULL;
    bool found = false;

    if (XGetWindowProperty(t->dpy, t->root, t->a_client_list, 0, 4096, False, XA_WINDOW,
                           &type, &format, &n, &left, &data) == Success &&
        type == XA_WINDOW && format == 32) {
        for (unsigned long i = 0; i < n; i++)
            found |= ((Window *) data)[i] == w;
    }
    if (data)
        XFree(data);
    return found;
}

static bool has_frame_extents(Test *t, Window w)
{
    Atom type;
    int format;
    unsigned long n = 0, left = 0;
    unsigned char *data = NULL;
    bool ok;

    if (XGetWindowProperty(t->dpy, w, t->a_frame_extents, 0, 4, False, XA_CARDINAL,
                           &type, &format, &n, &left, &data) != Success)
        return false;
    ok = type == XA_CARDINAL && format == 32 && n == 4;
    if (data)
        XFree(data);
    return ok;
}

static bool framed_pred(Test *t, void *p)
{
    Window w = *(Window *) p, root_ret, parent_ret, *children = NULL;
    unsigned int nchildren = 0;

    if (!has_frame_extents(t, w) ||
        !XQueryTree(t->dpy, w, &root_ret, &parent_ret, &children, &nchildren))
        return false;
    if (children)
        XFree(children);
    return parent_ret != t->root;
}

static bool gone_pred(Test *t, void *p)
{
    return !is_managed(t, *(Window *) p);
}

static bool active_pred(Test *t, void *p)
{
    return get_window_prop(t, t->root, t->a_active) == *(Window *) p;
}

static bool other_active_pred(Test *t, void *p)
{
    Window a = get_window_prop(t, t->root, t->a_active);

    return a != None && a != *(Window *) p;
}

static bool wm_ready_pred(Test *t, void *p)
{
    (void) p;
    return get_window_prop(t, t->root, t->a_wm_check) != None;
}

static bool popup_mapped_pred(Test *t, void *p)
{
    (void) p;
    return t->popup != None;
}

static bool popup_gone_pred(Test *t, void *p)
{
    (void) p;
    return t->popup_unmapped;
}

static bool ungrab_pred(Test *t, void *p)
{
    (void) p;
    return t->ungrabs > 0;
}

static bool extents_pred(Test *t, void *p)
{
    return has_frame_extents(t, *(Window *) p);
}

static bool iconic_pred(Test *t, void *p)
{
    Atom type;
    int format;
    unsigned long n = 0, left = 0;
    unsigned char *data = NULL;
    bool iconic = false;

    if (XGetWindowProperty(t->dpy, *(Window *) p, t->a_wm_state, 0, 2, False, t->a_wm_state,
                           &type, &format, &n, &left, &data) == Success &&
        type == t->a_wm_state && n >= 1)
        iconic = ((unsigned long *) data)[0] == IconicState;
    if (data)
        XFree(data);
    return iconic;
}

/*
 * xfwm4 answers _NET_REQUEST_FRAME_EXTENTS from its main loop, after the events
 * it received before. When the answer is there, xfwm4 has handled everything
 * this process sent earlier. While Alt+Tab runs the filter chain hands such
 * events on, so the barrier works then too.
 */
static WaitResult barrier(Test *t)
{
    Window bar = XCreateSimpleWindow(t->dpy, t->root, 0, 0, 10, 10, 0, 0, 0);
    XEvent ev;
    WaitResult r;

    XSelectInput(t->dpy, bar, PropertyChangeMask);
    memset(&ev, 0, sizeof(ev));
    ev.xclient.type = ClientMessage;
    ev.xclient.window = bar;
    ev.xclient.message_type = t->a_request_extents;
    ev.xclient.format = 32;
    XSendEvent(t->dpy, t->root, False, SubstructureNotifyMask | SubstructureRedirectMask, &ev);
    XSync(t->dpy, False);
    r = wait_until(t, extents_pred, &bar, WAIT_MS);
    XDestroyWindow(t->dpy, bar);
    XSync(t->dpy, False);
    return r;
}

static bool synced(Test *t, const char *label)
{
    WaitResult r = barrier(t);

    return check(t, r == WAIT_OK, label, "%s", wait_name(r));
}

/* The properties qubes-gui-daemon sets in mkwindow() for a window of a VM. */
static void set_vm_props(Display *dpy, Window win, const char *vmname)
{
    unsigned char label = 3;

    XChangeProperty(dpy, win, XInternAtom(dpy, "_QUBES_VMNAME", False),
                    XInternAtom(dpy, "UTF8_STRING", False), 8, PropModeReplace,
                    (const unsigned char *) vmname, (int) strlen(vmname));
    XChangeProperty(dpy, win, XInternAtom(dpy, "_QUBES_LABEL", False),
                    XA_CARDINAL, 8, PropModeReplace, &label, 1);
}

/* Asks for the focus like a pager does, so that the focus order does not depend on xfwm4's own focus rules. */
static void request_active(Test *t, Window w)
{
    XEvent ev;

    memset(&ev, 0, sizeof(ev));
    ev.xclient.type = ClientMessage;
    ev.xclient.window = w;
    ev.xclient.message_type = t->a_active;
    ev.xclient.format = 32;
    ev.xclient.data.l[0] = 2;
    ev.xclient.data.l[1] = CurrentTime;
    XSendEvent(t->dpy, t->root, False, SubstructureNotifyMask | SubstructureRedirectMask, &ev);
    XSync(t->dpy, False);
}

/* Maps a window, waits until xfwm4 frames it and gives it the focus. */
static bool open_window(Test *t, Window *w, const char *name, const char *vmname, int x, int y)
{
    XWMHints hints = { .flags = InputHint, .input = True };
    WaitResult r;
    char label[96];

    XSizeHints size = { .flags = USPosition | USSize, .x = x, .y = y,
                        .width = WIN_W, .height = WIN_H };

    *w = XCreateSimpleWindow(t->dpy, t->root, x, y, WIN_W, WIN_H, 0, 0, 0);
    XStoreName(t->dpy, *w, name);
    XSetWMHints(t->dpy, *w, &hints);
    XSetWMNormalHints(t->dpy, *w, &size);
    if (vmname)
        set_vm_props(t->dpy, *w, vmname);
    XSelectInput(t->dpy, *w, StructureNotifyMask | PropertyChangeMask | FocusChangeMask);
    XMapWindow(t->dpy, *w);
    XSync(t->dpy, False);

    snprintf(label, sizeof(label), "xfwm4 frames and focuses the window %s", name);
    r = wait_until(t, framed_pred, w, WAIT_MS);
    if (r != WAIT_OK)
        return check(t, false, label, "not framed: %s", wait_name(r));
    request_active(t, *w);
    r = wait_until(t, active_pred, w, WAIT_MS);
    return check(t, r == WAIT_OK, label, "not focused: %s, the active window is 0x%lx",
                 wait_name(r), get_window_prop(t, t->root, t->a_active));
}

static void key(Test *t, KeyCode kc, bool down)
{
    XTestFakeKeyEvent(t->dpy, kc, down, CurrentTime);
    XFlush(t->dpy);
}

static void tap(Test *t, KeyCode kc)
{
    key(t, kc, true);
    key(t, kc, false);
}

static void click(Test *t)
{
    XTestFakeButtonEvent(t->dpy, 1, True, CurrentTime);
    XTestFakeButtonEvent(t->dpy, 1, False, CurrentTime);
    XFlush(t->dpy);
}

static void move_pointer(Test *t, int x, int y)
{
    Window root_ret, child_ret;
    int rx, ry, wx, wy;
    unsigned int mask;

    XTestFakeMotionEvent(t->dpy, DefaultScreen(t->dpy), x, y, CurrentTime);
    XSync(t->dpy, False);
    if (!XQueryPointer(t->dpy, t->root, &root_ret, &child_ret, &rx, &ry, &wx, &wy, &mask) ||
        rx != x || ry != y)
        note("the pointer is at (%d,%d), not at (%d,%d)", rx, ry, x, y);
}

static void move_pointer_over(Test *t, Window w)
{
    Window child;
    int x, y;

    XTranslateCoordinates(t->dpy, w, t->root, WIN_W / 2, WIN_H / 2, &x, &y, &child);
    move_pointer(t, x, y);
}

/* Alt+Tab (reverse: Alt+Shift+Tab); waits for the Alt+Tab window to appear. */
static bool cycle_start(Test *t, bool reverse)
{
    WaitResult r;

    t->popup = None;
    t->popup_unmapped = false;
    t->popup_armed = true;
    key(t, t->alt, true);
    if (reverse)
        key(t, t->shift, true);
    tap(t, t->tab);
    if (reverse)
        key(t, t->shift, false);
    r = wait_until(t, popup_mapped_pred, NULL, WAIT_MS);
    t->popup_armed = false;
    if (!check(t, r == WAIT_OK, "the Alt+Tab window appears", "%s", wait_name(r)))
        return false;
    if (!synced(t, "xfwm4 handled the keys"))
        return false;
    t->ungrabs = 0;
    return true;
}

static bool popup_goes_away(Test *t, const char *label)
{
    WaitResult r = wait_until(t, popup_gone_pred, NULL, WAIT_MS);

    return check(t, r == WAIT_OK, label, "%s", wait_name(r));
}

static bool cycle_end(Test *t)
{
    key(t, t->alt, false);
    return popup_goes_away(t, "the Alt+Tab window goes away when Alt is released");
}

/* Like qubes-guid does when a window of a VM goes away; waits until xfwm4 let go of it. */
static bool remove_window(Test *t, Window w, Gone how, const char *label)
{
    WaitResult r;

    if (how == GONE_DESTROY)
        XDestroyWindow(t->dpy, w);
    else
        XWithdrawWindow(t->dpy, w, DefaultScreen(t->dpy));
    XSync(t->dpy, False);
    r = wait_until(t, gone_pred, &w, WAIT_MS);
    return check(t, r == WAIT_OK, label, "%s", wait_name(r));
}

static void check_active(Test *t, Window expected, const char *label)
{
    Window a = get_window_prop(t, t->root, t->a_active);

    check(t, a == expected, label, "active window is 0x%lx, expected 0x%lx", a, expected);
}

static void check_alive(Test *t, const char *label)
{
    check(t, !wm_died(t), label, "xfwm4 has exited");
}

static void check_keyboard_free(Test *t, const char *label)
{
    int r = XGrabKeyboard(t->dpy, t->root, False, GrabModeAsync, GrabModeAsync, CurrentTime);

    check(t, r == GrabSuccess, label, "XGrabKeyboard returned %d", r);
    if (r == GrabSuccess)
        XUngrabKeyboard(t->dpy, CurrentTime);
    XSync(t->dpy, False);
}

/* A window made after the cycle shows that xfwm4 still manages and focuses windows. */
static void probe_window(Test *t)
{
    Window win;

    if (open_window(t, &win, "probe", NULL, 600, 400)) {
        XDestroyWindow(t->dpy, win);
        XSync(t->dpy, False);
        check(t, wait_until(t, gone_pred, &win, WAIT_MS) == WAIT_OK,
              "the probe window is released again", "not released");
    }
}

/*
 * What every scenario checks once the Alt+Tab window is gone and the keys are
 * up. The keyboard grab of xfwm4 ends with the cycle, and the focus window sees
 * that as FocusIn; the reply to the barrier then comes after the activation.
 */
static void check_after(Test *t, Window expected, bool wait_end)
{
    if (wait_end) {
        WaitResult r = wait_until(t, ungrab_pred, NULL, WAIT_MS);

        REQUIRE(t, r == WAIT_OK, "xfwm4 ends the cycle and releases the keyboard", "%s", wait_name(r));
    }
    synced(t, "xfwm4 handled everything sent so far");
    check_alive(t, "xfwm4 is still running");
    if (expected != None)
        check_active(t, expected, "the expected window is active");
    check_keyboard_free(t, "xfwm4 released the keyboard");
    probe_window(t);
    check_alive(t, "xfwm4 is still running after the probe");
}

/* ---- a window goes away while the Alt+Tab window is shown ---- */

/* Two windows; the selected one goes away and the other one has the focus. */
static void scenario_multi(Test *t, Gone how)
{
    Window guest, trusted;

    REQUIRE(t, open_window(t, &guest, "guest", "[work] ", 900, 500), "the first window", "no");
    REQUIRE(t, open_window(t, &trusted, "trusted", NULL, 50, 50), "the second window", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    REQUIRE(t, remove_window(t, guest, how, "xfwm4 lets go of the selected window"),
            "removal", "no");
    synced(t, "xfwm4 handled the removal");
    REQUIRE(t, cycle_end(t), "Alt up", "no");
    check_after(t, trusted, true);
}

/* A minimized window of a VM is in the list and is unmapped while the Alt+Tab window is shown. */
static void scenario_multi_minimized(Test *t)
{
    Window one, two, guest, other, focus;
    WaitResult r;

    REQUIRE(t, open_window(t, &one, "trusted one", NULL, 50, 50), "the first window", "no");
    REQUIRE(t, open_window(t, &two, "trusted two", NULL, 400, 50), "the second window", "no");
    REQUIRE(t, open_window(t, &guest, "guest minimized", "[work] ", 900, 500),
            "the third window", "no");
    XIconifyWindow(t->dpy, guest, DefaultScreen(t->dpy));
    XSync(t->dpy, False);
    r = wait_until(t, iconic_pred, &guest, WAIT_MS);
    REQUIRE(t, r == WAIT_OK, "the window of the VM is minimized", "%s", wait_name(r));
    r = wait_until(t, other_active_pred, &guest, WAIT_MS);
    REQUIRE(t, r == WAIT_OK, "another window takes the focus", "%s", wait_name(r));
    focus = get_window_prop(t, t->root, t->a_active);
    REQUIRE(t, focus == one || focus == two, "a trusted window has the focus", "0x%lx", focus);
    other = focus == one ? two : one;

    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    REQUIRE(t, remove_window(t, guest, GONE_WITHDRAW, "xfwm4 lets go of the minimized window"),
            "removal", "no");
    synced(t, "xfwm4 handled the removal");
    REQUIRE(t, cycle_end(t), "Alt up", "no");
    check_after(t, other, true);
}

/* The only window goes away; xfwm4 ends the cycle by itself and activates nothing. */
static void scenario_single_last_unmap(Test *t)
{
    Window guest;

    REQUIRE(t, open_window(t, &guest, "guest only", "[work] ", 900, 500), "the window", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    REQUIRE(t, remove_window(t, guest, GONE_WITHDRAW, "xfwm4 lets go of the only window"),
            "removal", "no");
    REQUIRE(t, popup_goes_away(t, "the Alt+Tab window goes away when the last window is gone"),
            "popup", "no");
    key(t, t->alt, false);
    check_after(t, None, false);
}

/*
 * The pointer is over the bare desktop, under the Alt+Tab window. After Alt is
 * released xfwm4 waits for the pointer to enter a window of its own, and a
 * window that goes away in the meantime must not be activated afterwards.
 */
static void scenario_flush_over_root(Test *t)
{
    Window guest, trusted;

    REQUIRE(t, open_window(t, &guest, "guest", "[work] ", 900, 500), "the first window", "no");
    REQUIRE(t, open_window(t, &trusted, "trusted", NULL, 50, 50), "the second window", "no");
    move_pointer(t, 640, 400);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    REQUIRE(t, cycle_end(t), "Alt up", "no");
    REQUIRE(t, remove_window(t, guest, GONE_DESTROY, "xfwm4 lets go of the selected window"),
            "removal", "no");
    synced(t, "xfwm4 handled the removal");
    move_pointer_over(t, trusted);
    check_after(t, trusted, true);
}

/* ---- Alt+Tab as users use it ---- */

typedef struct {
    Window a, b, c;
} Three;

/* c has the focus, b had it before, a before b: the list reads c, b, a from the left. */
static bool open_three(Test *t, Three *w)
{
    return open_window(t, &w->a, "window a", "[work] ", 50, 50) &&
           open_window(t, &w->b, "window b", "[personal] ", 400, 50) &&
           open_window(t, &w->c, "window c", NULL, 750, 50);
}

static void scenario_switch(Test *t, int tabs, bool reverse, char expected_window)
{
    Three w;

    REQUIRE(t, open_three(t, &w), "three windows", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, reverse), "Alt+Tab", "no");
    for (int i = 1; i < tabs; i++) {
        tap(t, t->tab);
        synced(t, "xfwm4 handled the key");
    }
    REQUIRE(t, cycle_end(t), "Alt up", "no");
    check_after(t, expected_window == 'a' ? w.a : expected_window == 'b' ? w.b : w.c, true);
}

static void scenario_cancel(Test *t)
{
    Three w;

    REQUIRE(t, open_three(t, &w), "three windows", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    tap(t, t->escape);
    REQUIRE(t, popup_goes_away(t, "the Alt+Tab window goes away on Escape"), "popup", "no");
    key(t, t->alt, false);
    check_after(t, w.c, true);
}

static void scenario_remove(Test *t, bool selected)
{
    Three w;

    REQUIRE(t, open_three(t, &w), "three windows", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    REQUIRE(t, remove_window(t, selected ? w.b : w.a, GONE_DESTROY,
                             selected ? "xfwm4 lets go of the selected window"
                                      : "xfwm4 lets go of a window that is not selected"),
            "removal", "no");
    synced(t, "xfwm4 handled the removal");
    REQUIRE(t, cycle_end(t), "Alt up", "no");
    check_after(t, selected ? w.a : w.b, true);
}

/* ---- the pointer in the Alt+Tab window ---- */

/* The icon of the i-th window of n, from the left, is in the upper part of the Alt+Tab window. */
static bool icon_position(Test *t, int i, int n, int *x, int *y)
{
    XWindowAttributes attr;

    if (!XGetWindowAttributes(t->dpy, t->popup, &attr))
        return false;
    *x = attr.x + attr.width * (2 * i + 1) / (2 * n);
    *y = attr.y + attr.height / 3;
    note("the Alt+Tab window is at (%d,%d) and %dx%d; icon %d of %d at (%d,%d)",
         attr.x, attr.y, attr.width, attr.height, i, n, *x, *y);
    return true;
}

/* A point of the Alt+Tab window that is not over an icon: its label. */
static bool label_position(Test *t, int *x, int *y)
{
    XWindowAttributes attr;

    if (!XGetWindowAttributes(t->dpy, t->popup, &attr))
        return false;
    *x = attr.x + attr.width / 2;
    *y = attr.y + attr.height - 8;
    note("the Alt+Tab window is at (%d,%d) and %dx%d; label at (%d,%d)",
         attr.x, attr.y, attr.width, attr.height, *x, *y);
    return true;
}

/* Hovers the icon of window a (the rightmost), which is then destroyed, and clicks the list. */
static void scenario_hovered_destroy(Test *t)
{
    Three w;
    int x, y;

    REQUIRE(t, open_three(t, &w), "three windows", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    synced(t, "the Alt+Tab window has its final size");
    REQUIRE(t, icon_position(t, 2, 3, &x, &y), "the position of the third icon", "no");
    move_pointer(t, x, y);
    synced(t, "xfwm4 handled the pointer entering the icon");
    REQUIRE(t, remove_window(t, w.a, GONE_DESTROY, "xfwm4 lets go of the window under the pointer"),
            "removal", "no");
    synced(t, "xfwm4 handled the removal");
    REQUIRE(t, label_position(t, &x, &y), "the position of the label", "no");
    move_pointer(t, x, y);
    synced(t, "xfwm4 handled the pointer leaving");
    click(t);
    REQUIRE(t, popup_goes_away(t, "the Alt+Tab window goes away on the click"), "popup", "no");
    key(t, t->alt, false);
    move_pointer_over(t, w.c);
    check_after(t, w.b, true);
}

/* Clicking the icon of window a (the rightmost) activates it. */
static void scenario_click_icon(Test *t)
{
    Three w;
    int x, y;

    REQUIRE(t, open_three(t, &w), "three windows", "no");
    move_pointer(t, PARK_X, PARK_Y);
    REQUIRE(t, cycle_start(t, false), "Alt+Tab", "no");
    synced(t, "the Alt+Tab window has its final size");
    REQUIRE(t, icon_position(t, 2, 3, &x, &y), "the position of the third icon", "no");
    move_pointer(t, x, y);
    synced(t, "xfwm4 handled the pointer entering the icon");
    click(t);
    REQUIRE(t, popup_goes_away(t, "the Alt+Tab window goes away on the click"), "popup", "no");
    key(t, t->alt, false);
    move_pointer_over(t, w.c);
    check_after(t, w.a, true);
}

/*
 * Takes over the manager selection of the screen, which is what xfwm4 --replace
 * does: xfwm4 then leaves from its main loop. A signal would do, but the signal
 * handler of xfwm4 calls gtk_main_quit(), which takes a lock the interrupted
 * main loop may hold, so a SIGTERM can hang xfwm4.
 */
static void ask_xfwm4_to_exit(Test *t)
{
    char name[32];
    Window owner = XCreateSimpleWindow(t->dpy, t->root, 0, 0, 1, 1, 0, 0, 0);

    snprintf(name, sizeof(name), "WM_S%d", DefaultScreen(t->dpy));
    XSetSelectionOwner(t->dpy, XInternAtom(t->dpy, name, False), owner, CurrentTime);
    XSync(t->dpy, False);
}

static void usage(void)
{
    fprintf(stderr, "usage: xfwm4_alttab_test multi_unmap|multi_destroy|multi_minimized|"
            "single_last_unmap|flush_over_root|hovered_destroy|switch|switch_twice|"
            "switch_reverse|cancel|remove_other|remove_selected|click_icon\n");
    exit(2);
}

int main(int argc, char **argv)
{
    const char *scenario, *wm_pid_env = getenv("XFWM4_PID");
    int ev, err, major, minor;
    Test t;

    if (argc != 2 || !wm_pid_env)
        usage();
    scenario = argv[1];

    memset(&t, 0, sizeof(t));
    XSetErrorHandler(ignore_x_error);
    t.dpy = XOpenDisplay(NULL);
    if (!t.dpy) {
        fprintf(stderr, "cannot open the display\n");
        return 2;
    }
    if (!XTestQueryExtension(t.dpy, &ev, &err, &major, &minor)) {
        fprintf(stderr, "the X server has no XTEST extension\n");
        return 2;
    }
    t.root = DefaultRootWindow(t.dpy);
    t.a_wm_check = XInternAtom(t.dpy, "_NET_SUPPORTING_WM_CHECK", False);
    t.a_client_list = XInternAtom(t.dpy, "_NET_CLIENT_LIST", False);
    t.a_active = XInternAtom(t.dpy, "_NET_ACTIVE_WINDOW", False);
    t.a_frame_extents = XInternAtom(t.dpy, "_NET_FRAME_EXTENTS", False);
    t.a_request_extents = XInternAtom(t.dpy, "_NET_REQUEST_FRAME_EXTENTS", False);
    t.a_wm_state = XInternAtom(t.dpy, "WM_STATE", False);
    t.alt = XKeysymToKeycode(t.dpy, XK_Alt_L);
    t.tab = XKeysymToKeycode(t.dpy, XK_Tab);
    t.shift = XKeysymToKeycode(t.dpy, XK_Shift_L);
    t.escape = XKeysymToKeycode(t.dpy, XK_Escape);
    t.wm_pid = atoi(wm_pid_env);
    t.wm_pidfd = (int) syscall(SYS_pidfd_open, t.wm_pid, 0);
    if (t.wm_pidfd < 0) {
        fprintf(stderr, "cannot watch xfwm4 (pid %d): %s\n", t.wm_pid, strerror(errno));
        return 2;
    }
    XSelectInput(t.dpy, t.root, PropertyChangeMask | SubstructureNotifyMask);

    printf("scenario %s, xfwm4 pid %d\n", scenario, t.wm_pid);
    fflush(stdout);
    if (wait_until(&t, wm_ready_pred, NULL, WAIT_MS) != WAIT_OK) {
        fprintf(stderr, "xfwm4 is not the window manager of this display\n");
        return 2;
    }

    if (!strcmp(scenario, "multi_unmap"))
        scenario_multi(&t, GONE_WITHDRAW);
    else if (!strcmp(scenario, "multi_destroy"))
        scenario_multi(&t, GONE_DESTROY);
    else if (!strcmp(scenario, "multi_minimized"))
        scenario_multi_minimized(&t);
    else if (!strcmp(scenario, "single_last_unmap"))
        scenario_single_last_unmap(&t);
    else if (!strcmp(scenario, "flush_over_root"))
        scenario_flush_over_root(&t);
    else if (!strcmp(scenario, "hovered_destroy"))
        scenario_hovered_destroy(&t);
    else if (!strcmp(scenario, "switch"))
        scenario_switch(&t, 1, false, 'b');
    else if (!strcmp(scenario, "switch_twice"))
        scenario_switch(&t, 2, false, 'a');
    else if (!strcmp(scenario, "switch_reverse"))
        scenario_switch(&t, 1, true, 'a');
    else if (!strcmp(scenario, "cancel"))
        scenario_cancel(&t);
    else if (!strcmp(scenario, "remove_other"))
        scenario_remove(&t, false);
    else if (!strcmp(scenario, "remove_selected"))
        scenario_remove(&t, true);
    else if (!strcmp(scenario, "click_icon"))
        scenario_click_icon(&t);
    else
        usage();

    ask_xfwm4_to_exit(&t);
    printf("RESULT: %d checks, %d failures\n", t.checks, t.failures);
    return t.failures || !t.checks ? 1 : 0;
}
