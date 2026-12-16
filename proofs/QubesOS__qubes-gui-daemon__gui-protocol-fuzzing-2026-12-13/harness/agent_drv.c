/* gui-fuzz: libFuzzer driver for the gui-agent (qubes-gui, gui-agent/vmside.c).
 *
 * A fuzz input is a list of records  [type:1][len:2 LE][payload]  (u22_fmt.h).
 *   type 0  VCHAN   bytes the GUI daemon writes to the vchan: its protocol version, struct
 *                   msg_xconf, then messages.  This is the input under test: in a default
 *                   setup it comes from dom0, with sys-gui/sys-gui-vnc/sys-gui-gpu from a
 *                   less trusted GUI domain.
 *   type 1  PUMP    the agent handles all pending X events
 *   types 2..14     what an ordinary application inside the qube does: map, unmap, resize,
 *                   set window state, dock a tray icon, own or request the clipboard
 * Six application windows are created by a fresh X client for every input, so their
 * window ids are the same in every run. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <signal.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include <qubes-gui-protocol.h>
#include "u22.h"
#include "u22_rt.h"
#include "u22_fmt.h"

enum { A_PUMP = 1, A_MAP, A_UNMAP, A_CONFIGURE, A_STATE, A_DOCK, A_DRAW, A_OWN, A_REQ, A_PROPDEL,
       A_DESTROY, A_NAME, A_STATE_MSG, A_TRANSIENT };
#define NWIN 6

extern uint32_t u22_mut_windows[8];
extern unsigned u22_mut_nwindows;
Window u22a_stub(void);

static Display *app;
static Window aw[NWIN];
static char aw_alive[NWIN];
static Atom a_clipboard, a_targets, a_utf8, a_png, a_incr, a_compound, a_bogus, a_sel, a_state,
            a_fs, a_da, a_hidden, a_mv, a_mh, a_xembed_info, a_tray_sel, a_tray_opcode,
            a_protocols, a_delete, a_take_focus, a_filler[4];
static int own_kind = -1;
static uint8_t small_png[128];
static size_t small_png_len;
static struct { Window req; Atom prop; size_t off; int active; } incr;
static int app_dead;

/* MSG_CLOSE for a window without WM_DELETE_WINDOW makes the agent call XKillClient(): the X
 * server then drops the application's connection.  Xlib would exit(); keep running instead. */
static void app_io_exit(Display *d, void *user)
{
    (void)d; (void)user;
    app_dead = 1;
}
static int app_io_error(Display *d)
{
    (void)d;
    app_dead = 1;
    return 0;
}

static uint32_t crc_table[256];
static uint32_t crc32b(uint32_t c, const uint8_t *p, size_t n)
{
    if (!crc_table[1])
        for (uint32_t i = 0; i < 256; i++) {
            uint32_t v = i;
            for (int k = 0; k < 8; k++) v = v & 1 ? 0xedb88320u ^ (v >> 1) : v >> 1;
            crc_table[i] = v;
        }
    c = ~c;
    while (n--) c = crc_table[(c ^ *p++) & 0xff] ^ (c >> 8);
    return ~c;
}
static size_t png_chunk(uint8_t *o, const char *type, const uint8_t *d, uint32_t n)
{
    o[0] = (uint8_t)(n >> 24); o[1] = (uint8_t)(n >> 16); o[2] = (uint8_t)(n >> 8); o[3] = (uint8_t)n;
    memcpy(o + 4, type, 4);
    if (n) memcpy(o + 8, d, n);
    uint32_t c = crc32b(0, o + 4, n + 4);
    o[8 + n] = (uint8_t)(c >> 24); o[9 + n] = (uint8_t)(c >> 16); o[10 + n] = (uint8_t)(c >> 8); o[11 + n] = (uint8_t)c;
    return 12 + n;
}
/* a valid 2x2 RGBA PNG (stored deflate block) for the application side of the clipboard */
static void make_small_png(void)
{
    static const uint8_t sig[8] = { 0x89, 'P', 'N', 'G', '\r', '\n', 0x1a, '\n' };
    uint8_t ihdr[13] = { 0, 0, 0, 2, 0, 0, 0, 2, 8, 6, 0, 0, 0 };
    uint8_t raw[18], z[2 + 5 + 18 + 4];
    uint32_t a = 1, b = 0;
    for (int i = 0; i < 18; i++) raw[i] = (uint8_t)(i % 9 == 0 ? 0 : 40 + i * 9);
    z[0] = 0x78; z[1] = 0x01; z[2] = 1; z[3] = 18; z[4] = 0; z[5] = (uint8_t)~18; z[6] = 0xff;
    memcpy(z + 7, raw, 18);
    for (int i = 0; i < 18; i++) { a = (a + raw[i]) % 65521; b = (b + a) % 65521; }
    z[25] = (uint8_t)(b >> 8); z[26] = (uint8_t)b; z[27] = (uint8_t)(a >> 8); z[28] = (uint8_t)a;
    size_t o = 0;
    memcpy(small_png, sig, 8); o = 8;
    o += png_chunk(small_png + o, "IHDR", ihdr, 13);
    o += png_chunk(small_png + o, "IDAT", z, sizeof z);
    o += png_chunk(small_png + o, "IEND", NULL, 0);
    small_png_len = o;
}

static void app_open(void)
{
    app = XOpenDisplay(NULL);
    if (!app) {
        u22_diag("u22: application X connection failed\n");
        _exit(92);
    }
    app_dead = 0;
    XSetIOErrorExitHandler(app, app_io_exit, NULL);
    Window root = DefaultRootWindow(app);
    a_clipboard = XInternAtom(app, "CLIPBOARD", False);
    a_targets = XInternAtom(app, "TARGETS", False);
    a_utf8 = XInternAtom(app, "UTF8_STRING", False);
    a_png = XInternAtom(app, "image/png", False);
    a_incr = XInternAtom(app, "INCR", False);
    a_compound = XInternAtom(app, "COMPOUND_TEXT", False);
    a_bogus = XInternAtom(app, "application/x-u22", False);
    a_sel = XInternAtom(app, "_U22_SEL", False);
    a_state = XInternAtom(app, "_NET_WM_STATE", False);
    a_fs = XInternAtom(app, "_NET_WM_STATE_FULLSCREEN", False);
    a_da = XInternAtom(app, "_NET_WM_STATE_DEMANDS_ATTENTION", False);
    a_hidden = XInternAtom(app, "_NET_WM_STATE_HIDDEN", False);
    a_mv = XInternAtom(app, "_NET_WM_STATE_MAXIMIZED_VERT", False);
    a_mh = XInternAtom(app, "_NET_WM_STATE_MAXIMIZED_HORZ", False);
    a_xembed_info = XInternAtom(app, "_XEMBED_INFO", False);
    a_tray_sel = XInternAtom(app, "_NET_SYSTEM_TRAY_S0", False);
    a_tray_opcode = XInternAtom(app, "_NET_SYSTEM_TRAY_OPCODE", False);
    a_protocols = XInternAtom(app, "WM_PROTOCOLS", False);
    a_delete = XInternAtom(app, "WM_DELETE_WINDOW", False);
    a_take_focus = XInternAtom(app, "WM_TAKE_FOCUS", False);
    a_filler[0] = XInternAtom(app, "_NET_WM_STATE_ABOVE", False);
    a_filler[1] = XInternAtom(app, "_NET_WM_STATE_STICKY", False);
    a_filler[2] = XInternAtom(app, "_NET_WM_STATE_SKIP_TASKBAR", False);
    a_filler[3] = XInternAtom(app, "_NET_WM_STATE_MODAL", False);
    for (int i = 0; i < NWIN; i++) {
        XSetWindowAttributes at;
        XWMHints wh;
        XClassHint ch = { (char *)"u22app", (char *)"U22App" };
        Atom protos[2];
        int np = 0;
        unsigned w = i == 5 ? 1 : 100 + 20 * (unsigned)i, h = i == 5 ? 1 : 80 + 10 * (unsigned)i;
        at.override_redirect = i == 4;
        at.background_pixel = 0x808080;
        at.event_mask = PropertyChangeMask | StructureNotifyMask;
        aw[i] = XCreateWindow(app, root, 10 + 40 * i, 10 + 30 * i, w, h, i == 3 ? 2 : 0, CopyFromParent,
                              InputOutput, CopyFromParent, CWOverrideRedirect | CWBackPixel | CWEventMask, &at);
        aw_alive[i] = 1;
        XStoreName(app, aw[i], i == 2 ? "caf\xc3\xa9 \xe2\x80\xa6" : "u22 window");
        XSetClassHint(app, aw[i], &ch);
        wh.flags = InputHint; wh.input = i % 2 == 0;
        XSetWMHints(app, aw[i], &wh);
        if (i % 3 != 1) protos[np++] = a_delete;
        if (i % 2) protos[np++] = a_take_focus;
        if (np) XSetWMProtocols(app, aw[i], protos, np);
        if (i == 5) {
            long info[2] = { 0, 1 };
            XChangeProperty(app, aw[i], a_xembed_info, a_xembed_info, 32, PropModeReplace, (unsigned char *)info, 2);
        }
    }
    XSync(app, False);
    own_kind = -1;
    incr.active = 0;
}

static void app_close(void)
{
    if (app)
        XCloseDisplay(app);
    app = NULL;
}

static void app_selection_request(XSelectionRequestEvent *r)
{
    XEvent resp;
    Atom prop = r->property ? r->property : r->target;
    int ok = 1;

    if (r->target == a_targets) {
        Atom list[3];
        int n = 0;
        list[n++] = a_targets;
        if (own_kind == 0) { list[n++] = a_utf8; list[n++] = XA_STRING; }
        else if (own_kind == 1) list[n++] = XA_STRING;
        else if (own_kind == 2 || own_kind == 3) list[n++] = a_png;
        else list[n++] = a_bogus;
        XChangeProperty(app, r->requestor, prop, XA_ATOM, 32, PropModeReplace, (unsigned char *)list, n);
    } else if ((r->target == a_utf8 || r->target == XA_STRING) && own_kind <= 1) {
        static const char text[] = "clipboard text from an application in the qube";
        XChangeProperty(app, r->requestor, prop, r->target, 8, PropModeReplace, (const unsigned char *)text, sizeof text - 1);
    } else if (r->target == a_png && own_kind == 2) {
        XChangeProperty(app, r->requestor, prop, a_png, 8, PropModeReplace, small_png, (int)small_png_len);
    } else if (r->target == a_png && own_kind == 3) {
        long total = (long)small_png_len;
        XSelectInput(app, r->requestor, PropertyChangeMask);
        XChangeProperty(app, r->requestor, prop, a_incr, 32, PropModeReplace, (unsigned char *)&total, 1);
        incr.req = r->requestor; incr.prop = prop; incr.off = 0; incr.active = 1;
    } else {
        ok = 0;
    }
    memset(&resp, 0, sizeof resp);
    resp.xselection.type = SelectionNotify;
    resp.xselection.requestor = r->requestor;
    resp.xselection.selection = r->selection;
    resp.xselection.target = r->target;
    resp.xselection.property = ok ? prop : None;
    resp.xselection.time = r->time;
    XSendEvent(app, r->requestor, False, NoEventMask, &resp);
}

static int app_process(void)
{
    int did = 0;
    if (app_dead)
        return 0;
    XSync(app, False);
    while (!app_dead && XPending(app)) {
        XEvent ev;
        XNextEvent(app, &ev);
        if (ev.type == SelectionRequest) {
            app_selection_request(&ev.xselectionrequest);
            did = 1;
        } else if (ev.type == PropertyNotify && incr.active && ev.xproperty.window == incr.req &&
                   ev.xproperty.atom == incr.prop && ev.xproperty.state == PropertyDelete) {
            size_t left = small_png_len - incr.off, n = left > 40 ? 40 : left;
            XChangeProperty(app, incr.req, incr.prop, a_png, 8, PropModeReplace, small_png + incr.off, (int)n);
            incr.off += n;
            if (!n)
                incr.active = 0;
            did = 1;
        }
    }
    if (did && !app_dead)
        XSync(app, False);
    return did;
}

static void pump(void)
{
    Display *d = u22a_display();
    for (int round = 0; round < 8; round++) {
        if (!app_dead)
            XSync(app, False);
        XSync(d, False);
        int n = u22a_events(4000);
        int t = app_process();
        if (!n && !t)
            break;
    }
}

static unsigned rd8(const uint8_t *p, unsigned len, unsigned off) { return off < len ? p[off] : 0; }
static unsigned rd16(const uint8_t *p, unsigned len, unsigned off) { return rd8(p, len, off) | rd8(p, len, off + 1) << 8; }

static void do_op(unsigned type, const uint8_t *p, unsigned len)
{
    unsigned i = rd8(p, len, 0) % NWIN;
    Window root = DefaultRootWindow(app);

    if (type == A_PUMP) {
        pump();
        return;
    }
    if (app_dead || (type != A_OWN && !aw_alive[i]))
        return;
    switch (type) {
    case A_MAP: XMapWindow(app, aw[i]); break;
    case A_UNMAP: XUnmapWindow(app, aw[i]); break;
    case A_CONFIGURE:
        XMoveResizeWindow(app, aw[i], (int16_t)rd16(p, len, 1) % 3000, (int16_t)rd16(p, len, 3) % 2000,
                          1 + rd16(p, len, 5) % 2000, 1 + rd16(p, len, 7) % 1500);
        break;
    case A_STATE: {
        unsigned bits = rd8(p, len, 1), extra = rd8(p, len, 2) % 4;
        Atom list[9];
        int n = 0;
        if (bits & 1) list[n++] = a_fs;
        if (bits & 2) list[n++] = a_da;
        if (bits & 4) list[n++] = a_hidden;
        if (bits & 8) list[n++] = a_mv;
        if (bits & 16) list[n++] = a_mh;
        for (unsigned k = 0; k < extra; k++) list[n++] = a_filler[k];
        if (bits & 128) XDeleteProperty(app, aw[i], a_state);
        else XChangeProperty(app, aw[i], a_state, XA_ATOM, 32, PropModeReplace, (unsigned char *)list, n);
        break;
    }
    case A_DOCK: {
        Window tray = XGetSelectionOwner(app, a_tray_sel);
        if (tray != None) {
            XEvent ev;
            memset(&ev, 0, sizeof ev);
            ev.xclient.type = ClientMessage;
            ev.xclient.window = tray;
            ev.xclient.message_type = a_tray_opcode;
            ev.xclient.format = 32;
            ev.xclient.data.l[0] = CurrentTime;
            ev.xclient.data.l[1] = 0;
            ev.xclient.data.l[2] = (long)aw[i];
            XSendEvent(app, tray, False, NoEventMask, &ev);
        }
        break;
    }
    case A_DRAW:
        XClearArea(app, aw[i], 0, 0, 0, 0, False);
        XFillRectangle(app, aw[i], DefaultGC(app, DefaultScreen(app)), rd8(p, len, 1), rd8(p, len, 2), 1 + rd8(p, len, 3), 1 + rd8(p, len, 4));
        break;
    case A_OWN:
        own_kind = (int)(rd8(p, len, 0) % 5);
        XSetSelectionOwner(app, a_clipboard, aw[0], CurrentTime);
        break;
    case A_REQ: {
        const Atom targets[6] = { a_targets, a_utf8, XA_STRING, a_compound, a_png, a_bogus };
        XConvertSelection(app, (rd8(p, len, 2) & 1) ? XA_PRIMARY : a_clipboard, targets[rd8(p, len, 1) % 6],
                          a_sel, aw[i], CurrentTime);
        break;
    }
    case A_PROPDEL:
        XDeleteProperty(app, aw[i], a_sel);
        break;
    case A_DESTROY:
        XDestroyWindow(app, aw[i]);
        aw_alive[i] = 0;
        break;
    case A_NAME:
        XStoreName(app, aw[i], (rd8(p, len, 1) & 1) ? "\xff\xfe renamed \x01" : "renamed");
        break;
    case A_STATE_MSG: {
        const Atom st[5] = { a_fs, a_da, a_hidden, a_mv, a_mh };
        XEvent ev;
        memset(&ev, 0, sizeof ev);
        ev.xclient.type = ClientMessage;
        ev.xclient.window = aw[i];
        ev.xclient.message_type = a_state;
        ev.xclient.format = 32;
        ev.xclient.data.l[0] = rd8(p, len, 1) % 4;
        ev.xclient.data.l[1] = (long)st[rd8(p, len, 2) % 5];
        ev.xclient.data.l[2] = (rd8(p, len, 3) & 1) ? (long)st[rd8(p, len, 4) % 5] : 0;
        XSendEvent(app, root, False, SubstructureNotifyMask | SubstructureRedirectMask, &ev);
        break;
    }
    case A_TRANSIENT:
        XSetTransientForHint(app, aw[i], aw[rd8(p, len, 1) % NWIN]);
        break;
    default:
        return;
    }
    if (!app_dead)
        XSync(app, False);
}

/* agent to daemon messages are not secret from the GUI domain, so only the pattern scan runs */
static int out_hook(uint32_t type, uint32_t window, uint32_t len, const uint8_t *body,
                    size_t *skip_from, size_t *skip_to)
{
    (void)window; (void)len; (void)body;
    if (type == MSG_MAP && !getenv("U22_NO_KNOWN_SKIP")) {
        /* found by this harness: process_xevent_map() does not check XGetWindowAttributes(),
         * so override_redirect is stack garbage when the window is already gone (see the
         * lane's finding notes); do not stop on it again */
        *skip_from = 4; *skip_to = 8;
    }
    return type == MSG_CLIPBOARD_DATA || type == 150 || type == MSG_WMNAME || type == MSG_WMCLASS;
}

static uint8_t stream[U22_MAX_INPUT];
static size_t rec_end[U22_MAX_RECS];

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    static struct u22_rec recs[U22_MAX_RECS];
    int n = u22_parse(data, size, recs, U22_MAX_RECS);
    size_t slen = 0;
    int nv = 0;
    volatile int normal_end = 0;

    for (int i = 0; i < n; i++) {
        if (recs[i].type != R_VCHAN)
            continue;
        if (slen + recs[i].len > sizeof stream)
            break;
        memcpy(stream + slen, recs[i].p, recs[i].len);
        slen += recs[i].len;
        rec_end[nv++] = slen;
    }
    app_open();
    u22_input_begin(stream, slen, rec_end, nv);
    if (sigsetjmp(u22_top, 0) == 0) {
        int k = 0;
        u22_in_target = 1;
        u22_vin_limit_record(0);
        u22a_handshake();
        pump();
        for (int i = 0; i < n; i++) {
            if (recs[i].type == R_VCHAN) {
                u22_vin_limit_record(k++);
                u22a_messages();
            } else {
                do_op(recs[i].type, recs[i].p, recs[i].len);
            }
        }
        u22_vin_limit_all();
        u22a_messages();
        pump();
        normal_end = 1;
    }
    u22_in_target = 0;
    app_close();
    u22a_reset();
    u22_input_end(normal_end);
    return 0;
}

int LLVMFuzzerInitialize(int *argc, char ***argv)
{
    static char *dargv[16];
    static char extra[256];
    int n = 0;
    const char *s;
    (void)argc; (void)argv;

    u22_rt_init();
    dargv[n++] = (char *)"qubes-gui";
    if ((s = getenv("U22_AGENT_ARGS"))) {
        snprintf(extra, sizeof extra, "%s", s);
        for (char *t = strtok(extra, " "); t && n < 14; t = strtok(NULL, " "))
            dargv[n++] = t;
    }
    dargv[n] = NULL;
    u22_out_hook = out_hook;
    make_small_png();
    u22a_init(n, dargv);
    XSetIOErrorHandler(app_io_error);
    /* learn the application window ids once; they repeat for every later X client */
    app_open();
    for (int i = 0; i < NWIN; i++)
        u22_mut_windows[i] = (uint32_t)aw[i];
    u22_mut_windows[6] = (uint32_t)u22a_stub();
    u22_mut_nwindows = 7;
    if (getenv("U22_TRACE"))
        u22_diag("u22: application windows 0x%lx..0x%lx stub 0x%lx\n", aw[0], aw[NWIN - 1], u22a_stub());
    app_close();
    u22a_reset();
    return 0;
}
