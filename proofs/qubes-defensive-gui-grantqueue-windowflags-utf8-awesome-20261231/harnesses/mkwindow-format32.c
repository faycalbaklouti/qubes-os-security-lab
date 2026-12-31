/* Builds the real mkwindow() of qubes-guid and records its XChangeProperty
 * calls. Xlib reads the data of a format 32 property as an array of long, so
 * a pointer to a 4-byte member must never be passed for one.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include "xside.h"
#include "harness.h"

#define XCreateWindow mock_XCreateWindow
#define XSetStandardProperties mock_XSetStandardProperties
#define XChangeProperty mock_XChangeProperty
#define XSelectInput mock_XSelectInput
#define XSetWMClientMachine mock_XSetWMClientMachine
#define XSetWMProtocols mock_XSetWMProtocols
#define XSetClassHint mock_XSetClassHint

static Ghandles g;
static struct windowdata vm_window;
static int format32_calls;

static Window mock_XCreateWindow(Display *d, Window parent, int x, int y,
        unsigned w, unsigned h, unsigned bw, int depth, unsigned cls,
        Visual *vis, unsigned long mask, XSetWindowAttributes *attr)
{
    (void) d; (void) parent; (void) x; (void) y; (void) w; (void) h;
    (void) bw; (void) depth; (void) cls; (void) vis; (void) mask; (void) attr;
    return 0x600001;
}

static int mock_XSetStandardProperties(Display *d, Window w, const char *a,
        const char *b, Pixmap p, char **argv, int argc, XSizeHints *hints)
{
    (void) d; (void) w; (void) a; (void) b; (void) p; (void) argv;
    (void) argc; (void) hints;
    return 0;
}

static int mock_XSelectInput(Display *d, Window w, long mask)
{
    (void) d; (void) w; (void) mask;
    return 0;
}

static void mock_XSetWMClientMachine(Display *d, Window w, XTextProperty *p)
{
    (void) d; (void) w; (void) p;
}

static Status mock_XSetWMProtocols(Display *d, Window w, Atom *a, int n)
{
    (void) d; (void) w; (void) a; (void) n;
    return 1;
}

static int mock_XSetClassHint(Display *d, Window w, XClassHint *h)
{
    (void) d; (void) w; (void) h;
    return 0;
}

static int mock_XChangeProperty(Display *d, Window w, Atom prop, Atom type,
        int format, int mode, const unsigned char *data, int nelements)
{
    unsigned long first;

    (void) d; (void) w; (void) type; (void) mode;
    if (format != 32)
        return 0;
    format32_calls++;
    CHECK(nelements == 1, "property %lu: %d elements", prop, nelements);
    CHECK((const void *) data != (const void *) &g.pid &&
          (const void *) data != (const void *) &g.label_color_rgb,
          "property %lu: data points at a 4-byte member of the global state",
          prop);
    memcpy(&first, data, sizeof(first));
    if (prop == g.wm_pid)
        CHECK(first == (unsigned long) g.pid,
              "_NET_WM_PID reads 0x%lx, expected %ld", first, (long) g.pid);
    if (prop == g.qubes_label_color)
        CHECK(first == g.label_color_rgb,
              "_QUBES_LABEL_COLOR reads 0x%lx, expected 0x%x", first,
              (unsigned) g.label_color_rgb);
    return 0;
}

#include "mkwindow.inc"

static void case_mkwindow(void)
{
    /* every byte that is not set below reads as 0xAB, so a read past the
     * end of a 4-byte member shows up in the value */
    memset(&g, 0xAB, sizeof(g));
    memset(&vm_window, 0, sizeof(vm_window));
    g.display = (Display *) &g;
    g.time_win = None;
    g.icon_data = NULL;
    g.cmdline_icon = NULL;
    g.vmname[0] = 'w';
    g.vmname[1] = 'o';
    g.vmname[2] = 'r';
    g.vmname[3] = 'k';
    g.vmname[4] = 0;
    memset(g.extra_props, 0, sizeof(g.extra_props));
    g.wm_pid = 100;
    g.qubes_label_color = 101;
    g.qubes_label = 102;
    g.qubes_vmname = 103;
    g.qubes_vmwindowid = 104;
    g.wm_user_time_window = 105;
    g.net_wm_icon = 106;
    g.pid = 4242;
    g.label_color_rgb = 0x00bd2727;
    g.label_index = 3;
    vm_window.width = 100;
    vm_window.height = 100;
    vm_window.remote_winid = 0x400001;

    mkwindow(&g, &vm_window);
    CHECK(format32_calls == 3, "%d format 32 properties set, expected 3",
          format32_calls);
}

int main(void)
{
    int failed = 0;

    failed |= run_case("mkwindow() passes longs for format 32 data", case_mkwindow);
    return failed;
}
