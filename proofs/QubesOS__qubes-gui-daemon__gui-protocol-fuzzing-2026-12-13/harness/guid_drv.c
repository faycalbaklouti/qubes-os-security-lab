/* gui-fuzz: libFuzzer driver for qubes-guid.
 *
 * A fuzz input is a list of records  [type:1][len:2 LE][payload].
 *   type 0  VCHAN   bytes the untrusted agent writes to the GUI vchan (the first four are its
 *                   protocol version); this is the only attacker-controlled part
 *   type 1  PUMP    the daemon reads and handles all pending X events
 *   other types     things the dom0 side does while the daemon runs: pointer/keyboard input
 *                   (XTEST), window-manager style actions on the daemon's windows, the system
 *                   tray, another qube's clipboard copy, time passing
 * The daemon code runs exactly as in main()'s loop: handle_message() while a header is
 * available, process_xevent() while events are pending. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/stat.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include <X11/keysym.h>
#include <X11/extensions/XTest.h>
#include <qubes-gui-protocol.h>
#include "u22.h"
#include "u22_rt.h"
#include "u22_fmt.h"

size_t LLVMFuzzerMutate(uint8_t *Data, size_t Size, size_t MaxSize);

static Display *ctl;
static Window root, tray_win, saver_win;
static int root_w, root_h;
static Atom a_tray_sel, a_tray_opcode, a_xembed, a_manager, a_wm_state, a_fs, a_da, a_hidden,
            a_mv, a_mh, a_frame_ext, a_workarea, a_curdesk, a_wm_protocols, a_wm_delete,
            a_wm_ping, a_u22;
static int tray_alive, tray_icon = 24;
static Window embedded[64];
static int n_embedded;
/* window-manager model (U22_WM=1): a reparenting WM as xfwm4 is in dom0.  It owns
 * SubstructureRedirect on the root window, frames every mapped non-override-redirect window,
 * answers configure requests with a synthetic ConfigureNotify, applies _NET_WM_STATE requests
 * and keeps _NET_FRAME_EXTENTS up to date.  Deliberately not modelled: placement policy,
 * size hints, focus policy, workspaces. */
struct frame { Window frame, client; int l, r, t, b, sx, sy; unsigned sw, sh; char used, full, max, hidden; };
static struct frame fr[64];
static int wm_on, wm_cascade;
static Atom a_wm_change_state;
static struct frame *frame_of(Window client);
static void wm_unmanage(struct frame *f, int client_gone);
static int wm_event(XEvent *ev);
static KeyCode kc[12];
static char key_down[12], btn_down[6];
static unsigned keys_since_seed, keys_total, keys_unpumped;
static uint64_t clip_expected;
static int is_main_build;
static int wm_mode;
static int real_wm;
/* honest-agent mode (AGENT record, bit 1): the agent acknowledges every MSG_CONFIGURE the
 * daemon sends by echoing the same geometry, as the real gui-agent does */
static int autoack;
static struct { uint32_t window; uint8_t body[20]; char used; } acks[16];

static const KeySym keysyms[12] = {
    XK_Control_L, XK_Shift_L, XK_Alt_L, XK_Super_L, XK_c, XK_v,
    XK_a, XK_Escape, XK_F11, XK_Return, XK_Insert, XK_Tab,
};

#define CLIP "/var/run/qubes/qubes-clipboard.bin"
static const char *const clip_files[5] = { CLIP, CLIP ".image", CLIP ".source", CLIP ".metadata", CLIP ".xevent" };

static uint64_t clip_hash(void)
{
    uint64_t h = 1469598103934665603ULL;
    static uint8_t buf[1 << 16];
    for (int i = 0; i < 5; i++) {
        int fd = open(clip_files[i], O_RDONLY);
        h = (h ^ (uint64_t)(fd >= 0)) * 1099511628211ULL;
        if (fd < 0)
            continue;
        ssize_t n;
        while ((n = read(fd, buf, sizeof buf)) > 0)
            for (ssize_t k = 0; k < n; k++)
                h = (h ^ buf[k]) * 1099511628211ULL;
        close(fd);
    }
    return h;
}

static Time server_time(void)
{
    XEvent ev;
    XChangeProperty(ctl, tray_win, a_u22, XA_STRING, 8, PropModeAppend, (unsigned char *)"", 0);
    XWindowEvent(ctl, tray_win, PropertyChangeMask, &ev);
    return ev.xproperty.time;
}

static void put_file(const char *path, const void *data, size_t len)
{
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0660);
    if (fd < 0)
        return;
    if (len && write(fd, data, len) < 0) { }
    close(fd);
}

/* another qube ("othervm") copied to the global clipboard just now: write the same files
 * its qubes-guid would write (save_clipboard_metadata() format) */
static void clip_seed(unsigned kind, unsigned size)
{
    static uint8_t data[1 << 16];
    char meta[1024];
    unsigned long t = (unsigned long)server_time();
    unsigned w = 0, h = 0, sent = 0, type = 0, cleared = 0;

    kind %= 3;
    if (kind == 1 && !is_main_build)
        kind = 0;
    for (unsigned i = 0; i < sizeof data; i++)
        data[i] = (uint8_t)('A' + (i * 7 + size) % 26);
    if (kind == 0) {
        sent = size ? size : 1;
        put_file(CLIP, data, sent);
        put_file(CLIP ".image", "", 0);
    } else if (kind == 1) {
        w = 1 + size % 64; h = 1 + (size >> 8) % 64;
        sent = w * h * 4; type = 1;
        put_file(CLIP ".image", data, sent);
        put_file(CLIP, "", 0);
    } else {
        cleared = 1;
        put_file(CLIP, "", 0);
        put_file(CLIP ".image", "", 0);
    }
    put_file(CLIP ".source", cleared ? "" : "othervm", cleared ? 0 : 7);
    snprintf(meta, sizeof meta, "%lu\n", t);
    put_file(CLIP ".xevent", meta, strlen(meta));
    snprintf(meta, sizeof meta,
             "{\n\"vmname\":\"othervm\",\n\"xevent_timestamp\":%lu,\n\"successful\":1,\n"
             "\"copy_action\":%d,\n\"paste_action\":%d,\n\"malformed_request\":0,\n"
             "\"oversized_request\":0,\n\"cleared\":%u,\n\"qrexec_clipboard\":0,\n"
             "\"sent_size\":%u,\n\"buffer_size\":64000,\n\"data_type\":%u,\n"
             "\"image_width\":%u,\n\"image_height\":%u,\n"
             "\"protocol_version_xside\":65545,\n\"protocol_version_vmside\":65545\n}\n",
             t, !cleared, cleared, cleared, sent, type, w, h);
    put_file(CLIP ".metadata", meta, strlen(meta));
    clip_expected = clip_hash();
    /* key presses the daemon has not handled yet still count as newer than this state */
    keys_since_seed = keys_unpumped;
}

/* clipboard content may reach the agent only after the user pressed a key in this input */
static int out_hook(uint32_t type, uint32_t window, uint32_t len, const uint8_t *body,
                    size_t *skip_from, size_t *skip_to)
{
    (void)window; (void)len; (void)body;
    if (type == MSG_CLIPBOARD_DATA || type == 150 /* MSG_CLIPBOARD_DATA_IMAGE */) {
        if (!keys_total) {
            u22_diag("U22-CLIPBOARD-LEAK: daemon sent clipboard data (type %u) to the agent without any key press\n", type);
            abort();
        }
        return 1;
    }
    if (type == MSG_CONFIGURE && len == 20 && autoack) {
        int slot = -1;
        for (int i = 0; i < 16; i++) {
            if (acks[i].used && acks[i].window == window) { slot = i; break; }
            if (!acks[i].used && slot < 0) slot = i;
        }
        if (slot >= 0) {
            acks[slot].used = 1; acks[slot].window = window;
            memcpy(acks[slot].body, body, 20);
        }
    }
    if (type == MSG_MAP && !getenv("U22_NO_KNOWN_SKIP")) {
        /* known: process_xevent_mapnotify() leaves map_info.transient_for unset
         * (tracker advisory 23, proof "mapnotify-map-info"); do not stop on it again */
        *skip_from = 0; *skip_to = 4;
    }
    return 0;
}

static int pick(unsigned idx, Window *w, int *x, int *y, unsigned *ww, unsigned *hh, int *mapped, int *docked)
{
    unsigned c = u22g_window_count();
    if (!c)
        return 0;
    return u22g_window(idx % c, w, x, y, ww, hh, mapped, docked);
}

static void send_xembed(Window icon, long msg)
{
    XEvent ev;
    memset(&ev, 0, sizeof ev);
    ev.xclient.type = ClientMessage;
    ev.xclient.window = icon;
    ev.xclient.message_type = a_xembed;
    ev.xclient.format = 32;
    ev.xclient.data.l[0] = CurrentTime;
    ev.xclient.data.l[1] = msg;
    ev.xclient.data.l[3] = (long)tray_win;
    ev.xclient.data.l[4] = 0;
    XSendEvent(ctl, icon, False, NoEventMask, &ev);
}

/* what a system tray (xfce4-panel systray, GtkSocket) does with a dock request */
static void tray_embed(Window icon)
{
    if (n_embedded >= 64)
        return;
    XReparentWindow(ctl, icon, tray_win, 4 + (n_embedded % 12) * (tray_icon + 2), 4);
    XResizeWindow(ctl, icon, (unsigned)tray_icon, (unsigned)tray_icon);
    send_xembed(icon, 0 /* XEMBED_EMBEDDED_NOTIFY */);
    XMapWindow(ctl, icon);
    embedded[n_embedded++] = icon;
}

static int tray_process(void)
{
    int did = 0;
    XSync(ctl, False);
    while (XPending(ctl)) {
        XEvent ev;
        XNextEvent(ctl, &ev);
        if (ev.type == ClientMessage && ev.xclient.message_type == a_tray_opcode &&
            ev.xclient.data.l[1] == 0 /* SYSTEM_TRAY_REQUEST_DOCK */ && tray_alive) {
            struct frame *f = frame_of((Window)ev.xclient.data.l[2]);
            if (f)
                wm_unmanage(f, 0);
            tray_embed((Window)ev.xclient.data.l[2]);
            did = 1;
        } else if (wm_mode && wm_event(&ev)) {
            did = 1;
        }
    }
    if (did)
        XSync(ctl, False);
    return did;
}

static void tray_start(int announce)
{
    XMapWindow(ctl, tray_win);
    XSetSelectionOwner(ctl, a_tray_sel, tray_win, CurrentTime);
    tray_alive = 1;
    if (announce) {
        XEvent ev;
        memset(&ev, 0, sizeof ev);
        ev.xclient.type = ClientMessage;
        ev.xclient.window = root;
        ev.xclient.message_type = a_manager;
        ev.xclient.format = 32;
        ev.xclient.data.l[0] = (long)server_time();
        ev.xclient.data.l[1] = (long)a_tray_sel;
        ev.xclient.data.l[2] = (long)tray_win;
        XSendEvent(ctl, root, False, StructureNotifyMask, &ev);
    }
}

static void tray_die(void)
{
    /* the embedder goes away; save-set semantics put its clients back on the root window */
    for (int i = 0; i < n_embedded; i++) {
        XUnmapWindow(ctl, embedded[i]);
        XReparentWindow(ctl, embedded[i], root, 0, 0);
    }
    n_embedded = 0;
    XSetSelectionOwner(ctl, a_tray_sel, None, CurrentTime);
    tray_alive = 0;
}

static struct frame *frame_of(Window client)
{
    for (int i = 0; i < 64; i++)
        if (fr[i].used && fr[i].client == client)
            return &fr[i];
    return NULL;
}

static void wm_synth(struct frame *f)
{
    Window r;
    int fx, fy, cx, cy;
    unsigned fw, fh, cw, ch, b, d;
    XEvent ev;
    if (!XGetGeometry(ctl, f->frame, &r, &fx, &fy, &fw, &fh, &b, &d) ||
        !XGetGeometry(ctl, f->client, &r, &cx, &cy, &cw, &ch, &b, &d))
        return;
    memset(&ev, 0, sizeof ev);
    ev.xconfigure.type = ConfigureNotify;
    ev.xconfigure.event = f->client;
    ev.xconfigure.window = f->client;
    ev.xconfigure.x = fx + cx;
    ev.xconfigure.y = fy + cy;
    ev.xconfigure.width = (int)cw;
    ev.xconfigure.height = (int)ch;
    XSendEvent(ctl, f->client, False, StructureNotifyMask, &ev);
}

static void wm_set_extents(struct frame *f)
{
    long e[4] = { f->l, f->r, f->t, f->b };
    XChangeProperty(ctl, f->client, a_frame_ext, XA_CARDINAL, 32, PropModeReplace, (unsigned char *)e, 4);
}

/* part of the frame always stays on the screen, as with xfwm4 */
static void wm_layout(struct frame *f, int fx, int fy, unsigned cw, unsigned ch)
{
    int fw = (int)cw + f->l + f->r, fh = (int)ch + f->t + f->b;
    if (fx < 15 - fw) fx = 15 - fw;
    if (fx > root_w - 15) fx = root_w - 15;
    if (fy < 0) fy = 0;
    if (fy > root_h - 15) fy = root_h - 15;
    XMoveResizeWindow(ctl, f->frame, fx, fy, (unsigned)fw, (unsigned)fh);
    XMoveResizeWindow(ctl, f->client, f->l, f->t, cw, ch);
    wm_synth(f);
}

static unsigned wm_read_state(Window w, Atom *list, unsigned max)
{
    Atom type;
    int fmt;
    unsigned long n = 0, left;
    unsigned char *data = NULL;
    unsigned c = 0;
    if (XGetWindowProperty(ctl, w, a_wm_state, 0, max, False, XA_ATOM, &type, &fmt, &n, &left, &data) != Success)
        return 0;
    if (type == XA_ATOM && fmt == 32)
        for (; c < n && c < max; c++)
            list[c] = ((Atom *)data)[c];
    if (data)
        XFree(data);
    return c;
}

static void wm_apply_state(struct frame *f)
{
    Atom list[16];
    unsigned n = wm_read_state(f->client, list, 16);
    int fs = 0, mv = 0, mh = 0, hid = 0;
    Window r;
    int fx, fy;
    unsigned fw, fh, cw, ch, b, d;

    for (unsigned i = 0; i < n; i++) {
        fs |= list[i] == a_fs; mv |= list[i] == a_mv; mh |= list[i] == a_mh; hid |= list[i] == a_hidden;
    }
    if (!XGetGeometry(ctl, f->frame, &r, &fx, &fy, &fw, &fh, &b, &d))
        return;
    cw = fw - (unsigned)(f->l + f->r); ch = fh - (unsigned)(f->t + f->b);
    if ((fs || (mv && mh)) && !f->full && !f->max) {
        f->sx = fx; f->sy = fy; f->sw = cw; f->sh = ch;
    }
    if (fs) {
        f->l = f->r = f->t = f->b = 0;
        f->full = 1; f->max = 0;
        wm_set_extents(f);
        XMoveResizeWindow(ctl, f->frame, 0, 0, (unsigned)root_w, (unsigned)root_h);
        XMoveResizeWindow(ctl, f->client, 0, 0, (unsigned)root_w, (unsigned)root_h);
    } else {
        int was = f->full || f->max;
        f->l = 2; f->r = 2; f->t = 22; f->b = 2;
        if (f->full)
            wm_set_extents(f);
        f->full = 0;
        if (mv && mh) {
            f->max = 1;
            XMoveResizeWindow(ctl, f->frame, 0, 0, (unsigned)root_w, (unsigned)root_h);
            XMoveResizeWindow(ctl, f->client, f->l, f->t, (unsigned)(root_w - 4), (unsigned)(root_h - 24));
        } else if (was) {
            f->max = 0;
            XMoveResizeWindow(ctl, f->frame, f->sx, f->sy, f->sw + 4, f->sh + 24);
            XMoveResizeWindow(ctl, f->client, f->l, f->t, f->sw, f->sh);
        }
    }
    if (hid && !f->hidden)
        XUnmapWindow(ctl, f->frame);
    else if (!hid && f->hidden)
        XMapWindow(ctl, f->frame);
    f->hidden = (char)hid;
    wm_synth(f);
}

static void wm_manage(Window w)
{
    XWindowAttributes a;
    XSizeHints h;
    long supplied;
    struct frame *f = NULL;
    int fx, fy;

    if (frame_of(w) || !XGetWindowAttributes(ctl, w, &a) || a.override_redirect)
        return;
    for (int i = 0; i < 64 && !f; i++)
        if (!fr[i].used)
            f = &fr[i];
    if (!f)
        return;
    memset(f, 0, sizeof *f);
    f->l = 2; f->r = 2; f->t = 22; f->b = 2;
    if (XGetWMNormalHints(ctl, w, &h, &supplied) && (h.flags & (USPosition | PPosition))) {
        fx = a.x - f->l; fy = a.y - f->t;
    } else {
        fx = fy = 40 + 28 * (wm_cascade++ % 10);
    }
    f->frame = XCreateSimpleWindow(ctl, root, fx, fy, (unsigned)a.width + 4, (unsigned)a.height + 24, 0, 0, 0x404040);
    f->client = w;
    f->used = 1;
    XSelectInput(ctl, f->frame, SubstructureRedirectMask | SubstructureNotifyMask);
    XAddToSaveSet(ctl, w);
    XReparentWindow(ctl, w, f->frame, f->l, f->t);
    wm_set_extents(f);
    wm_layout(f, fx, fy, (unsigned)a.width, (unsigned)a.height);
    XMapWindow(ctl, w);
    XMapWindow(ctl, f->frame);
    wm_apply_state(f);
}

static void wm_unmanage(struct frame *f, int client_gone)
{
    Window r;
    int fx, fy;
    unsigned w, h, b, d;
    f->used = 0;
    if (!client_gone && XGetGeometry(ctl, f->frame, &r, &fx, &fy, &w, &h, &b, &d)) {
        /* xfwm4 leaves _NET_FRAME_EXTENTS on the window it unframes (tracker advisory 23) */
        XReparentWindow(ctl, f->client, root, fx + f->l, fy + f->t);
        XRemoveFromSaveSet(ctl, f->client);
        XSync(ctl, False);
    }
    XDestroyWindow(ctl, f->frame);
}

static void wm_manage_all(void)
{
    unsigned c = u22g_window_count();
    for (unsigned i = 0; i < c; i++) {
        Window w; int x, y, mapped, docked; unsigned ww, hh;
        if (u22g_window(i, &w, &x, &y, &ww, &hh, &mapped, &docked) && mapped && !docked)
            wm_manage(w);
    }
}

static void wm_unmanage_all(void)
{
    for (int i = 0; i < 64; i++)
        if (fr[i].used)
            wm_unmanage(&fr[i], 0);
}

static void wm_state_request(XClientMessageEvent *e)
{
    struct frame *f = frame_of(e->window);
    Atom list[18];
    unsigned n;
    if (!f)
        return;
    n = wm_read_state(e->window, list, 16);
    for (int k = 1; k <= 2; k++) {
        Atom a = (Atom)e->data.l[k];
        unsigned i;
        if (!a)
            continue;
        for (i = 0; i < n && list[i] != a; i++) ;
        if (i < n && (e->data.l[0] == 0 || e->data.l[0] == 2)) {
            memmove(list + i, list + i + 1, (n - i - 1) * sizeof(Atom));
            n--;
        } else if (i == n && (e->data.l[0] == 1 || e->data.l[0] == 2)) {
            list[n++] = a;
        }
    }
    XChangeProperty(ctl, e->window, a_wm_state, XA_ATOM, 32, PropModeReplace, (unsigned char *)list, (int)n);
    wm_apply_state(f);
}

static int wm_event(XEvent *ev)
{
    struct frame *f;
    switch (ev->type) {
    case MapRequest:
        if (!wm_on)
            XMapWindow(ctl, ev->xmaprequest.window);
        else if ((f = frame_of(ev->xmaprequest.window))) {
            XMapWindow(ctl, f->client);
            XMapWindow(ctl, f->frame);
        } else
            wm_manage(ev->xmaprequest.window);
        return 1;
    case ConfigureRequest: {
        XConfigureRequestEvent *e = &ev->xconfigurerequest;
        f = wm_on ? frame_of(e->window) : NULL;
        if (!f) {
            XWindowChanges c = { e->x, e->y, e->width, e->height, e->border_width, e->above, e->detail };
            XConfigureWindow(ctl, e->window, (unsigned)e->value_mask, &c);
        } else {
            Window r;
            int fx, fy, cx, cy;
            unsigned fw, fh, cw, ch, b, d;
            if (!XGetGeometry(ctl, f->frame, &r, &fx, &fy, &fw, &fh, &b, &d) ||
                !XGetGeometry(ctl, f->client, &r, &cx, &cy, &cw, &ch, &b, &d))
                return 1;
            if (e->value_mask & CWX) fx = e->x;
            if (e->value_mask & CWY) fy = e->y;
            if ((e->value_mask & CWWidth) && e->width > 0) cw = (unsigned)e->width;
            if ((e->value_mask & CWHeight) && e->height > 0) ch = (unsigned)e->height;
            if (f->full || f->max)
                wm_synth(f);
            else
                wm_layout(f, fx, fy, cw, ch);
            if (e->value_mask & CWStackMode) {
                if (e->detail == Above) XRaiseWindow(ctl, f->frame);
                else if (e->detail == Below) XLowerWindow(ctl, f->frame);
            }
        }
        return 1;
    }
    case UnmapNotify:
        if ((f = frame_of(ev->xunmap.window)) && ev->xunmap.event == f->frame) {
            wm_unmanage(f, 0);
            return 1;
        }
        return 0;
    case DestroyNotify:
        if ((f = frame_of(ev->xdestroywindow.window))) {
            wm_unmanage(f, 1);
            return 1;
        }
        return 0;
    case ClientMessage:
        if (ev->xclient.message_type == a_wm_state && wm_on) {
            wm_state_request(&ev->xclient);
            return 1;
        }
        if (ev->xclient.message_type == a_wm_change_state && ev->xclient.data.l[0] == IconicState &&
            wm_on && (f = frame_of(ev->xclient.window))) {
            Atom list[17];
            unsigned n = wm_read_state(f->client, list, 16), i;
            for (i = 0; i < n && list[i] != a_hidden; i++) ;
            if (i == n)
                list[n++] = a_hidden;
            XChangeProperty(ctl, f->client, a_wm_state, XA_ATOM, 32, PropModeReplace, (unsigned char *)list, (int)n);
            wm_apply_state(f);
            return 1;
        }
        return 0;
    default:
        return 0;
    }
}

static void key(unsigned k, int press)
{
    k %= 12;
    if (!kc[k])
        return;
    XTestFakeKeyEvent(ctl, kc[k], press ? True : False, 0);
    key_down[k] = (char)(press != 0);
    keys_since_seed++;
    keys_total++;
    keys_unpumped++;
}

static void combo(unsigned k)
{
    key(0, 1); key(1, 1); key(k, 1);
    key(k, 0); key(1, 0); key(0, 0);
}

static void env_reset(void)
{
    for (int i = 0; i < 5; i++)
        unlink(clip_files[i]);
    for (unsigned k = 0; k < 12; k++)
        if (key_down[k]) { XTestFakeKeyEvent(ctl, kc[k], False, 0); key_down[k] = 0; }
    for (unsigned b = 1; b < 6; b++)
        if (btn_down[b]) { XTestFakeButtonEvent(ctl, b, False, 0); btn_down[b] = 0; }
    for (int i = 0; i < 64; i++)
        if (fr[i].used) { XDestroyWindow(ctl, fr[i].frame); fr[i].used = 0; }
    wm_on = wm_mode;
    wm_cascade = 0;
    if (saver_win) { XDestroyWindow(ctl, saver_win); saver_win = 0; }
    n_embedded = 0;
    tray_icon = 24;
    XMoveWindow(ctl, tray_win, root_w - 320, root_h - 44);
    tray_start(0);
    XDeleteProperty(ctl, root, a_workarea);
    XDeleteProperty(ctl, root, a_curdesk);
    XSetInputFocus(ctl, PointerRoot, RevertToPointerRoot, CurrentTime);
    XTestFakeMotionEvent(ctl, 0, root_w - 20, root_h / 2, 0);
    XSync(ctl, True);
    keys_since_seed = 0;
    keys_total = 0;
    keys_unpumped = 0;
    autoack = 0;
    memset(acks, 0, sizeof acks);
    clip_expected = clip_hash();
}

static int send_acks(void)
{
    int n = 0;
    for (int i = 0; i < 16; i++) {
        if (!acks[i].used)
            continue;
        struct msg_hdr h = { MSG_CONFIGURE, acks[i].window, 20 };
        acks[i].used = 0;
        u22_vin_inject(&h, sizeof h);
        u22_vin_inject(acks[i].body, 20);
        n++;
    }
    if (n)
        u22g_messages();
    return n;
}

static void pump(void)
{
    Display *d = u22g_display();
    for (int round = 0; round < (real_wm ? 12 : 8); round++) {
        XSync(ctl, False);
        XSync(d, False);
        u22_check_fatal();
        int n = u22g_events(4000);
        int t = tray_process();
        int a = autoack ? send_acks() : 0;
        u22g_flush();
        if (real_wm)
            usleep(40000);
        else if (!n && !t && !a)
            break;
    }
    keys_unpumped = 0;
}

static unsigned rd16(const uint8_t *p, unsigned len, unsigned off)
{
    unsigned v = 0;
    if (off < len) v = p[off];
    if (off + 1 < len) v |= (unsigned)p[off + 1] << 8;
    return v;
}
static unsigned rd8(const uint8_t *p, unsigned len, unsigned off) { return off < len ? p[off] : 0; }

static void do_op(unsigned type, const uint8_t *p, unsigned len)
{
    Window w;
    int x, y, mapped, docked;
    unsigned ww, hh;

    /* moving, reparenting or (un)mapping the daemon's windows from outside is only what a
     * window manager does; without the window-manager model these records do nothing */
    if (!wm_mode && (type == R_ENV_CONFIGURE || type == R_ENV_SYNTH_CONFIGURE ||
                     type == R_ENV_REPARENT || type == R_ENV_MAPSTATE))
        return;
    switch (type) {
    case R_PUMP:
        pump();
        return;
    case R_MOTION:
        XTestFakeMotionEvent(ctl, 0, (int)(rd16(p, len, 0) % (unsigned)root_w), (int)(rd16(p, len, 2) % (unsigned)root_h), 0);
        break;
    case R_MOTION_WIN:
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked)) {
            int tx = x + (int)(rd8(p, len, 1) % (ww ? ww : 1));
            int ty = y + (int)(rd8(p, len, 2) % (hh ? hh : 1));
            if (tx < 0) tx = 0;
            if (ty < 0) ty = 0;
            if (tx >= root_w) tx = root_w - 1;
            if (ty >= root_h) ty = root_h - 1;
            XTestFakeMotionEvent(ctl, 0, tx, ty, 0);
        }
        break;
    case R_BUTTON: {
        unsigned b = 1 + rd8(p, len, 0) % 5;
        int press = rd8(p, len, 1) & 1;
        XTestFakeButtonEvent(ctl, b, press ? True : False, 0);
        btn_down[b] = (char)press;
        break;
    }
    case R_KEY:
        key(rd8(p, len, 0), rd8(p, len, 1) & 1);
        break;
    case R_COPY:
        combo(4);
        break;
    case R_PASTE:
        combo(5);
        break;
    case R_ENV_CONFIGURE:
        /* the user moves or resizes a framed window with the window manager */
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked)) {
            struct frame *f = frame_of(w);
            if (f && !f->full && !f->max)
                wm_layout(f, (int16_t)rd16(p, len, 1) % 4000, (int16_t)rd16(p, len, 3) % 3000,
                          1 + rd16(p, len, 5) % (2 * (unsigned)root_w), 1 + rd16(p, len, 7) % (2 * (unsigned)root_h));
        }
        break;
    case R_ENV_SYNTH_CONFIGURE:
        /* the window manager maps a window the qube has unmapped, or repeats its notify */
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked) && !docked) {
            struct frame *f = frame_of(w);
            if (f)
                wm_synth(f);
            else if (wm_on)
                wm_manage(w);
        }
        break;
    case R_ENV_REPARENT:
        /* window manager restart, exit or start */
        switch (rd8(p, len, 1) % 3) {
        case 0: wm_unmanage_all(); XSync(ctl, False); wm_on = 1; wm_manage_all(); break;
        case 1: wm_unmanage_all(); wm_on = 0; break;
        default: wm_on = 1; wm_manage_all(); break;
        }
        break;
    case R_ENV_WM_STATE:
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked)) {
            unsigned bits = rd8(p, len, 1);
            Atom list[5];
            int n = 0;
            if (bits & 1) list[n++] = a_fs;
            if (bits & 2) list[n++] = a_da;
            if (bits & 4) list[n++] = a_hidden;
            if (bits & 8) list[n++] = a_mv;
            if (bits & 16) list[n++] = a_mh;
            if (bits & 128)
                XDeleteProperty(ctl, w, a_wm_state);
            else
                XChangeProperty(ctl, w, a_wm_state, XA_ATOM, 32, PropModeReplace, (unsigned char *)list, n);
            if (wm_mode && frame_of(w))
                wm_apply_state(frame_of(w));
        }
        break;
    case R_ENV_CLOSE:
    case R_ENV_PING:
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked)) {
            XEvent ev;
            memset(&ev, 0, sizeof ev);
            ev.xclient.type = ClientMessage;
            ev.xclient.window = w;
            ev.xclient.message_type = a_wm_protocols;
            ev.xclient.format = 32;
            ev.xclient.data.l[0] = (long)(type == R_ENV_CLOSE ? a_wm_delete : a_wm_ping);
            ev.xclient.data.l[1] = CurrentTime;
            ev.xclient.data.l[2] = (long)w;
            XSendEvent(ctl, w, False, NoEventMask, &ev);
        }
        break;
    case R_ENV_MAPSTATE:
        /* workspace switch: the window manager hides or shows the frame */
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked)) {
            struct frame *f = frame_of(w);
            if (f) {
                if (rd8(p, len, 1) & 1) XMapWindow(ctl, f->frame); else XUnmapWindow(ctl, f->frame);
            }
        }
        break;
    case R_ENV_FOCUS:
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked))
            XSetInputFocus(ctl, w, RevertToPointerRoot, CurrentTime);
        break;
    case R_ENV_STACK:
        if (pick(rd8(p, len, 0), &w, &x, &y, &ww, &hh, &mapped, &docked)) {
            struct frame *f = frame_of(w);
            Window t = f ? f->frame : w;
            if (rd8(p, len, 1) & 1) XRaiseWindow(ctl, t); else XLowerWindow(ctl, t);
        }
        break;
    case R_ENV_WORKAREA: {
        static const long areas[4][8] = {
            {0, 0, 1920, 1080, 0, 0, 0, 0}, {0, 32, 1920, 1048, 0, 0, 0, 0},
            {0, 0, 1920, 1080, 40, 40, 1000, 800}, {100, 100, 50, 50, 0, 0, 0, 0} };
        unsigned v = rd8(p, len, 0) % 5;
        if (v == 0) {
            XDeleteProperty(ctl, root, a_workarea);
            XDeleteProperty(ctl, root, a_curdesk);
        } else {
            long desk = (v == 3) ? 1 : 0;
            XChangeProperty(ctl, root, a_workarea, XA_CARDINAL, 32, PropModeReplace,
                            (const unsigned char *)areas[v - 1], v == 3 ? 8 : 4);
            XChangeProperty(ctl, root, a_curdesk, XA_CARDINAL, 32, PropModeReplace,
                            (const unsigned char *)&desk, 1);
        }
        break;
    }
    case R_ENV_SCREENSAVER:
        if ((rd8(p, len, 0) & 1) && !saver_win) {
            XSetWindowAttributes at;
            XClassHint ch = { (char *)"xscreensaver", (char *)"XScreenSaver" };
            at.override_redirect = True;
            saver_win = XCreateWindow(ctl, root, 0, 0, (unsigned)root_w, (unsigned)root_h, 0, CopyFromParent,
                                      InputOutput, CopyFromParent, CWOverrideRedirect, &at);
            XSetClassHint(ctl, saver_win, &ch);
            XMapRaised(ctl, saver_win);
        } else if (!(rd8(p, len, 0) & 1) && saver_win) {
            XDestroyWindow(ctl, saver_win);
            saver_win = 0;
        }
        break;
    case R_TRAY:
        switch (rd8(p, len, 0) % 5) {
        case 0: tray_die(); break;
        case 1: if (!tray_alive) tray_start(1); break;
        case 2:
            tray_icon = 16 + (int)(rd8(p, len, 1) % 49);
            for (int i = 0; i < n_embedded; i++)
                XResizeWindow(ctl, embedded[i], (unsigned)tray_icon, (unsigned)tray_icon);
            break;
        case 3: XMoveWindow(ctl, tray_win, (int)(rd8(p, len, 1) * 6 % (unsigned)root_w), root_h - 44); break;
        default: if (rd8(p, len, 1) & 1) XMapWindow(ctl, tray_win); else XUnmapWindow(ctl, tray_win); break;
        }
        break;
    case R_CLIP_SEED:
        clip_seed(rd8(p, len, 0), rd16(p, len, 1));
        break;
    case R_TIME:
        u22_time_advance(rd16(p, len, 0));
        break;
    case R_AGENT:
        u22_agent_stall(rd8(p, len, 0) & 1);
        autoack = (rd8(p, len, 0) >> 1) & 1;
        break;
    case R_RELOAD:
        u22g_reload();
        break;
    default:
        return;
    }
    XSync(ctl, False);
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
    u22_input_begin(stream, slen, rec_end, nv);
    if (sigsetjmp(u22_top, 0) == 0) {
        int k = 0;
        u22_in_target = 1;
        u22_vin_limit_record(0);
        u22g_handshake();
        for (int i = 0; i < n; i++) {
            if (recs[i].type == R_VCHAN) {
                u22_vin_limit_record(k++);
                u22g_messages();
            } else {
                do_op(recs[i].type, recs[i].p, recs[i].len);
            }
            u22_check_fatal();
        }
        u22_vin_limit_all();
        u22g_messages();
        pump();
        normal_end = 1;
    }
    u22_in_target = 0;
    if (!keys_since_seed && clip_hash() != clip_expected) {
        u22_diag("U22-CLIPBOARD-UNSOLICITED: global clipboard files changed with no key press since the last clipboard state\n");
        abort();
    }
    u22g_reset();
    u22_input_end(normal_end);
    env_reset();
    return 0;
}

int LLVMFuzzerInitialize(int *argc, char ***argv)
{
    static char *dargv[40];
    static char extra[512];
    int n = 0, ev, er, maj, min;
    const char *s;
    (void)argc; (void)argv;

    u22_rt_init();
    dargv[n++] = (char *)"qubes-guid";
    dargv[n++] = (char *)"-N"; dargv[n++] = (char *)"fuzzvm";
    dargv[n++] = (char *)"-c"; dargv[n++] = (char *)"0xcc0000";
    dargv[n++] = (char *)"-i"; dargv[n++] = (char *)((s = getenv("U22_ICON")) ? s : "/work/icon.png");
    dargv[n++] = (char *)"-l"; dargv[n++] = (char *)"1";
    dargv[n++] = (char *)"-d"; dargv[n++] = (char *)"7";
    if ((s = getenv("U22_GUID_ARGS"))) {
        snprintf(extra, sizeof extra, "%s", s);
        for (char *t = strtok(extra, " "); t && n < 38; t = strtok(NULL, " "))
            dargv[n++] = t;
    } else {
        dargv[n++] = (char *)"-q";
    }
    dargv[n] = NULL;
    is_main_build = getenv("U22_BUILD") && !strcmp(getenv("U22_BUILD"), "main");
    wm_mode = getenv("U22_WM") != NULL;
    real_wm = getenv("U22_REALWM") != NULL;
    u22_out_hook = out_hook;
    u22g_init(n, dargv, getenv("U22_GUIVM") == NULL);

    ctl = XOpenDisplay(NULL);
    if (!ctl || !XTestQueryExtension(ctl, &ev, &er, &maj, &min)) {
        fprintf(stderr, "u22: no control connection / XTEST\n");
        _exit(91);
    }
    root = DefaultRootWindow(ctl);
    root_w = DisplayWidth(ctl, DefaultScreen(ctl));
    root_h = DisplayHeight(ctl, DefaultScreen(ctl));
    a_tray_sel = XInternAtom(ctl, "_NET_SYSTEM_TRAY_S0", False);
    a_tray_opcode = XInternAtom(ctl, "_NET_SYSTEM_TRAY_OPCODE", False);
    a_xembed = XInternAtom(ctl, "_XEMBED", False);
    a_manager = XInternAtom(ctl, "MANAGER", False);
    a_wm_state = XInternAtom(ctl, "_NET_WM_STATE", False);
    a_fs = XInternAtom(ctl, "_NET_WM_STATE_FULLSCREEN", False);
    a_da = XInternAtom(ctl, "_NET_WM_STATE_DEMANDS_ATTENTION", False);
    a_hidden = XInternAtom(ctl, "_NET_WM_STATE_HIDDEN", False);
    a_mv = XInternAtom(ctl, "_NET_WM_STATE_MAXIMIZED_VERT", False);
    a_mh = XInternAtom(ctl, "_NET_WM_STATE_MAXIMIZED_HORZ", False);
    a_frame_ext = XInternAtom(ctl, "_NET_FRAME_EXTENTS", False);
    a_workarea = XInternAtom(ctl, "_NET_WORKAREA", False);
    a_curdesk = XInternAtom(ctl, "_NET_CURRENT_DESKTOP", False);
    a_wm_protocols = XInternAtom(ctl, "WM_PROTOCOLS", False);
    a_wm_delete = XInternAtom(ctl, "WM_DELETE_WINDOW", False);
    a_wm_ping = XInternAtom(ctl, "_NET_WM_PING", False);
    a_u22 = XInternAtom(ctl, "_U22_TIME", False);
    a_wm_change_state = XInternAtom(ctl, "WM_CHANGE_STATE", False);
    if (wm_mode)
        XSelectInput(ctl, root, SubstructureRedirectMask | SubstructureNotifyMask);
    {
        XSetWindowAttributes at;
        at.override_redirect = True;
        at.event_mask = PropertyChangeMask;
        tray_win = XCreateWindow(ctl, root, root_w - 320, root_h - 44, 300, 40, 0, CopyFromParent,
                                 InputOutput, CopyFromParent, CWOverrideRedirect | CWEventMask, &at);
    }
    for (int i = 0; i < 12; i++)
        kc[i] = XKeysymToKeycode(ctl, keysyms[i]);
    env_reset();
    return 0;
}
