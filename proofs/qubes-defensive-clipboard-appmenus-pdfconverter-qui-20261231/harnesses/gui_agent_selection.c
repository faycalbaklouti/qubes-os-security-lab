/*
 * Runs process_xevent_selection() of gui-agent/vmside.c against a real X
 * server. The function is cut out of the tree under test by
 * gui_agent_selection.sh and included below. The owner of the selection is
 * played by this program: it answers the way an owner does, by setting the
 * property on the requestor window or by refusing the conversion.
 */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <X11/Xatom.h>
#include <X11/Xlib.h>

typedef struct libvchan libvchan_t;

typedef struct {
    Display *display;
    Window stub_win;
    Atom qprop, targets, incr, image_png, clipboard, utf8_string_atom;
    Time time;
    int log_level;
    int protocol_version;
    libvchan_t *vchan;
    unsigned char *incr_data;
    size_t incr_data_len;
    bool incr_active;
} Ghandles;

static int sent_calls;
static size_t sent_len;
static char sent_data[64];

static void send_clipboard_data(libvchan_t *vchan, XID window, char *data,
        uint32_t len, int protocol_version)
{
    (void)vchan;
    (void)window;
    (void)protocol_version;
    sent_calls++;
    sent_len = len;
    if (len > 0 && len < sizeof(sent_data))
        memcpy(sent_data, data, len);
}

static void handle_targets_list(Ghandles *g, unsigned char *data, int len)
{
    (void)g;
    (void)data;
    (void)len;
}

static void send_clipboard_image_data(Ghandles *g, XID window,
        unsigned char *data, unsigned long len)
{
    (void)g;
    (void)window;
    (void)data;
    (void)len;
}

#include "vmside_function.c"

static int failures;

static void check(bool ok, const char *what)
{
    printf("%s: %s\n", ok ? "ok" : "FAILED", what);
    if (!ok)
        failures++;
}

/* the owner answers a request of the agent for text */
static void answer(Ghandles *g, const char *text, bool refuse)
{
    XSelectionEvent ev = {
        .type = SelectionNotify,
        .display = g->display,
        .requestor = g->stub_win,
        .selection = g->clipboard,
        .target = XA_STRING,
        .property = refuse ? None : g->qprop,
        .time = 1,
    };

    sent_calls = 0;
    sent_len = 0;
    if (!refuse)
        XChangeProperty(g->display, g->stub_win, g->qprop, XA_STRING, 8,
                PropModeReplace, (const unsigned char *)text, strlen(text));
    XSync(g->display, False);
    process_xevent_selection(g, &ev);
}

int main(void)
{
    Ghandles g = {0};
    Display *display = XOpenDisplay(NULL);

    setvbuf(stdout, NULL, _IONBF, 0);

    if (!display) {
        fprintf(stderr, "no X server\n");
        return 2;
    }
    g.display = display;
    g.protocol_version = 9;
    g.stub_win = XCreateSimpleWindow(display, DefaultRootWindow(display),
            0, 0, 1, 1, 0, 0, 0);
    g.qprop = XInternAtom(display, "QUBES_SELECTION", False);
    g.targets = XInternAtom(display, "TARGETS", False);
    g.incr = XInternAtom(display, "INCR", False);
    g.image_png = XInternAtom(display, "image/png", False);
    g.clipboard = XInternAtom(display, "CLIPBOARD", False);
    g.utf8_string_atom = XInternAtom(display, "UTF8_STRING", False);

    answer(&g, "hello", false);
    check(sent_calls == 1 && sent_len == 5 && !memcmp(sent_data, "hello", 5),
            "text of the owner is sent to xside");

    answer(&g, "", true);
    check(sent_calls == 1 && sent_len == 0,
            "refused conversion is reported as an empty clipboard");

    answer(&g, "", false);
    check(sent_calls == 1 && sent_len == 0,
            "empty property is reported as an empty clipboard");

    XCloseDisplay(display);
    return failures ? 1 : 0;
}
