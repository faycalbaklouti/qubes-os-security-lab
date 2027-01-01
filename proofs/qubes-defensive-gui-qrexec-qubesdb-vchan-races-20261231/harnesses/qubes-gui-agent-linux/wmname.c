/*
 * Check for get_net_wmname() in gui-agent/vmside.c, run against a real X
 * server (Xvfb). The test includes the real vmside.c.
 *
 * XGetWindowProperty() hands back a buffer even when the property has a
 * different type than the one asked for, and the caller has to free it. The
 * test reads such a property many times and looks at what stays allocated.
 */
#include <stdio.h>
#include <string.h>

#define main vmside_main
#include VMSIDE_SOURCE
#undef main

/* from libasan; the GCC package ships no header for it */
size_t __sanitizer_get_current_allocated_bytes(void);

static int failures;

#define CHECK(cond, what) do {                                          \
    int ok_ = !!(cond);                                                 \
    printf("%s: %s\n", ok_ ? "ok" : "FAIL", what);                      \
    if (!ok_)                                                           \
        failures++;                                                     \
} while (0)

enum { ROUNDS = 1000 };

int main(void) {
    Ghandles g;
    char out[128];
    size_t before;
    Window win;
    int i, found = 0;

    memset(&g, 0, sizeof(g));
    g.display = XOpenDisplay(NULL);
    if (!g.display) {
        fprintf(stderr, "no X display, run this under xvfb-run\n");
        return 2;
    }
    g.net_wm_name = XInternAtom(g.display, "_NET_WM_NAME", False);
    g.utf8_string_atom = XInternAtom(g.display, "UTF8_STRING", False);
    win = XCreateSimpleWindow(g.display, DefaultRootWindow(g.display),
            0, 0, 10, 10, 0, 0, 0);

    /* a title with the wrong type, as a legacy client would set it */
    XChangeProperty(g.display, win, g.net_wm_name, XA_STRING, 8,
            PropModeReplace, (unsigned char *)"legacy title", 12);
    XSync(g.display, False);
    CHECK(get_net_wmname(&g, win, out, sizeof(out)) == 0,
            "title of another type is not used");
    before = __sanitizer_get_current_allocated_bytes();
    for (i = 0; i < ROUNDS; i++)
        found += get_net_wmname(&g, win, out, sizeof(out));
    CHECK(found == 0 &&
            __sanitizer_get_current_allocated_bytes() == before,
            "title of another type: nothing stays allocated");

    /* normal use: a UTF8_STRING title is returned and nothing stays allocated */
    XChangeProperty(g.display, win, g.net_wm_name, g.utf8_string_atom, 8,
            PropModeReplace, (unsigned char *)"plain title", 11);
    XSync(g.display, False);
    memset(out, 0, sizeof(out));
    CHECK(get_net_wmname(&g, win, out, sizeof(out)) == 1 &&
            strcmp(out, "plain title") == 0, "UTF8_STRING title is returned");
    before = __sanitizer_get_current_allocated_bytes();
    for (i = 0; i < ROUNDS; i++)
        found += get_net_wmname(&g, win, out, sizeof(out));
    CHECK(__sanitizer_get_current_allocated_bytes() == before,
            "UTF8_STRING title: nothing stays allocated");

    /* a window without the property */
    XDeleteProperty(g.display, win, g.net_wm_name);
    XSync(g.display, False);
    CHECK(get_net_wmname(&g, win, out, sizeof(out)) == 0,
            "window without a title: nothing returned");
    before = __sanitizer_get_current_allocated_bytes();
    for (i = 0; i < ROUNDS; i++)
        found += get_net_wmname(&g, win, out, sizeof(out));
    CHECK(__sanitizer_get_current_allocated_bytes() == before,
            "window without a title: nothing stays allocated");

    XCloseDisplay(g.display);
    printf("%s\n", failures ? "wmname checks FAILED" : "wmname checks passed");
    return failures != 0;
}
