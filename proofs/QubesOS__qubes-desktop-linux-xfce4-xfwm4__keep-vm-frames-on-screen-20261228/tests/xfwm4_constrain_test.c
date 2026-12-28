/*
 * Integration test for the geometry constraints xfwm4 puts on Qubes VM windows.
 *
 * It talks to a running xfwm4 on $DISPLAY: it maps a top panel (strut) when the
 * layout has one and managed windows labeled the way qubes-gui-daemon labels VM
 * windows, sends the requests a VM can cause (ConfigureRequest, WM_NORMAL_HINTS)
 * and checks where the colored frame and the title bar end up.
 *
 * Usage: xfwm4_constrain_test [layout]
 *   single       one 1280x800 monitor with a 31 px top panel (default)
 *   multi        1920x1080 at +0+0 and 1920x1080 at +1920+0
 *   mixed        1920x1080 at +0+0 and 1280x720 at +1920+0
 *   mixed-rev    1280x720 at +0+0 and 1920x1080 at +1280+0
 *   multi-panel  like multi, with a 31 px top panel on the left monitor only
 *
 * Build: gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *            xfwm4_constrain_test.c -lX11 -lXinerama
 */
#define _GNU_SOURCE

#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/extensions/Xinerama.h>
#include <errno.h>
#include <poll.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define TOP_STRUT 31
#define WAIT_MS 4000
#define NET_WM_STATE_ADD 1
#define SOURCE_APPLICATION 1

typedef struct {
    int x, y, w, h;
} Rect;

typedef struct {
    const char *name;
    int n_monitors;
    Rect monitors[2];
    bool panel;
} Layout;

static const Layout layouts[] = {
    { "single", 1, { { 0, 0, 1280, 800 } }, true },
    { "multi", 2, { { 0, 0, 1920, 1080 }, { 1920, 0, 1920, 1080 } }, false },
    { "mixed", 2, { { 0, 0, 1920, 1080 }, { 1920, 0, 1280, 720 } }, false },
    { "mixed-rev", 2, { { 0, 0, 1280, 720 }, { 1280, 0, 1920, 1080 } }, false },
    { "multi-panel", 2, { { 0, 0, 1920, 1080 }, { 1920, 0, 1920, 1080 } }, true },
};

typedef struct {
    Window frame;
    int fx, fy, fw, fh;      /* frame, root coordinates */
    int cx, cy, cw, ch;      /* client area, root coordinates */
    int fl, fr, ft, fb;      /* _NET_FRAME_EXTENTS: left right top bottom */
} Geom;

typedef struct {
    Display *dpy;
    Window root;
    Window panel;
    Window win;
    const Layout *layout;
    Rect workarea[2];
    Rect screen_workarea;
    Atom a_frame_extents;
    Atom a_workarea;
    Atom a_net_wm_state;
    Atom a_net_wm_state_fullscreen;
    Atom a_net_wm_state_max_horz;
    Atom a_net_wm_state_max_vert;
    Atom a_net_wm_window_type;
    Atom a_net_wm_window_type_dock;
    Atom a_net_wm_strut;
    Atom a_net_wm_strut_partial;
    unsigned long configures;
    unsigned long configures_before;
    int failures;
    int checks;
} Test;

typedef struct {
    long flags;              /* PMinSize, PBaseSize, PMaxSize */
    int min_w, min_h, base_w, base_h, max_w, max_h;
} Hints;

typedef enum {
    REQ_MOVE_RESIZE, REQ_MOVE, REQ_RESIZE,
    REQ_RAW_MOVE_RESIZE, REQ_RAW_MOVE
} ReqKind;

typedef enum {
    LABEL_DOM0,
    LABEL_RED,
    /* The black label of a vault qube has color 0, which must not be taken for dom0. */
    LABEL_BLACK_RGB,         /* _QUBES_LABEL_COLOR 0x000000 and _QUBES_LABEL 8 */
    LABEL_BLACK_INDEX        /* _QUBES_LABEL 8 alone */
} Label;

static int64_t now_ms(void)
{
    struct timespec ts;

    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (int64_t) ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static Atom atom(Display *dpy, const char *name)
{
    return XInternAtom(dpy, name, False);
}

static void drain_events(Test *t)
{
    while (XPending(t->dpy) > 0) {
        XEvent ev;

        XNextEvent(t->dpy, &ev);
        if (ev.type == ConfigureNotify && ev.xconfigure.window == t->win)
            t->configures++;
    }
}

/* Wait for pred() to become true, woken by X events, never by a timer. */
static bool wait_until(Test *t, bool (*pred)(Test *), int timeout_ms)
{
    int64_t deadline = now_ms() + timeout_ms;

    for (;;) {
        XSync(t->dpy, False);
        drain_events(t);
        if (pred(t))
            return true;

        int remain = (int) (deadline - now_ms());
        if (remain <= 0)
            return false;

        struct pollfd pfd = { .fd = ConnectionNumber(t->dpy), .events = POLLIN };
        int r = poll(&pfd, 1, remain);
        if (r < 0 && errno != EINTR)
            return false;
        if (r == 0)
            return false;
    }
}

static bool get_prop_cardinal(Display *dpy, Window w, Atom prop,
                              unsigned long **out, int *nitems)
{
    Atom actual_type;
    int actual_format;
    unsigned long nitems_read = 0, bytes_left = 0;
    unsigned char *data = NULL;

    *out = NULL;
    *nitems = 0;
    if (XGetWindowProperty(dpy, w, prop, 0, 64, False, XA_CARDINAL,
                           &actual_type, &actual_format, &nitems_read,
                           &bytes_left, &data) != Success)
        return false;
    if (actual_type != XA_CARDINAL || actual_format != 32 || bytes_left != 0) {
        if (data)
            XFree(data);
        return false;
    }
    *out = (unsigned long *) data;
    *nitems = (int) nitems_read;
    return true;
}

/* 1: geometry read, 0: window not framed yet, -1: X error */
static int get_geom(Test *t, Window win, Geom *g)
{
    Window root_ret, parent_ret, child_ret, *children = NULL;
    unsigned int nchildren = 0;
    XWindowAttributes fa, ca;
    unsigned long *ext = NULL;
    int next = 0;

    memset(g, 0, sizeof(*g));
    if (!XQueryTree(t->dpy, win, &root_ret, &parent_ret, &children, &nchildren))
        return -1;
    if (children)
        XFree(children);
    if (parent_ret == t->root)
        return 0;
    g->frame = parent_ret;

    if (!get_prop_cardinal(t->dpy, win, t->a_frame_extents, &ext, &next))
        return 0;
    if (next != 4) {
        XFree(ext);
        return 0;
    }
    g->fl = (int) ext[0];
    g->fr = (int) ext[1];
    g->ft = (int) ext[2];
    g->fb = (int) ext[3];
    XFree(ext);

    if (!XGetWindowAttributes(t->dpy, parent_ret, &fa) ||
        !XGetWindowAttributes(t->dpy, win, &ca))
        return -1;
    if (!XTranslateCoordinates(t->dpy, parent_ret, t->root, 0, 0,
                               &g->fx, &g->fy, &child_ret) ||
        !XTranslateCoordinates(t->dpy, win, t->root, 0, 0,
                               &g->cx, &g->cy, &child_ret))
        return -1;
    g->fw = fa.width;
    g->fh = fa.height;
    g->cw = ca.width;
    g->ch = ca.height;
    return 1;
}

static bool framed_pred(Test *t)
{
    Geom g;

    return get_geom(t, t->win, &g) == 1;
}

static bool workarea_pred(Test *t)
{
    unsigned long *wa = NULL;
    int n = 0;
    bool ok = false;

    if (!get_prop_cardinal(t->dpy, t->root, t->a_workarea, &wa, &n))
        return false;
    for (int i = 0; i + 3 < n; i += 4) {
        if ((long) wa[i] == t->screen_workarea.x && (long) wa[i + 1] == t->screen_workarea.y &&
            (long) wa[i + 2] == t->screen_workarea.w &&
            (long) wa[i + 3] == t->screen_workarea.h)
            ok = true;
    }
    if (wa)
        XFree(wa);
    return ok;
}

static bool configure_seen(Test *t)
{
    return t->configures > t->configures_before;
}

static bool window_has_fullscreen_state(Test *t, Window win)
{
    Atom actual_type;
    int actual_format;
    unsigned long nitems = 0, bytes_left = 0;
    unsigned char *data = NULL;
    bool found = false;

    if (XGetWindowProperty(t->dpy, win, t->a_net_wm_state, 0, 16, False,
                           XA_ATOM, &actual_type, &actual_format, &nitems,
                           &bytes_left, &data) == Success) {
        Atom *atoms = (Atom *) data;

        for (unsigned long i = 0; i < nitems; i++) {
            if (atoms[i] == t->a_net_wm_state_fullscreen)
                found = true;
        }
        if (data)
            XFree(data);
    }
    return found;
}

static bool fullscreen_pred(Test *t)
{
    const Rect *m = &t->layout->monitors[0];
    Geom g;

    return window_has_fullscreen_state(t, t->win) &&
           get_geom(t, t->win, &g) == 1 &&
           g.cx == m->x && g.cy == m->y && g.cw == m->w && g.ch == m->h;
}

static bool check(Test *t, bool cond, const char *label, const char *fmt, ...)
{
    va_list ap;

    t->checks++;
    if (cond) {
        printf("PASS: %s\n", label);
        return true;
    }
    t->failures++;
    printf("FAIL: %s: ", label);
    va_start(ap, fmt);
    vprintf(fmt, ap);
    va_end(ap);
    printf("\n");
    return false;
}

static void print_geom(const char *tag, const Geom *g)
{
    printf("  %s: frame=(%d,%d) %dx%d client=(%d,%d) %dx%d extents=[%d,%d,%d,%d]\n",
           tag, g->fx, g->fy, g->fw, g->fh, g->cx, g->cy, g->cw, g->ch,
           g->fl, g->fr, g->ft, g->fb);
}

static bool frame_within(const Geom *g, const Rect *a)
{
    return g->fx >= a->x && g->fy >= a->y &&
           g->fx + g->fw <= a->x + a->w && g->fy + g->fh <= a->y + a->h;
}

/* The whole frame, title bar and the four borders, inside the area. */
static bool frame_inside(const Geom *g, const Rect *a)
{
    return g->ft > 0 && frame_within(g, a);
}

/*
 * A frame that fits the area and is never bigger than the request (a client
 * size) asked for, in an area where the request would have fitted.
 */
static bool frame_fits_area(const Geom *g, const Rect *wa, int req_w, int req_h)
{
    int want_w = req_w + g->fl + g->fr;
    int want_h = req_h + g->ft + g->fb;

    return frame_inside(g, wa) &&
           g->fw == (want_w < wa->w ? want_w : wa->w) &&
           g->fh == (want_h < wa->h ? want_h : wa->h);
}

/*
 * Inside the workarea of one monitor, not across two, never bigger than
 * asked, and not smaller than the smallest workarea allows: a window that
 * ignored the request does not pass. A frame shrunk for a small monitor can
 * end up on a bigger one, so it need not be as big as that one allows.
 */
static bool frame_fits(const Test *t, const Geom *g, int req_w, int req_h)
{
    int want_w = req_w + g->fl + g->fr;
    int want_h = req_h + g->ft + g->fb;
    int min_w = want_w, min_h = want_h;
    bool inside = false;

    for (int i = 0; i < t->layout->n_monitors; i++) {
        const Rect *wa = &t->workarea[i];

        min_w = wa->w < min_w ? wa->w : min_w;
        min_h = wa->h < min_h ? wa->h : min_h;
        inside = inside || frame_inside(g, wa);
    }
    return inside && g->fw <= want_w && g->fh <= want_h && g->fw >= min_w && g->fh >= min_h;
}

static void create_panel(Test *t)
{
    int width = t->layout->monitors[0].w;
    unsigned long strut[4] = { 0, 0, TOP_STRUT, 0 };
    unsigned long partial[12] = {
        0, 0, TOP_STRUT, 0,
        0, 0, 0, 0,
        0, (unsigned long) width - 1, 0, 0
    };

    t->panel = XCreateSimpleWindow(t->dpy, t->root, 0, 0, width, TOP_STRUT,
                                   0, 0, 0);
    XStoreName(t->dpy, t->panel, "test-panel");
    XChangeProperty(t->dpy, t->panel, t->a_net_wm_window_type, XA_ATOM, 32,
                    PropModeReplace,
                    (unsigned char *) &t->a_net_wm_window_type_dock, 1);
    XChangeProperty(t->dpy, t->panel, t->a_net_wm_strut, XA_CARDINAL, 32,
                    PropModeReplace, (unsigned char *) strut, 4);
    XChangeProperty(t->dpy, t->panel, t->a_net_wm_strut_partial, XA_CARDINAL,
                    32, PropModeReplace, (unsigned char *) partial, 12);
    XSelectInput(t->dpy, t->root, PropertyChangeMask);
    XMapWindow(t->dpy, t->panel);
    XSync(t->dpy, False);
}

static void set_size_hints(Test *t, Window win, int w, int h, const Hints *extra)
{
    XSizeHints hints;

    memset(&hints, 0, sizeof(hints));
    hints.flags = PSize;
    hints.width = w;
    hints.height = h;
    if (extra) {
        hints.flags |= extra->flags;
        hints.min_width = extra->min_w;
        hints.min_height = extra->min_h;
        hints.base_width = extra->base_w;
        hints.base_height = extra->base_h;
        hints.max_width = extra->max_w;
        hints.max_height = extra->max_h;
    }
    XSetWMNormalHints(t->dpy, win, &hints);
}

/*
 * A window with the properties qubes-gui-daemon sets in mkwindow(), not
 * mapped yet.
 */
static Window new_window(Test *t, Label label, int x, int y, int w, int h)
{
    Window win = XCreateSimpleWindow(t->dpy, t->root, x, y, w, h, 0, 0, 0);

    set_size_hints(t, win, w, h, NULL);
    XStoreName(t->dpy, win, label != LABEL_DOM0 ? "[vault] test" : "dom0-test");

    if (label != LABEL_DOM0) {
        const char *vmname = "[vault] ";

        XChangeProperty(t->dpy, win, atom(t->dpy, "_QUBES_VMNAME"),
                        atom(t->dpy, "UTF8_STRING"), 8, PropModeReplace,
                        (const unsigned char *) vmname, (int) strlen(vmname));
    }
    if (label == LABEL_RED || label == LABEL_BLACK_RGB) {
        unsigned long color = label == LABEL_RED ? 0xffcc0000 : 0x000000;

        XChangeProperty(t->dpy, win, atom(t->dpy, "_QUBES_LABEL_COLOR"),
                        XA_CARDINAL, 32, PropModeReplace,
                        (unsigned char *) &color, 1);
    }
    if (label != LABEL_DOM0) {
        unsigned char index = label == LABEL_RED ? 1 : 8;

        XChangeProperty(t->dpy, win, atom(t->dpy, "_QUBES_LABEL"),
                        XA_CARDINAL, 8, PropModeReplace, &index, 1);
    }
    XSelectInput(t->dpy, win, StructureNotifyMask | PropertyChangeMask);
    t->win = win;
    return win;
}

static void map_window(Test *t)
{
    XMapRaised(t->dpy, t->win);
    XSync(t->dpy, False);
}

static void destroy_window(Test *t, Window win)
{
    XDestroyWindow(t->dpy, win);
    t->win = 0;
    XSync(t->dpy, False);
    drain_events(t);
}

/* Map a window and wait for xfwm4 to frame it; reports a failed check if it doesn't. */
static bool open_window(Test *t, Label label, int w, int h, const char *name)
{
    new_window(t, label, 100, 100, w, h);
    map_window(t);
    if (wait_until(t, framed_pred, WAIT_MS))
        return true;
    check(t, false, name, "window not framed");
    destroy_window(t, t->win);
    return false;
}

static bool open_vm_window(Test *t, const char *name)
{
    return open_window(t, LABEL_RED, 400, 300, name);
}

static void wait_for_configure(Test *t, const char *what)
{
    if (!wait_until(t, configure_seen, WAIT_MS))
        check(t, false, "the window manager answers a request", "no ConfigureNotify after %s", what);
}

/*
 * What qubes-gui-daemon's moveresize_vm_window() does: x,y are the wanted
 * client-area coordinates, XMoveResizeWindow() takes the frame corner, so the
 * frame extents are subtracted first. The RAW kinds send x,y as they are.
 */
static void request(Test *t, Window win, ReqKind kind, int x, int y, int w, int h)
{
    Geom g;

    if (get_geom(t, win, &g) != 1) {
        fprintf(stderr, "cannot read geometry before the request\n");
        exit(2);
    }
    drain_events(t);
    t->configures_before = t->configures;
    switch (kind) {
    case REQ_MOVE_RESIZE:
        XMoveResizeWindow(t->dpy, win, x - g.fl, y - g.ft, w, h);
        break;
    case REQ_MOVE:
        XMoveWindow(t->dpy, win, x - g.fl, y - g.ft);
        break;
    case REQ_RESIZE:
        XResizeWindow(t->dpy, win, w, h);
        break;
    case REQ_RAW_MOVE_RESIZE:
        XMoveResizeWindow(t->dpy, win, x, y, w, h);
        break;
    case REQ_RAW_MOVE:
        XMoveWindow(t->dpy, win, x, y);
        break;
    }
    wait_for_configure(t, "a geometry request");
}

static void update_hints(Test *t, Window win, const Hints *hints)
{
    drain_events(t);
    t->configures_before = t->configures;
    set_size_hints(t, win, 400, 300, hints);
    wait_for_configure(t, "a size hints update");
}

static void send_net_wm_state(Test *t, Window win, Atom first, Atom second)
{
    XEvent ev;

    memset(&ev, 0, sizeof(ev));
    ev.type = ClientMessage;
    ev.xclient.window = win;
    ev.xclient.message_type = t->a_net_wm_state;
    ev.xclient.format = 32;
    ev.xclient.data.l[0] = NET_WM_STATE_ADD;
    ev.xclient.data.l[1] = (long) first;
    ev.xclient.data.l[2] = (long) second;
    ev.xclient.data.l[3] = SOURCE_APPLICATION;
    XSendEvent(t->dpy, t->root, False,
               SubstructureRedirectMask | SubstructureNotifyMask, &ev);
    XSync(t->dpy, False);
}

static void set_fullscreen(Test *t, Window win)
{
    send_net_wm_state(t, win, t->a_net_wm_state_fullscreen, None);
    wait_until(t, fullscreen_pred, WAIT_MS);
}

static bool maximized_pred(Test *t)
{
    Geom g;

    return get_geom(t, t->win, &g) == 1 && g.fl == 0 &&
           g.fw == t->workarea[0].w && g.fh == t->workarea[0].h;
}

static void set_maximized(Test *t, Window win)
{
    send_net_wm_state(t, win, t->a_net_wm_state_max_horz, t->a_net_wm_state_max_vert);
    wait_until(t, maximized_pred, WAIT_MS);
}

static void check_frame_fits(Test *t, const char *tag, const char *label, int req_w, int req_h)
{
    Geom g;

    if (get_geom(t, t->win, &g) == 1) {
        print_geom(tag, &g);
        check(t, frame_fits(t, &g, req_w, req_h), label,
              "frame=(%d,%d) %dx%d for a request of %dx%d", g.fx, g.fy, g.fw, g.fh, req_w, req_h);
    } else {
        check(t, false, label, "no geometry");
    }
}

static void scenario_request(Test *t, Label label, ReqKind kind, int x, int y,
                             int w, int h, const char *tag, const char *name)
{
    if (!open_window(t, label, 400, 300, name))
        return;
    request(t, t->win, kind, x, y, w, h);
    check_frame_fits(t, tag, name, w, h);
    destroy_window(t, t->win);
}

static void scenario_vm_y_jump(Test *t)
{
    scenario_request(t, LABEL_RED, REQ_MOVE_RESIZE, 100, -100, 400, 300,
                     "vm 100,-100 400x300",
                     "vm y=-100 jump stays below the top panel");
}

static void scenario_vm_oversized(Test *t)
{
    scenario_request(t, LABEL_RED, REQ_MOVE_RESIZE, -10, -1, 3000, 2000,
                     "vm -10,-1 3000x2000",
                     "vm oversized 3000x2000 keeps all four borders on the workarea");
}

static void scenario_vm_resize_only(Test *t)
{
    scenario_request(t, LABEL_RED, REQ_RESIZE, 0, 0, 3000, 2000,
                     "vm resize only 3000x2000",
                     "vm XResizeWindow(3000x2000) without a position keeps all four borders on the workarea");
}

static void scenario_vm_move_resize(Test *t)
{
    scenario_request(t, LABEL_RED, REQ_MOVE_RESIZE, -10, -1, 1300, 820,
                     "vm -10,-1 1300x820",
                     "vm XMoveResizeWindow(-10,-1,1300x820) on 1280x800 keeps frame and title bar on the workarea");
}

static void scenario_vm_black_label(Test *t, Label label, const char *tag, const char *name)
{
    scenario_request(t, label, REQ_MOVE_RESIZE, -10, -1, 1300, 820, tag, name);
}

static void scenario_vm_move_partly_offscreen(Test *t)
{
    const char *label = "vm XMoveWindow(-50,100) is pulled fully onto the workarea";
    Geom g;

    if (!open_vm_window(t, label))
        return;
    request(t, t->win, REQ_MOVE, -50, 100, 0, 0);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm move to -50,100", &g);
        check(t, frame_inside(&g, &t->workarea[0]) && g.cw == 400 && g.ch == 300, label,
              "frame=(%d,%d) %dx%d client %dx%d", g.fx, g.fy, g.fw, g.fh, g.cw, g.ch);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void scenario_vm_normal(Test *t)
{
    const char *label = "vm move and resize inside the workarea is applied unchanged";
    Geom g;

    if (!open_vm_window(t, label))
        return;
    request(t, t->win, REQ_MOVE_RESIZE, 200, 150, 500, 350);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm 200,150 500x350", &g);
        check(t, g.cx == 200 && g.cy == 150 && g.cw == 500 && g.ch == 350 &&
              g.fx == 200 - g.fl && g.fy == 150 - g.ft &&
              g.fw == 500 + g.fl + g.fr && g.fh == 350 + g.ft + g.fb, label,
              "client=(%d,%d) %dx%d frame=(%d,%d) %dx%d",
              g.cx, g.cy, g.cw, g.ch, g.fx, g.fy, g.fw, g.fh);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void scenario_dom0_untouched(Test *t)
{
    const char *label = "dom0 window keeps the geometry it asks for";
    Geom g;

    if (!open_window(t, LABEL_DOM0, 400, 300, label))
        return;
    request(t, t->win, REQ_MOVE_RESIZE, -10, -1, 1300, 820);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("dom0 -10,-1 1300x820", &g);
        check(t, g.cx == -10 && g.cy == -1 && g.cw == 1300 && g.ch == 820 &&
              g.fx == -10 - g.fl && g.fy == -1 - g.ft &&
              g.fw == 1300 + g.fl + g.fr && g.fh == 820 + g.ft + g.fb, label,
              "client=(%d,%d) %dx%d frame=(%d,%d) %dx%d",
              g.cx, g.cy, g.cw, g.ch, g.fx, g.fy, g.fw, g.fh);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void scenario_fullscreen_untouched(Test *t)
{
    const char *label = "fullscreen VM window ignores geometry requests as before";
    const Rect *m = &t->layout->monitors[0];
    Geom g;

    if (!open_vm_window(t, label))
        return;
    set_fullscreen(t, t->win);
    if (!check(t, fullscreen_pred(t), "vm window reaches fullscreen on 1280x800", "no fullscreen")) {
        destroy_window(t, t->win);
        return;
    }
    request(t, t->win, REQ_MOVE_RESIZE, -10, -1, 3000, 2000);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm fullscreen after request", &g);
        check(t, g.cx == m->x && g.cy == m->y && g.cw == m->w && g.ch == m->h, label,
              "client=(%d,%d) %dx%d", g.cx, g.cy, g.cw, g.ch);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

/*
 * A window mapped bigger than the workarea in one direction only is not
 * maximized, so a later request that keeps its size must still fit it.
 */
static void scenario_vm_oversized_map_then_same_size_move(Test *t)
{
    const char *label = "vm mapped 1300x500, then moved with the same size, keeps the frame on the workarea";
    Geom g;

    if (!open_window(t, LABEL_RED, 1300, 500, label))
        return;
    if (get_geom(t, t->win, &g) == 1)
        print_geom("vm mapped 1300x500", &g);
    if (!check(t, g.cw == 1300 && g.ch == 500, "vm mapped 1300x500 keeps that size, so the move below keeps it too",
               "client %dx%d", g.cw, g.ch)) {
        destroy_window(t, t->win);
        return;
    }
    request(t, t->win, REQ_RAW_MOVE_RESIZE, -10, 60, 1300, 500);
    check_frame_fits(t, "vm same-size move to -10,60", label, 1300, 500);
    destroy_window(t, t->win);
}

/* A minimum or base size is applied after the request; it must not undo the fit. */
static void scenario_vm_size_hint_before_map(Test *t, long flag, const char *what)
{
    const Rect *wa = &t->workarea[0];
    const Hints hints = { flag, 3000, 2000, 3000, 2000, 0, 0 };
    char tag[96], title[160], fit[160];
    Geom g;

    snprintf(tag, sizeof(tag), "vm %s before mapping", what);
    snprintf(title, sizeof(title), "vm %s set before mapping still shows its title bar on the workarea", what);
    snprintf(fit, sizeof(fit), "vm %s set before mapping does not undo the fit of a request", what);
    new_window(t, LABEL_RED, 100, 100, 400, 300);
    set_size_hints(t, t->win, 400, 300, &hints);
    map_window(t);
    if (!wait_until(t, framed_pred, WAIT_MS)) {
        check(t, false, fit, "window not framed");
        destroy_window(t, t->win);
        return;
    }
    if (get_geom(t, t->win, &g) == 1) {
        print_geom(tag, &g);
        check(t, g.ft > 0 && g.fx >= wa->x && g.fy >= wa->y && g.fx < wa->x + wa->w &&
              g.fy + g.ft <= wa->y + wa->h, title, "frame=(%d,%d) %dx%d", g.fx, g.fy, g.fw, g.fh);
    } else {
        check(t, false, title, "no geometry");
    }
    request(t, t->win, REQ_RAW_MOVE_RESIZE, -10, -1, 1300, 820);
    check_frame_fits(t, "then -10,-1 1300x820", fit, 1300, 820);
    destroy_window(t, t->win);
}

/*
 * A VM can change WM_NORMAL_HINTS of a window that is already mapped
 * (qubes-gui-daemon accepts sizes up to 16384x6144); xfwm4 then resizes the
 * window without any ConfigureRequest.
 */
static void scenario_vm_size_hint_after_map(Test *t, const Hints *hints, const char *what)
{
    char tag[96], fit[160], request_fit[160];

    snprintf(tag, sizeof(tag), "vm %s after mapping", what);
    snprintf(fit, sizeof(fit), "vm %s set on a mapped window keeps the frame on the workarea", what);
    snprintf(request_fit, sizeof(request_fit),
             "vm request after %s set on a mapped window keeps the frame on the workarea", what);
    if (!open_vm_window(t, fit))
        return;
    update_hints(t, t->win, hints);
    check_frame_fits(t, tag, fit, 3000, 2000);
    request(t, t->win, REQ_RAW_MOVE_RESIZE, -10, -1, 1300, 820);
    check_frame_fits(t, "then -10,-1 1300x820", request_fit, 1300, 820);
    destroy_window(t, t->win);
}

/* A minimum size that fits the workarea is still honored. */
static void scenario_vm_small_min_size_after_map(Test *t)
{
    const char *label = "vm minimum size 800x600 set on a mapped window is honored and the frame stays on the workarea";
    const Hints hints = { PMinSize, 800, 600, 0, 0, 0, 0 };
    Geom g;

    if (!open_vm_window(t, label))
        return;
    update_hints(t, t->win, &hints);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm PMinSize 800x600 after mapping", &g);
        check(t, g.cw >= 800 && g.ch >= 600 && frame_inside(&g, &t->workarea[0]), label,
              "client=(%d,%d) %dx%d frame=(%d,%d) %dx%d",
              g.cx, g.cy, g.cw, g.ch, g.fx, g.fy, g.fw, g.fh);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

/*
 * A maximized window has no side borders: when its size hints un-maximize it
 * the frame comes back, and the frame window must follow the new geometry.
 * The borders are read from the windows: _NET_FRAME_EXTENTS is not updated
 * on that path, with or without the fit.
 */
static void scenario_vm_hint_after_maximize(Test *t)
{
    const char *label = "vm maximized, then limited to 600x400 by its size hints, gets its whole frame back on the workarea";
    const Hints hints = { PMaxSize, 0, 0, 0, 0, 600, 400 };
    Geom g, plain;

    if (!open_vm_window(t, label))
        return;
    if (get_geom(t, t->win, &plain) != 1) {
        check(t, false, label, "no geometry");
        destroy_window(t, t->win);
        return;
    }
    set_maximized(t, t->win);
    if (!check(t, maximized_pred(t), "vm window reaches the maximized state", "not maximized")) {
        destroy_window(t, t->win);
        return;
    }
    update_hints(t, t->win, &hints);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm maximized, then PMaxSize 600x400", &g);
        check(t, g.cw == 600 && g.ch == 400 &&
              g.cx - g.fx == plain.fl && g.cy - g.fy == plain.ft &&
              g.fw == g.cw + plain.fl + plain.fr && g.fh == g.ch + plain.ft + plain.fb &&
              frame_within(&g, &t->workarea[0]), label,
              "client=(%d,%d) %dx%d frame=(%d,%d) %dx%d, an ordinary frame adds [%d,%d,%d,%d]",
              g.cx, g.cy, g.cw, g.ch, g.fx, g.fy, g.fw, g.fh, plain.fl, plain.fr, plain.ft, plain.fb);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void scenario_dom0_min_size_untouched(Test *t)
{
    const char *label = "dom0 window still grows to the minimum size it sets";
    const Hints hints = { PMinSize, 3000, 2000, 0, 0, 0, 0 };
    Geom g;

    if (!open_window(t, LABEL_DOM0, 400, 300, label))
        return;
    update_hints(t, t->win, &hints);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("dom0 PMinSize 3000x2000 after mapping", &g);
        check(t, g.cw == 3000 && g.ch == 2000, label, "client=(%d,%d) %dx%d", g.cx, g.cy, g.cw, g.ch);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void rect_from_xinerama(Rect *r, const XineramaScreenInfo *s)
{
    r->x = s->x_org;
    r->y = s->y_org;
    r->w = s->width;
    r->h = s->height;
}

static bool same_rect(const Rect *a, const Rect *b)
{
    return a->x == b->x && a->y == b->y && a->w == b->w && a->h == b->h;
}

static bool check_monitors(Test *t)
{
    int n = 0;
    XineramaScreenInfo *screens = XineramaQueryScreens(t->dpy, &n);
    bool used[2] = { false, false };
    int found = 0;

    for (int i = 0; i < n; i++) {
        Rect r;

        rect_from_xinerama(&r, &screens[i]);
        printf("  monitor %d: %dx%d+%d+%d\n", i, r.w, r.h, r.x, r.y);
        for (int j = 0; j < t->layout->n_monitors; j++) {
            if (!used[j] && same_rect(&r, &t->layout->monitors[j])) {
                used[j] = true;
                found++;
                break;
            }
        }
    }
    if (screens)
        XFree(screens);
    return check(t, n == t->layout->n_monitors && found == n,
                 "the monitors are the ones of the layout",
                 "%d monitors seen, %d of the layout found", n, found);
}

static void scenario_resize_then_move(Test *t, bool move_only)
{
    const char *label = move_only
        ? "vm filling the left monitor, then moved to the right monitor, is fitted to the right monitor"
        : "vm filling the left monitor, then moved there with the same size, is fitted to the right monitor";
    const Rect *left = &t->layout->monitors[0];
    const Rect *right = &t->layout->monitors[1];
    Geom g;
    int w, h;

    if (!open_vm_window(t, label))
        return;
    if (get_geom(t, t->win, &g) != 1) {
        check(t, false, label, "no geometry");
        destroy_window(t, t->win);
        return;
    }
    w = left->w - g.fl - g.fr;
    h = left->h - g.ft - g.fb;
    request(t, t->win, REQ_RAW_MOVE_RESIZE, left->x + g.fl, left->y + g.ft, w, h);
    if (get_geom(t, t->win, &g) == 1)
        print_geom("vm fills the left monitor", &g);
    if (!check(t, get_geom(t, t->win, &g) == 1 && g.fx == left->x && g.fy == left->y &&
               g.fw == left->w && g.fh == left->h, "vm request fills the left monitor",
               "frame=(%d,%d) %dx%d", g.fx, g.fy, g.fw, g.fh)) {
        destroy_window(t, t->win);
        return;
    }
    if (move_only)
        request(t, t->win, REQ_RAW_MOVE, right->x + g.fl, right->y + g.ft, 0, 0);
    else
        request(t, t->win, REQ_RAW_MOVE_RESIZE, right->x + g.fl, right->y + g.ft, w, h);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom(move_only ? "vm move only to the right monitor"
                             : "vm same size to the right monitor", &g);
        check(t, frame_fits_area(&g, &t->workarea[1], w, h), label,
              "frame=(%d,%d) %dx%d, right workarea is %dx%d+%d+%d", g.fx, g.fy, g.fw, g.fh,
              t->workarea[1].w, t->workarea[1].h, t->workarea[1].x, t->workarea[1].y);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void scenario_right_monitor_normal(Test *t)
{
    const char *label = "vm request on the right monitor is applied unchanged";
    const Rect *right = &t->layout->monitors[1];
    Geom g;

    if (!open_vm_window(t, label))
        return;
    request(t, t->win, REQ_MOVE_RESIZE, right->x + 100, right->y + 100, 400, 300);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm right monitor normal", &g);
        check(t, g.cx == right->x + 100 && g.cy == right->y + 100 &&
              g.cw == 400 && g.ch == 300 && frame_inside(&g, right), label,
              "client=(%d,%d) %dx%d frame=(%d,%d) %dx%d",
              g.cx, g.cy, g.cw, g.ch, g.fx, g.fy, g.fw, g.fh);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

static void scenario_right_monitor_oversized(Test *t)
{
    const char *label = "vm oversized request on the right monitor is fitted to the right monitor";
    const Rect *right = &t->layout->monitors[1];
    Geom g;

    if (!open_vm_window(t, label))
        return;
    request(t, t->win, REQ_MOVE_RESIZE, right->x - 10, right->y - 1, 3000, 2000);
    if (get_geom(t, t->win, &g) == 1) {
        print_geom("vm right monitor -10,-1 3000x2000", &g);
        check(t, frame_fits_area(&g, right, 3000, 2000), label,
              "frame=(%d,%d) %dx%d, right monitor is %dx%d+%d+%d",
              g.fx, g.fy, g.fw, g.fh, right->w, right->h, right->x, right->y);
    } else {
        check(t, false, label, "no geometry");
    }
    destroy_window(t, t->win);
}

/*
 * One request that starts on one monitor and, once the window is shrunk to
 * fit, ends up centered on another: the monitor the size was fitted to must
 * be the one the window is kept on.
 */
static void scenario_boundary_straddle(Test *t, int x, int y, int w, int h, const char *name)
{
    char tag[64];

    snprintf(tag, sizeof(tag), "vm raw %d,%d %dx%d", x, y, w, h);
    scenario_request(t, LABEL_RED, REQ_RAW_MOVE_RESIZE, x, y, w, h, tag, name);
}

static void scenario_sweep(Test *t)
{
    static const int xs[] = { -300, 0, 700, 1500, 2100 };
    static const int ys[] = { -60, 0, 45 };
    static const int ws[] = { 600, 1900, 2600, 3600 };
    static const int hs[] = { 500, 1040, 1500 };
    int total = 0, bad = 0;

    for (size_t ix = 0; ix < sizeof(xs) / sizeof(xs[0]); ix++) {
        for (size_t iy = 0; iy < sizeof(ys) / sizeof(ys[0]); iy++) {
            for (size_t iw = 0; iw < sizeof(ws) / sizeof(ws[0]); iw++) {
                for (size_t ih = 0; ih < sizeof(hs) / sizeof(hs[0]); ih++) {
                    Geom g;

                    total++;
                    new_window(t, LABEL_RED, 100, 100, 400, 300);
                    map_window(t);
                    if (!wait_until(t, framed_pred, WAIT_MS)) {
                        bad++;
                        printf("  sweep: window not framed\n");
                        destroy_window(t, t->win);
                        continue;
                    }
                    request(t, t->win, REQ_RAW_MOVE_RESIZE, xs[ix], ys[iy], ws[iw], hs[ih]);
                    if (get_geom(t, t->win, &g) != 1 || !frame_fits(t, &g, ws[iw], hs[ih])) {
                        bad++;
                        if (bad <= 8)
                            printf("  sweep: raw %d,%d %dx%d ended at frame=(%d,%d) %dx%d\n",
                                   xs[ix], ys[iy], ws[iw], hs[ih], g.fx, g.fy, g.fw, g.fh);
                    }
                    destroy_window(t, t->win);
                }
            }
        }
    }
    check(t, bad == 0, "every request of the sweep leaves the frame inside the workarea of one monitor, as big as asked",
          "%d of %d requests did not", bad, total);
}

static void run_single_monitor_scenarios(Test *t)
{
    scenario_vm_move_resize(t);
    scenario_vm_y_jump(t);
    scenario_vm_oversized(t);
    scenario_vm_resize_only(t);
    scenario_vm_move_partly_offscreen(t);
    scenario_vm_normal(t);
    scenario_dom0_untouched(t);
    scenario_fullscreen_untouched(t);

    scenario_vm_black_label(t, LABEL_BLACK_RGB, "vm black _QUBES_LABEL_COLOR 0x000000",
                            "vm with _QUBES_LABEL_COLOR 0x000000 (black vault) is fitted like any other VM");
    scenario_vm_black_label(t, LABEL_BLACK_INDEX, "vm black _QUBES_LABEL 8 alone",
                            "vm with _QUBES_LABEL 8 alone (black vault) is fitted like any other VM");

    scenario_vm_oversized_map_then_same_size_move(t);

    scenario_vm_size_hint_before_map(t, PMinSize, "PMinSize 3000x2000");
    scenario_vm_size_hint_before_map(t, PBaseSize, "PBaseSize 3000x2000");
    scenario_vm_size_hint_after_map(t, &(Hints) { PMinSize, 3000, 2000, 0, 0, 0, 0 }, "PMinSize 3000x2000");
    scenario_vm_size_hint_after_map(t, &(Hints) { PBaseSize, 0, 0, 3000, 2000, 0, 0 }, "PBaseSize 3000x2000");
    scenario_vm_small_min_size_after_map(t);
    scenario_vm_hint_after_maximize(t);
    scenario_dom0_min_size_untouched(t);
}

static void run_multi_monitor_scenarios(Test *t)
{
    scenario_right_monitor_normal(t);
    scenario_right_monitor_oversized(t);
}

static bool init_test(Test *t, const char *layout_name)
{
    int screen_w = 0, screen_h = 0;

    memset(t, 0, sizeof(*t));
    for (size_t i = 0; i < sizeof(layouts) / sizeof(layouts[0]); i++) {
        if (strcmp(layout_name, layouts[i].name) == 0)
            t->layout = &layouts[i];
    }
    if (!t->layout) {
        fprintf(stderr, "unknown layout %s\n", layout_name);
        return false;
    }
    t->dpy = XOpenDisplay(NULL);
    if (!t->dpy) {
        fprintf(stderr, "cannot open display\n");
        return false;
    }
    t->root = DefaultRootWindow(t->dpy);
    t->a_frame_extents = atom(t->dpy, "_NET_FRAME_EXTENTS");
    t->a_workarea = atom(t->dpy, "_NET_WORKAREA");
    t->a_net_wm_state = atom(t->dpy, "_NET_WM_STATE");
    t->a_net_wm_state_fullscreen = atom(t->dpy, "_NET_WM_STATE_FULLSCREEN");
    t->a_net_wm_state_max_horz = atom(t->dpy, "_NET_WM_STATE_MAXIMIZED_HORZ");
    t->a_net_wm_state_max_vert = atom(t->dpy, "_NET_WM_STATE_MAXIMIZED_VERT");
    t->a_net_wm_window_type = atom(t->dpy, "_NET_WM_WINDOW_TYPE");
    t->a_net_wm_window_type_dock = atom(t->dpy, "_NET_WM_WINDOW_TYPE_DOCK");
    t->a_net_wm_strut = atom(t->dpy, "_NET_WM_STRUT");
    t->a_net_wm_strut_partial = atom(t->dpy, "_NET_WM_STRUT_PARTIAL");

    for (int i = 0; i < t->layout->n_monitors; i++) {
        const Rect *m = &t->layout->monitors[i];

        t->workarea[i] = *m;
        screen_w = m->x + m->w > screen_w ? m->x + m->w : screen_w;
        screen_h = m->y + m->h > screen_h ? m->y + m->h : screen_h;
    }
    t->screen_workarea = (Rect) { 0, 0, screen_w, screen_h };
    if (t->layout->panel) {
        t->workarea[0].y += TOP_STRUT;
        t->workarea[0].h -= TOP_STRUT;
        t->screen_workarea.y = TOP_STRUT;
        t->screen_workarea.h -= TOP_STRUT;
    }
    return true;
}

int main(int argc, char **argv)
{
    Test t;

    if (!init_test(&t, argc > 1 ? argv[1] : "single"))
        return 2;

    printf("layout %s\n", t.layout->name);
    if (check_monitors(&t)) {
        if (t.layout->panel) {
            create_panel(&t);
            if (!wait_until(&t, workarea_pred, WAIT_MS)) {
                printf("FAIL: the top panel strut did not reach _NET_WORKAREA\n");
                t.failures++;
            } else {
                printf("setup: top panel strut %d active\n", TOP_STRUT);
            }
        }
        if (t.layout->n_monitors == 1) {
            run_single_monitor_scenarios(&t);
        } else if (strcmp(t.layout->name, "multi-panel") == 0) {
            scenario_boundary_straddle(&t, 950, 0, 2000, 1046,
                                       "one request across two equal monitors, a panel on the left one only, stays inside one workarea");
        } else if (strcmp(t.layout->name, "mixed-rev") == 0) {
            scenario_boundary_straddle(&t, 200, 50, 2400, 1040,
                                       "one request across a small left and a big right monitor stays inside one workarea");
        } else {
            run_multi_monitor_scenarios(&t);
        }
        if (strcmp(t.layout->name, "mixed") == 0) {
            scenario_resize_then_move(&t, false);
            scenario_resize_then_move(&t, true);
        }
        scenario_sweep(&t);
    }

    printf("RESULT: %d checks, %d failures\n", t.checks, t.failures);
    XCloseDisplay(t.dpy);
    return t.failures ? 1 : 0;
}
