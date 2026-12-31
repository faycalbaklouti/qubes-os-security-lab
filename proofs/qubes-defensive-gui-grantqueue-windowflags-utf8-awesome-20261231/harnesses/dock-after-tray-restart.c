/* Builds the real dock_all_windows() and process_xevent_xembed() of
 * qubes-guid. After the tray manager restarts, a docked window must be mapped
 * and positioned again when the new tray answers XEMBED_EMBEDDED_NOTIFY.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include <qubes-xorg-tray-defs.h>
#include "xside.h"
#include "list.h"
#include "harness.h"

#define XMapWindow mock_XMapWindow
#define XQueryKeymap mock_XQueryKeymap
#define write_message(vchan, hdr, data) \
    ((void) (vchan), (void) (hdr), (void) (data))
#define CHECK_NONMANAGED_WINDOW(g, id) \
    struct windowdata *vm_window; \
    do if (!(vm_window = check_nonmanaged_window((g), (id)))) return; while (0)

static Ghandles g;
static struct windowdata tray_icon, other_icon, plain_window;
static int dock_requests, map_calls, configure_calls;

static void dock_window(Ghandles *gh, struct windowdata *w, Window tray)
{
    (void) gh; (void) w; (void) tray;
    dock_requests++;
}

static struct windowdata *check_nonmanaged_window(Ghandles *gh, Window id)
{
    (void) gh;
    return id == tray_icon.local_winid ? &tray_icon : NULL;
}

static int mock_XMapWindow(Display *d, Window w)
{
    (void) d; (void) w;
    map_calls++;
    return 0;
}

static int mock_XQueryKeymap(Display *d, char keys[32])
{
    (void) d; (void) keys;
    return 0;
}

static int fix_docked_xy(Ghandles *gh, struct windowdata *w, const char *caller)
{
    (void) gh; (void) w; (void) caller;
    return 1;
}

static void send_configure(Ghandles *gh, struct windowdata *w, int x, int y,
        int width, int height)
{
    (void) gh; (void) w; (void) x; (void) y; (void) width; (void) height;
    configure_calls++;
}

#include "dock_all_windows.inc"
#include "process_xevent_xembed.inc"

static void reset(void)
{
    memset(&g, 0, sizeof(g));
    memset(&tray_icon, 0, sizeof(tray_icon));
    memset(&other_icon, 0, sizeof(other_icon));
    memset(&plain_window, 0, sizeof(plain_window));
    dock_requests = map_calls = configure_calls = 0;
    g.wid2windowdata = list_new();
    tray_icon.local_winid = 0x500001;
    other_icon.local_winid = 0x500002;
    plain_window.local_winid = 0x500003;
    list_insert(g.wid2windowdata, 1, &tray_icon);
    list_insert(g.wid2windowdata, 2, &other_icon);
    list_insert(g.wid2windowdata, 3, &plain_window);
}

static void embedded_notify(void)
{
    XClientMessageEvent ev;

    memset(&ev, 0, sizeof(ev));
    ev.window = tray_icon.local_winid;
    ev.data.l[1] = XEMBED_EMBEDDED_NOTIFY;
    process_xevent_xembed(&g, &ev);
}

static void case_redock_after_restart(void)
{
    reset();
    /* first dock: pending, then embedded by the first tray */
    tray_icon.is_docked = 1;
    other_icon.is_docked = 1;
    embedded_notify();
    CHECK(tray_icon.is_docked == 2, "icon is not embedded the first time");
    CHECK(map_calls == 1, "first embed mapped the icon %d times", map_calls);

    /* the panel restarts: the icon is unmapped and docked again */
    tray_icon.is_mapped = 0;
    map_calls = configure_calls = 0;
    dock_all_windows(&g, 0x700001);
    CHECK(dock_requests == 2, "%d dock requests, expected 2", dock_requests);
    CHECK(plain_window.is_docked == 0, "a window that was not docked changed");
    embedded_notify();
    CHECK(map_calls == 1, "icon mapped %d times after the restart, expected 1",
          map_calls);
    CHECK(configure_calls == 1,
          "icon position sent %d times after the restart, expected 1",
          configure_calls);
}

int main(void)
{
    int failed = 0;

    failed |= run_case("docked icon is mapped again after a tray restart",
            case_redock_after_restart);
    return failed;
}
