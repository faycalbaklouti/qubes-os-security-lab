#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <X11/Xlib.h>
#include <X11/Xatom.h>

#define MAX_WINDOW_WIDTH 16384
#define MAX_WINDOW_HEIGHT 6144
static const unsigned long desktop_coordinates_size = 4;
static const int override_redirect_padding = 0;

struct windowdata {
    unsigned width, height;
    int x, y;
    int is_mapped, is_docked;
    Window local_winid, local_frame_winid;
    unsigned long remote_winid;
    int override_redirect;
};

typedef struct {
    Display *display;
    Window root_win;
    int root_width, root_height;
    int work_x, work_y, work_width, work_height;
    Atom frame_extents;
} Ghandles;

/* Verbatim force_on_screen from gui-daemon/xside.c:2082-2176 */
static int force_on_screen(Ghandles *g, struct windowdata *vm_window, int border_width) {
    int do_move = 0;
    int x = vm_window->x, y = vm_window->y, w = (int)vm_window->width, h = (int)vm_window->height;
    if (x >= g->root_width || y >= g->root_height || (x < 0 && x + w <= 0) || (y < 0 && y + h <= 0))
        return 0;
    const int border_x = border_width + g->work_x, border_y = border_width + g->work_y,
              max_width = g->work_width - 2 * border_width, max_height = g->work_height - 2 * border_width;
    if (w > max_width) { vm_window->width = (unsigned)max_width; do_move = 1; }
    if (h > max_height) { vm_window->height = (unsigned)max_height; do_move = 1; }
    if (x < border_x) { vm_window->x = border_x; do_move = 1; }
    if (y < border_y) { vm_window->y = border_y; do_move = 1; }
    if (vm_window->x > border_x + (max_width - (int)vm_window->width)) {
        vm_window->x = border_x + (max_width - (int)vm_window->width);
        do_move = 1;
    }
    if (vm_window->y > border_y + (max_height - (int)vm_window->height)) {
        vm_window->y = border_y + (max_height - (int)vm_window->height);
        do_move = 1;
    }
    return do_move;
}

/* Verbatim moveresize_vm_window from gui-daemon/xside.c:2019-2077 (with fixed_mode toggle) */
static void moveresize_vm_window_impl(Ghandles *g, struct windowdata *vm_window,
                                      bool apply_override_redirect, bool fixed_mode) {
    int x = 0, y = 0;
    Atom act_type;
    long *frame_extents = NULL;
    unsigned long nitems = 0, bytesleft = 0;
    int ret, act_fmt = 0;
    XSetWindowAttributes attr;

    if (!vm_window->is_docked) {
        bool use_extents = !fixed_mode || (!vm_window->override_redirect && vm_window->local_frame_winid != 0);
        if (use_extents) {
            ret = XGetWindowProperty(g->display, vm_window->local_winid,
                    g->frame_extents, 0, desktop_coordinates_size,
                    False, XA_CARDINAL, &act_type, &act_fmt, &nitems, &bytesleft,
                    (unsigned char **)&frame_extents);
            if (ret == Success && nitems == desktop_coordinates_size) {
                x = vm_window->x - (int)frame_extents[0];
                y = vm_window->y - (int)frame_extents[2];
                XFree(frame_extents);
            } else {
                x = vm_window->x;
                y = vm_window->y;
            }
        } else {
            x = vm_window->x;
            y = vm_window->y;
        }
    }
    if (vm_window->is_mapped && apply_override_redirect)
        XUnmapWindow(g->display, vm_window->local_winid);
    XMoveResizeWindow(g->display, vm_window->local_winid, x, y, vm_window->width, vm_window->height);
    if (apply_override_redirect) {
        attr.override_redirect = vm_window->override_redirect;
        XChangeWindowAttributes(g->display, vm_window->local_winid, CWOverrideRedirect, &attr);
    }
    if (vm_window->is_mapped && apply_override_redirect)
        XMapWindow(g->display, vm_window->local_winid);
}

int main(void) {
    Display *dpy = XOpenDisplay(NULL);
    assert(dpy != NULL);
    Window root = DefaultRootWindow(dpy);
    Ghandles g = {
        .display = dpy, .root_win = root,
        .root_width = 1920, .root_height = 1080,
        .work_x = 0, .work_y = 28, .work_width = 1920, .work_height = 1052,
        .frame_extents = XInternAtom(dpy, "_NET_FRAME_EXTENTS", False),
    };

    for (int fixed = 0; fixed <= 1; fixed++) {
        XSetWindowAttributes attr = { .override_redirect = False };
        Window win = XCreateWindow(dpy, root, 100, 100, 400, 56, 0, CopyFromParent, InputOutput,
                                   CopyFromParent, CWOverrideRedirect, &attr);
        XSelectInput(dpy, win, StructureNotifyMask);

        /* Step 1: Window was previously framed by xfwm4 (_NET_FRAME_EXTENTS=[2,2,28,2]) then unmapped */
        long extents[4] = { 2, 2, 28, 2 };
        XChangeProperty(dpy, win, g.frame_extents, XA_CARDINAL, 32, PropModeReplace,
                        (unsigned char *)extents, 4);

        /* Step 2: Remap with override_redirect=1 at requested (0, 0) via handle_map */
        struct windowdata vm_win = {
            .width = 400, .height = 56, .x = 0, .y = 0,
            .is_mapped = 0, .is_docked = 0,
            .local_winid = win, .local_frame_winid = 0,
            .override_redirect = 1,
        };
        attr.override_redirect = 1;
        XChangeWindowAttributes(dpy, win, CWOverrideRedirect, &attr);
        if (force_on_screen(&g, &vm_win, override_redirect_padding))
            moveresize_vm_window_impl(&g, &vm_win, false, fixed);
        vm_win.is_mapped = 1;
        XMapWindow(dpy, win);
        XSync(dpy, False);

        /* Step 3: Process ConfigureNotify events exactly as process_xevent_configure does */
        XEvent ev;
        while (XPending(dpy)) {
            XNextEvent(dpy, &ev);
            if (ev.type == ConfigureNotify) {
                XConfigureEvent *cev = &ev.xconfigure;
                if ((int)vm_win.width != cev->width || (int)vm_win.height != cev->height ||
                    vm_win.x != cev->x || vm_win.y != cev->y) {
                    vm_win.width = (unsigned)cev->width;
                    vm_win.height = (unsigned)cev->height;
                    vm_win.x = cev->x;
                    vm_win.y = cev->y;
                    if (vm_win.override_redirect && force_on_screen(&g, &vm_win, override_redirect_padding)) {
                        moveresize_vm_window_impl(&g, &vm_win, false, fixed);
                        XSync(dpy, False);
                    }
                }
            }
        }

        Window root_ret;
        int actual_x = 0, actual_y = 0;
        unsigned actual_w = 0, actual_h = 0, bw_ret = 0, depth_ret = 0;
        XGetGeometry(dpy, win, &root_ret, &actual_x, &actual_y, &actual_w, &actual_h, &bw_ret, &depth_ret);
        printf("[%s] actual X11 position = (%d, %d) (workarea starts at (%d, %d))\n",
               fixed ? "POST-FIX" : "PRE-FIX ", actual_x, actual_y, g.work_x, g.work_y);
        if (!fixed)
            assert(actual_x == -2 && actual_y == 0 && "Expected pre-fix window at (-2, 0) covering panel");
        else
            assert(actual_x == 0 && actual_y == 28 && "Expected post-fix window inside workarea at (0, 28)");
        XDestroyWindow(dpy, win);
    }
    XCloseDisplay(dpy);
    return 0;
}
