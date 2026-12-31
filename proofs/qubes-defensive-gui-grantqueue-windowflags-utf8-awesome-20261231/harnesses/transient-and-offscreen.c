/* Builds the real check_window_references() and force_on_screen() of
 * qubes-guid.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include "xside.h"
#include "list.h"
#include "harness.h"

#define XDeleteProperty mock_XDeleteProperty

static Ghandles g;
static Window deleted_from;
static Atom deleted_prop;
static int delete_calls;

static int mock_XDeleteProperty(Display *d, Window w, Atom prop)
{
    (void) d;
    deleted_from = w;
    deleted_prop = prop;
    delete_calls++;
    return 0;
}

#include "check_window_references.inc"
#include "force_on_screen.inc"

static void case_transient_for_cleared_on_child(void)
{
    struct windowdata parent, child;

    memset(&g, 0, sizeof(g));
    memset(&parent, 0, sizeof(parent));
    memset(&child, 0, sizeof(child));
    parent.local_winid = 0x100;
    child.local_winid = 0x200;
    child.transient_for = &parent;
    g.wid2windowdata = list_new();
    list_insert(g.wid2windowdata, 1, &parent);
    list_insert(g.wid2windowdata, 2, &child);

    check_window_references(&g, &parent);
    CHECK(delete_calls == 1, "%d XDeleteProperty calls, expected 1", delete_calls);
    CHECK(deleted_from == 0x200,
          "WM_TRANSIENT_FOR deleted from window 0x%lx, expected the child 0x200",
          deleted_from);
    CHECK(deleted_prop == XA_WM_TRANSIENT_FOR, "wrong property deleted");
    CHECK(child.transient_for == NULL, "child still points at the parent");
}

/* returns what force_on_screen() returned, the geometry is updated in place */
static int place(int x, int y, unsigned w, unsigned h, struct windowdata *win)
{
    memset(&g, 0, sizeof(g));
    memset(win, 0, sizeof(*win));
    g.root_width = 1920;
    g.root_height = 1080;
    g.work_x = 0;
    g.work_y = 0;
    g.work_width = 1920;
    g.work_height = 1080;
    win->x = x;
    win->y = y;
    win->width = w;
    win->height = h;
    return force_on_screen(&g, win, 0, "harness");
}

static void case_window_above_screen_is_left_alone(void)
{
    struct windowdata win;
    int moved = place(100, -200, 300, 100, &win);

    CHECK(moved == 0, "window above the screen was moved (returned %d)", moved);
    CHECK(win.y == -200, "window y changed to %d", win.y);
}

static void case_window_left_of_screen_is_left_alone(void)
{
    struct windowdata win;
    int moved = place(-400, 100, 300, 100, &win);

    CHECK(moved == 0, "window left of the screen was moved (returned %d)", moved);
    CHECK(win.x == -400, "window x changed to %d", win.x);
}

static void case_window_partly_above_screen_is_moved(void)
{
    struct windowdata win;
    int moved = place(100, -50, 300, 100, &win);

    CHECK(moved == 1, "window partly above the screen was not moved");
    CHECK(win.y == 0, "window y is %d, expected 0", win.y);
}

static void case_window_on_screen_is_left_alone(void)
{
    struct windowdata win;
    int moved = place(100, 100, 300, 100, &win);

    CHECK(moved == 0, "window on the screen was moved");
    CHECK(win.x == 100 && win.y == 100, "window geometry changed");
}

int main(void)
{
    int failed = 0;

    failed |= run_case("WM_TRANSIENT_FOR is deleted from the child window",
            case_transient_for_cleared_on_child);
    failed |= run_case("window entirely above the screen is not moved",
            case_window_above_screen_is_left_alone);
    failed |= run_case("window entirely left of the screen is not moved",
            case_window_left_of_screen_is_left_alone);
    failed |= run_case("window partly above the screen is moved in",
            case_window_partly_above_screen_is_moved);
    failed |= run_case("window on the screen is not moved",
            case_window_on_screen_is_left_alone);
    return failed;
}
