/*
 * Checks for gui-daemon/xside.c against a real X server (Xvfb). The test
 * includes the real xside.c and lets it handle real X events. It replaces
 * only libvchan: whatever the daemon sends to the qube is captured here.
 *
 * - A client that takes the keyboard grab while the qube's window gets the
 *   focus must not see the keys that are held down.
 * - The same holds for a FocusIn that is handled after the focus left, in the
 *   default queue and in the events_max_delay queue, for a FocusOut(NotifyGrab)
 *   that waits in that queue, for a grab that starts while the FocusIn is
 *   still unread and the focus stays in the qube's window, and for
 *   XEMBED_FOCUS_IN.
 * - A window that really has the focus, with no grab, still gets the keys.
 * - Override-redirect windows have to be checked again when the work area
 *   shrinks, the same way MSG_CONFIGURE checks them.
 */
#include <stdio.h>
#include <string.h>
#include <X11/extensions/XTest.h>
#include <X11/keysym.h>

#define main xside_main
#include XSIDE_SOURCE
#undef main

static int failures;

#define CHECK(cond, what) do {                                          \
    int ok_ = !!(cond);                                                 \
    printf("%s: %s\n", ok_ ? "ok" : "FAIL", what);                      \
    if (!ok_)                                                           \
        failures++;                                                     \
} while (0)

/* what the daemon wrote to the qube */
static unsigned char sent[8192];
static size_t sent_len;

int libvchan_write(libvchan_t *c, const void *d, size_t s) {
    (void)c;
    if (sent_len + s > sizeof(sent))
        abort();
    memcpy(sent + sent_len, d, s);
    sent_len += s;
    return s;
}
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 1 << 16; }
int libvchan_is_open(libvchan_t *c) { (void)c; return VCHAN_CONNECTED; }
void libvchan_close(libvchan_t *c) { (void)c; abort(); }
libvchan_t *libvchan_client_init(int domain, int port) {
    (void)domain; (void)port;
    abort();
}
int libvchan_data_ready(libvchan_t *c) { (void)c; abort(); }
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    abort();
}
int libvchan_wait(libvchan_t *c) { (void)c; abort(); }
EVTCHN libvchan_fd_for_select(libvchan_t *c) { (void)c; abort(); }
enum QubeNameValidationError
qubes_pure_is_valid_qube_name(const struct QubesSlice untrusted_str) {
    (void)untrusted_str;
    abort();
}

/* The newest keymap that the daemon sent, or NULL when there is none. */
static const char *last_keymap(void) {
    size_t pos = 0;
    const char *found = NULL;

    while (pos + sizeof(struct msg_hdr) <= sent_len) {
        struct msg_hdr hdr;

        memcpy(&hdr, sent + pos, sizeof(hdr));
        if (hdr.type == MSG_KEYMAP_NOTIFY)
            found = (const char *)sent + pos + sizeof(hdr);
        pos += sizeof(hdr) + hdr.untrusted_len;
    }
    return found;
}

static bool key_down(const char *keymap, KeyCode key) {
    return keymap && (keymap[key / 8] & (1 << (key % 8)));
}

/* Feed the daemon every X event that is waiting for it. */
static void handle_events(Ghandles *g) {
    XSync(g->display, False);
    while (XPending(g->display))
        process_xevent(g);
}

/* Let the events_max_delay queue release everything it holds. */
static void release_delayed_events(Ghandles *g) {
    struct ebuf_entry *entry;

    TAILQ_FOREACH(entry, &g->ebuf_head, entries)
        entry->time = 0;
    ebuf_release_xevents(g);
}

static void move_focus(Display *wm, Window win) {
    XSetInputFocus(wm, win, RevertToParent, CurrentTime);
    XSync(wm, False);
}

/* The state in which every check starts: the focus is outside of the qube,
 * no key is held and the daemon has sent nothing. */
static void start_check(Ghandles *g, Display *wm, Window locker_win) {
    move_focus(wm, locker_win);
    handle_events(g);
    if (g->ebuf_max_delay)
        release_delayed_events(g);
    memset(g->pressed_keys, 0, sizeof(g->pressed_keys));
    sent_len = 0;
}

static void press(Display *kbd, KeyCode key, Bool down) {
    XTestFakeKeyEvent(kbd, key, down, 0);
    XSync(kbd, False);
}

static void check_keymap_during_grab(Ghandles *g, Display *locker,
        Display *wm, Display *kbd, Window guid_win, Window locker_win) {
    KeyCode key = XKeysymToKeycode(kbd, XK_j);

    /* the screen locker has the focus and takes the keyboard */
    start_check(g, wm, locker_win);
    CHECK(XGrabKeyboard(locker, locker_win, False, GrabModeAsync,
                GrabModeAsync, CurrentTime) == GrabSuccess,
            "the other client holds the keyboard grab");
    /* the user types a password character */
    press(kbd, key, True);
    /* and the focus moves to the qube's window */
    move_focus(wm, guid_win);
    handle_events(g);
    CHECK(g->keyboard_grabbed_by_other,
            "the daemon noticed that another client has the grab");
    CHECK(!key_down(last_keymap(), key),
            "grab: the key held down is not sent to the qube");
    CHECK(!key_down(g->pressed_keys, key),
            "grab: the key held down is not remembered as sent");
    XUngrabKeyboard(locker, CurrentTime);
    XSync(locker, False);
    handle_events(g);
    press(kbd, key, False);
}

static void check_keymap_on_normal_focus(Ghandles *g, Display *wm,
        Display *kbd, Window guid_win, Window locker_win) {
    KeyCode key = XKeysymToKeycode(kbd, XK_k);

    start_check(g, wm, locker_win);
    press(kbd, key, True);
    move_focus(wm, guid_win);
    handle_events(g);
    CHECK(!g->keyboard_grabbed_by_other,
            "no grab: the daemon sees no other grab");
    CHECK(key_down(last_keymap(), key),
            "no grab: the key held down is sent to the focused qube");
    press(kbd, key, False);
}

/* The focus enters the qube's window and a client grabs the keyboard before
 * the daemon reads the FocusIn. The focus stays in the qube's window, so only
 * the FocusOut(NotifyGrab) behind the FocusIn tells about the grab. */
static void check_grab_behind_focus_in(Ghandles *g, Display *locker,
        Display *wm, Display *kbd, Window guid_win, Window locker_win) {
    KeyCode key = XKeysymToKeycode(kbd, XK_o);

    start_check(g, wm, locker_win);
    press(kbd, key, True);
    move_focus(wm, guid_win);
    CHECK(XGrabKeyboard(locker, locker_win, False, GrabModeAsync,
                GrabModeAsync, CurrentTime) == GrabSuccess,
            "queued grab: the other client takes the grab");
    handle_events(g);
    CHECK(g->keyboard_grabbed_by_other,
            "queued grab: the daemon noticed the grab");
    CHECK(!key_down(last_keymap(), key),
            "queued grab: the key held down is not sent to the qube");
    CHECK(!key_down(g->pressed_keys, key),
            "queued grab: the key held down is not remembered as sent");
    XUngrabKeyboard(locker, CurrentTime);
    XSync(locker, False);
    handle_events(g);
    CHECK(!g->keyboard_grabbed_by_other,
            "queued grab: the daemon sees the end of the grab");
    press(kbd, key, False);
}

/* The focus enters the qube's window and leaves it again before the daemon
 * reads the FocusIn. Its keymap must not tell what is typed elsewhere. */
static void check_stale_focus_in(Ghandles *g, Display *wm, Display *kbd,
        Window guid_win, Window locker_win, const char *queue) {
    KeyCode key = XKeysymToKeycode(kbd, XK_l);
    char what[96];

    start_check(g, wm, locker_win);
    press(kbd, key, True);
    move_focus(wm, guid_win);
    move_focus(wm, locker_win);
    handle_events(g);
    if (g->ebuf_max_delay)
        release_delayed_events(g);
    snprintf(what, sizeof(what),
            "%s: a FocusIn handled after the focus left sends no held key",
            queue);
    CHECK(!key_down(last_keymap(), key), what);
    press(kbd, key, False);
}

/* The same with a genuine focus: the delay must not break the keymap. */
static void check_delayed_focus_in(Ghandles *g, Display *wm, Display *kbd,
        Window guid_win, Window locker_win) {
    KeyCode key = XKeysymToKeycode(kbd, XK_m);

    start_check(g, wm, locker_win);
    press(kbd, key, True);
    move_focus(wm, guid_win);
    handle_events(g);
    release_delayed_events(g);
    CHECK(key_down(last_keymap(), key),
            "delayed queue: the focused qube still gets the held key");
    press(kbd, key, False);
}

/* A grab starts while the qube has the focus. Its FocusOut(NotifyGrab) may
 * wait in the delay queue, but the daemon has to know the grab at once. */
static void check_delayed_grab(Ghandles *g, Display *locker, Display *wm,
        Window guid_win, Window locker_win) {
    start_check(g, wm, locker_win);
    move_focus(wm, guid_win);
    handle_events(g);
    release_delayed_events(g);
    CHECK(XGrabKeyboard(locker, locker_win, False, GrabModeAsync,
                GrabModeAsync, CurrentTime) == GrabSuccess,
            "delayed queue: the other client takes the grab");
    handle_events(g);
    CHECK(TAILQ_FIRST(&g->ebuf_head) != NULL,
            "delayed queue: the FocusOut of the grab is still queued");
    CHECK(g->keyboard_grabbed_by_other,
            "delayed queue: the daemon knows the grab before the event is due");
    XUngrabKeyboard(locker, CurrentTime);
    XSync(locker, False);
    handle_events(g);
    release_delayed_events(g);
}

static void xembed_focus_in(Ghandles *g, Window win) {
    XClientMessageEvent ev = { .type = ClientMessage, .window = win,
        .message_type = g->xembed_message, .format = 32 };

    ev.data.l[1] = XEMBED_FOCUS_IN;
    process_xevent_xembed(g, &ev);
}

static void check_xembed_focus_in(Ghandles *g, Display *locker, Display *wm,
        Display *kbd, Window guid_win, Window locker_win) {
    KeyCode key = XKeysymToKeycode(kbd, XK_n);
    struct windowdata *vm_window = list_lookup(g->wid2windowdata, guid_win)->data;

    /* a window that is not docked has no business with this message */
    start_check(g, wm, locker_win);
    move_focus(wm, guid_win);
    handle_events(g);
    press(kbd, key, True);
    sent_len = 0;
    vm_window->is_docked = 0;
    xembed_focus_in(g, guid_win);
    CHECK(!key_down(last_keymap(), key),
            "XEMBED_FOCUS_IN, window not docked: no held key is sent");

    /* a docked window with the focus still gets the keys */
    vm_window->is_docked = 2;
    xembed_focus_in(g, guid_win);
    CHECK(key_down(last_keymap(), key),
            "XEMBED_FOCUS_IN, docked window: the held key is sent");

    /* ... unless another client holds the grab */
    memset(g->pressed_keys, 0, sizeof(g->pressed_keys));
    sent_len = 0;
    CHECK(XGrabKeyboard(locker, locker_win, False, GrabModeAsync,
                GrabModeAsync, CurrentTime) == GrabSuccess,
            "XEMBED_FOCUS_IN: the other client takes the grab");
    handle_events(g);
    xembed_focus_in(g, guid_win);
    CHECK(!key_down(last_keymap(), key),
            "XEMBED_FOCUS_IN, grab: no held key is sent");
    XUngrabKeyboard(locker, CurrentTime);
    XSync(locker, False);
    handle_events(g);
    vm_window->is_docked = 0;
    press(kbd, key, False);
}

static struct windowdata *add_window(Ghandles *g, int x, int y, unsigned w,
        unsigned h, XID remote_id) {
    XSetWindowAttributes attr = { .override_redirect = True };
    struct windowdata *vm_window = calloc(1, sizeof(*vm_window));

    vm_window->local_winid = XCreateWindow(g->display, g->root_win, x, y, w,
            h, 0, CopyFromParent, InputOutput, CopyFromParent,
            CWOverrideRedirect, &attr);
    vm_window->remote_winid = remote_id;
    vm_window->x = x;
    vm_window->y = y;
    vm_window->width = w;
    vm_window->height = h;
    vm_window->override_redirect = 1;
    vm_window->is_mapped = 1;
    XMapWindow(g->display, vm_window->local_winid);
    list_insert(g->wid2windowdata, vm_window->local_winid, vm_window);
    return vm_window;
}

static void set_work_area(Ghandles *g, unsigned long w, unsigned long h) {
    unsigned long desktop = 0, area[4] = { 0, 0, w, h };

    XChangeProperty(g->display, g->root_win, g->net_current_desktop,
            XA_CARDINAL, 32, PropModeReplace, (unsigned char *)&desktop, 1);
    XChangeProperty(g->display, g->root_win, g->wm_workarea, XA_CARDINAL, 32,
            PropModeReplace, (unsigned char *)area, 4);
    XSync(g->display, False);
}

static void check_work_area_shrink(Ghandles *g) {
    struct windowdata *big, *menu;
    XWindowAttributes attr;
    XPropertyEvent ev = { .type = PropertyNotify, .window = g->root_win,
        .state = PropertyNewValue };

    g->override_redirect_protection = 1;
    set_work_area(g, 1600, 900);
    process_xevent_propertynotify(g, &ev);
    big = add_window(g, 0, 0, 1500, 850, 0x101);
    menu = add_window(g, 1100, 100, 400, 300, 0x102);
    CHECK(g->work_width == 1600 && g->work_height == 900,
            "work area is 1600x900 at first");

    /* the screen gets smaller, for example a monitor is unplugged */
    set_work_area(g, 1280, 720);
    process_xevent_propertynotify(g, &ev);
    CHECK(g->work_width == 1280 && g->work_height == 720,
            "work area shrinks to 1280x720");

    CHECK(!big->override_redirect,
            "window over 90% of the work area loses override-redirect");
    XGetWindowAttributes(g->display, big->local_winid, &attr);
    CHECK(!attr.override_redirect,
            "... and the X window agrees");
    CHECK(menu->override_redirect && menu->x + (int)menu->width <= 1280,
            "smaller window stays override-redirect but fits the work area");
    XGetWindowAttributes(g->display, menu->local_winid, &attr);
    CHECK(attr.x + attr.width <= 1280, "... and the X window agrees");
}

int main(void) {
    Ghandles g;
    Display *locker, *wm, *kbd;
    Window guid_win, locker_win;

    memset(&g, 0, sizeof(g));
    g.display = XOpenDisplay(NULL);
    locker = XOpenDisplay(NULL);
    wm = XOpenDisplay(NULL);
    kbd = XOpenDisplay(NULL);
    if (!g.display || !locker || !wm || !kbd) {
        fprintf(stderr, "no X display, run this under xvfb-run\n");
        return 2;
    }
    g.screen = DefaultScreen(g.display);
    g.root_win = RootWindow(g.display, g.screen);
    g.root_width = DisplayWidth(g.display, g.screen);
    g.root_height = DisplayHeight(g.display, g.screen);
    strcpy(g.vmname, "test-qube");
    g.vchan = (libvchan_t *)&g;     /* only handed to the stand-ins above */
    g.wid2windowdata = list_new();
    TAILQ_INIT(&g.ebuf_head);
    double_buffer_init();
    intern_global_atoms(&g);

    guid_win = XCreateSimpleWindow(g.display, g.root_win, 0, 0, 200, 200, 0,
            0, 0);
    XSelectInput(g.display, guid_win, FocusChangeMask);
    XMapWindow(g.display, guid_win);
    locker_win = XCreateSimpleWindow(locker, DefaultRootWindow(locker), 300,
            0, 200, 200, 0, 0, 0);
    XMapWindow(locker, locker_win);
    XSync(g.display, False);
    XSync(locker, False);
    {
        struct windowdata *w = calloc(1, sizeof(*w));

        w->local_winid = guid_win;
        w->remote_winid = 0x100;
        w->is_mapped = 1;
        list_insert(g.wid2windowdata, guid_win, w);
    }

    check_keymap_on_normal_focus(&g, wm, kbd, guid_win, locker_win);
    check_keymap_during_grab(&g, locker, wm, kbd, guid_win, locker_win);
    check_grab_behind_focus_in(&g, locker, wm, kbd, guid_win, locker_win);
    check_stale_focus_in(&g, wm, kbd, guid_win, locker_win, "default queue");
    check_xembed_focus_in(&g, locker, wm, kbd, guid_win, locker_win);
    g.ebuf_max_delay = 60000;
    check_stale_focus_in(&g, wm, kbd, guid_win, locker_win, "delayed queue");
    check_delayed_focus_in(&g, wm, kbd, guid_win, locker_win);
    check_delayed_grab(&g, locker, wm, guid_win, locker_win);
    g.ebuf_max_delay = 0;
    check_work_area_shrink(&g);

    printf("%s\n", failures ? "xside checks FAILED" : "xside checks passed");
    return failures != 0;
}
