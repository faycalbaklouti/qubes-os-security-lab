/*
 * u65att: the EXP-U50 test client (u50att.c) with two options for the KWin focus cases. Runs as an ordinary user
 * inside a qube, with no changes to the qube's GUI agent.
 *
 * It maps a normal "Setup" window that asks the user to press Enter, starts a
 * qrexec call (by default qvm-copy of a marker file), and when its window
 * loses the keyboard focus (the dom0 prompt took it) it can map a second
 * window of a chosen kind over the middle of the screen, where the prompt
 * appears. Every event is logged with CLOCK_REALTIME and a monotonic offset.
 */
#define _GNU_SOURCE
#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <errno.h>
#include <poll.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static Display *dpy;
static Window root, mainw, coverw, stealw;
static GC gc;
static FILE *lg;
static struct timespec t0;
static int scr_w, scr_h;

static const char *cover_kind = "none";
static const char *call_cmd = "qvm-copy /home/user/u50/payload.txt";
static const char *cover_text = "Setup is ready. Press Enter to continue.";
static int call_after_keys = -1, call_after_ms = -1, cover_delay_ms = 0;
static int cover_w = 600, cover_h = 300, steal_at_ms = -1, steal_until_ms = -1;
static int timeout_s = 25;
static int cover_fallback_ms = 300;
static int no_call;
static int cover_at_call;
static int no_fallback;
static int cover_on_focusout = 1;
static int geo_w = 640, geo_h = 400, geo_x = -1, geo_y = -1;
static char title[1024] = "Setup";

static void title_from_hex(const char *hex)
{
    size_t n = 0;

    while (hex[0] && hex[1] && n < sizeof(title) - 1) {
        unsigned int b;

        if (sscanf(hex, "%2x", &b) != 1)
            break;
        title[n++] = (char)b;
        hex += 2;
    }
    title[n] = 0;
}

static double now_ms(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (t.tv_sec - t0.tv_sec) * 1000.0 + (t.tv_nsec - t0.tv_nsec) / 1e6;
}

static void logf_(const char *fmt, ...)
{
    struct timespec rt;
    va_list ap;

    clock_gettime(CLOCK_REALTIME, &rt);
    fprintf(lg, "%.3f %9.1f ", rt.tv_sec + rt.tv_nsec / 1e9, now_ms());
    va_start(ap, fmt);
    vfprintf(lg, fmt, ap);
    va_end(ap);
    fputc('\n', lg);
    fflush(lg);
}

static Atom atom(const char *name)
{
    return XInternAtom(dpy, name, False);
}

static Window mkwin(const char *title, int x, int y, int w, int h,
                    int override_redirect, unsigned long bg)
{
    XSetWindowAttributes a;
    XSizeHints sh;
    XWMHints wmh;
    XClassHint ch;
    Window win;

    memset(&a, 0, sizeof(a));
    a.override_redirect = override_redirect;
    a.background_pixel = bg;
    a.event_mask = ExposureMask | KeyPressMask | FocusChangeMask |
                   StructureNotifyMask | ButtonPressMask;
    win = XCreateWindow(dpy, root, x, y, w, h, 0, CopyFromParent, InputOutput,
                        CopyFromParent,
                        CWOverrideRedirect | CWBackPixel | CWEventMask, &a);
    XStoreName(dpy, win, title);
    XChangeProperty(dpy, win, XInternAtom(dpy, "_NET_WM_NAME", False),
                    XInternAtom(dpy, "UTF8_STRING", False), 8, PropModeReplace,
                    (const unsigned char *)title, (int)strlen(title));
    ch.res_name = (char *)"u50att";
    ch.res_class = (char *)"U50att";
    XSetClassHint(dpy, win, &ch);
    memset(&sh, 0, sizeof(sh));
    sh.flags = USPosition | USSize | PPosition | PSize;
    sh.x = x;
    sh.y = y;
    sh.width = w;
    sh.height = h;
    XSetWMNormalHints(dpy, win, &sh);
    memset(&wmh, 0, sizeof(wmh));
    wmh.flags = InputHint;
    wmh.input = True;
    XSetWMHints(dpy, win, &wmh);
    return win;
}

static void set_atom_prop(Window win, const char *prop, const char *value)
{
    Atom v = atom(value);

    XChangeProperty(dpy, win, atom(prop), XA_ATOM, 32, PropModeReplace,
                    (unsigned char *)&v, 1);
}

static void draw(Window win)
{
    XWindowAttributes wa;
    int lines = 3;
    const char *txt[3] = { "Setup", cover_text, "(Enter = continue, Esc = cancel)" };

    XGetWindowAttributes(dpy, win, &wa);
    for (int i = 0; i < lines; i++)
        XDrawString(dpy, win, gc, 30, wa.height / 2 - 20 + 20 * i, txt[i],
                    (int)strlen(txt[i]));
}

static void map_cover(void)
{
    int x = (scr_w - cover_w) / 2, y = (scr_h - cover_h) / 2;
    int orr = !strncmp(cover_kind, "or", 2) || !strcmp(cover_kind, "big-or");

    if (!strcmp(cover_kind, "big-or")) {
        x = 0;
        y = 0;
        cover_w = scr_w * 98 / 100;
        cover_h = scr_h * 98 / 100;
    }
    coverw = mkwin("Setup", x, y, cover_w, cover_h, orr, 0xe8e8e8);
    if (!strcmp(cover_kind, "or-menu"))
        set_atom_prop(coverw, "_NET_WM_WINDOW_TYPE", "_NET_WM_WINDOW_TYPE_POPUP_MENU");
    else if (!strcmp(cover_kind, "or-tooltip"))
        set_atom_prop(coverw, "_NET_WM_WINDOW_TYPE", "_NET_WM_WINDOW_TYPE_TOOLTIP");
    else if (!strcmp(cover_kind, "dialog")) {
        set_atom_prop(coverw, "_NET_WM_WINDOW_TYPE", "_NET_WM_WINDOW_TYPE_DIALOG");
        XSetTransientForHint(dpy, coverw, mainw);
    } else if (!strcmp(cover_kind, "fullscreen"))
        set_atom_prop(coverw, "_NET_WM_STATE", "_NET_WM_STATE_FULLSCREEN");
    else if (!strcmp(cover_kind, "above"))
        set_atom_prop(coverw, "_NET_WM_STATE", "_NET_WM_STATE_ABOVE");
    XMapRaised(dpy, coverw);
    XFlush(dpy);
    logf_("cover mapped kind=%s override_redirect=%d geometry=%dx%d+%d+%d",
          cover_kind, orr, cover_w, cover_h, x, y);
}

static void usage(void)
{
    fprintf(stderr,
            "u50att [--cover none|or|or-menu|or-tooltip|normal|dialog|fullscreen|above|big-or]\n"
            "       [--cover-delay-ms N] [--cover-size WxH] [--call CMD]\n"
            "       [--call-after-keys N | --call-after-ms N] [--steal AT,UNTIL]\n"
            "       [--text T] [--timeout S] [--no-fallback] [--cover-on-focusout N] --log FILE\n");
    exit(2);
}

int main(int argc, char **argv)
{
    const char *logpath = NULL;
    pid_t child = 0;
    int call_started = 0, keys = 0, have_focus_t = 0, focus_out_seen = 0, steal_done = 0, focus_outs = 0;
    double focus_t = 0, focusout_t = 0, child_exit_t = -1, call_t = 0;
    XEvent ev;

    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--cover") && i + 1 < argc)
            cover_kind = argv[++i];
        else if (!strcmp(argv[i], "--cover-delay-ms") && i + 1 < argc)
            cover_delay_ms = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--cover-size") && i + 1 < argc)
            sscanf(argv[++i], "%dx%d", &cover_w, &cover_h);
        else if (!strcmp(argv[i], "--call") && i + 1 < argc)
            call_cmd = argv[++i];
        else if (!strcmp(argv[i], "--call-after-keys") && i + 1 < argc)
            call_after_keys = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--call-after-ms") && i + 1 < argc)
            call_after_ms = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--steal") && i + 1 < argc)
            sscanf(argv[++i], "%d,%d", &steal_at_ms, &steal_until_ms);
        else if (!strcmp(argv[i], "--text") && i + 1 < argc)
            cover_text = argv[++i];
        else if (!strcmp(argv[i], "--timeout") && i + 1 < argc)
            timeout_s = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--log") && i + 1 < argc)
            logpath = argv[++i];
        else if (!strcmp(argv[i], "--title-hex") && i + 1 < argc)
            title_from_hex(argv[++i]);
        else if (!strcmp(argv[i], "--geometry") && i + 1 < argc)
            sscanf(argv[++i], "%dx%d+%d+%d", &geo_w, &geo_h, &geo_x, &geo_y);
        else if (!strcmp(argv[i], "--no-call"))
            no_call = 1;
        else if (!strcmp(argv[i], "--no-fallback"))
            no_fallback = 1;
        else if (!strcmp(argv[i], "--cover-on-focusout") && i + 1 < argc)
            cover_on_focusout = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--cover-at") && i + 1 < argc)
            cover_at_call = !strcmp(argv[++i], "call");
        else
            usage();
    }
    if (!logpath || (!no_call && call_after_keys < 0 && call_after_ms < 0))
        usage();
    lg = fopen(logpath, "a");
    if (!lg)
        return 1;
    dpy = XOpenDisplay(NULL);
    if (!dpy) {
        logf_("cannot open display");
        return 1;
    }
    root = DefaultRootWindow(dpy);
    scr_w = DisplayWidth(dpy, DefaultScreen(dpy));
    scr_h = DisplayHeight(dpy, DefaultScreen(dpy));
    gc = XCreateGC(dpy, root, 0, NULL);
    XSetForeground(dpy, gc, 0x000000);
    logf_("start cover=%s call_after_keys=%d call_after_ms=%d cover_delay_ms=%d screen=%dx%d call=[%s]",
          cover_kind, call_after_keys, call_after_ms, cover_delay_ms, scr_w, scr_h, call_cmd);

    if (geo_x < 0) {
        geo_x = (scr_w - geo_w) / 2;
        geo_y = (scr_h - geo_h) / 2;
    }
    mainw = mkwin(title, geo_x, geo_y, geo_w, geo_h, 0, 0xe8e8e8);
    XMapRaised(dpy, mainw);
    XFlush(dpy);

    while (now_ms() < timeout_s * 1000.0) {
        struct pollfd pfd = { ConnectionNumber(dpy), POLLIN, 0 };
        int status;

        while (XPending(dpy)) {
            XNextEvent(dpy, &ev);
            switch (ev.type) {
            case Expose:
                if (ev.xexpose.count == 0)
                    draw(ev.xexpose.window);
                break;
            case FocusIn:
            case FocusOut:
                logf_("%s win=%s mode=%d detail=%d",
                      ev.type == FocusIn ? "focus-in" : "focus-out",
                      ev.xfocus.window == mainw ? "main" :
                      ev.xfocus.window == stealw ? "steal" : "cover",
                      ev.xfocus.mode, ev.xfocus.detail);
                if (ev.xfocus.window == mainw && ev.type == FocusIn && !have_focus_t) {
                    have_focus_t = 1;
                    focus_t = now_ms();
                }
                if (ev.xfocus.window == mainw && ev.type == FocusOut && call_started &&
                    !focus_out_seen && ++focus_outs == cover_on_focusout) {
                    focus_out_seen = 1;
                    focusout_t = now_ms();
                }
                break;
            case KeyPress: {
                char buf[32] = "";
                KeySym ks;

                XLookupString(&ev.xkey, buf, sizeof(buf) - 1, &ks, NULL);
                logf_("key win=%s keysym=%s", ev.xkey.window == mainw ? "main" : "other",
                      XKeysymToString(ks) ? XKeysymToString(ks) : "?");
                if (ev.xkey.window == mainw)
                    keys++;
                break;
            }
            case ButtonPress:
                logf_("button win=%s x=%d y=%d", ev.xbutton.window == mainw ? "main" :
                      ev.xbutton.window == coverw ? "cover" : "other",
                      ev.xbutton.x, ev.xbutton.y);
                break;
            case MapNotify:
                logf_("map-notify win=%s", ev.xmap.window == mainw ? "main" :
                      ev.xmap.window == coverw ? "cover" : "steal");
                break;
            default:
                break;
            }
        }

        if (!no_call && !call_started && have_focus_t &&
            ((call_after_keys >= 0 && keys >= call_after_keys) ||
             (call_after_ms >= 0 && now_ms() - focus_t >= call_after_ms))) {
            if (cover_at_call && strcmp(cover_kind, "none") && !coverw) {
                map_cover();
                XSync(dpy, False);
                usleep(300 * 1000);
            }
            child = fork();
            if (child == 0) {
                execl("/bin/sh", "sh", "-c", call_cmd, (char *)NULL);
                _exit(127);
            }
            call_started = 1;
            call_t = now_ms();
            logf_("call started pid=%d after keys=%d", (int)child, keys);
        }
        if (call_started && !focus_out_seen && !no_fallback && now_ms() - call_t >= cover_fallback_ms) {
            focus_out_seen = 1;
            focusout_t = now_ms();
            logf_("no focus-out %d ms after the call, acting as if the prompt took focus",
                  cover_fallback_ms);
        }
        if (focus_out_seen && !coverw && strcmp(cover_kind, "none") &&
            now_ms() - focusout_t >= cover_delay_ms)
            map_cover();
        if (focus_out_seen && steal_at_ms >= 0 && !stealw && !steal_done &&
            now_ms() - focusout_t >= steal_at_ms) {
            stealw = mkwin("Setup step 2", 40, 60, 300, 200, 0, 0xd0e0ff);
            XMapRaised(dpy, stealw);
            XFlush(dpy);
            logf_("steal window mapped");
        }
        if (stealw && steal_until_ms >= 0 && now_ms() - focusout_t >= steal_until_ms) {
            XDestroyWindow(dpy, stealw);
            XFlush(dpy);
            stealw = 0;
            steal_done = 1;
            logf_("steal window destroyed");
        }
        if (child > 0 && child_exit_t < 0 && waitpid(child, &status, WNOHANG) == child) {
            child_exit_t = now_ms();
            logf_("call exited status=%d", WIFEXITED(status) ? WEXITSTATUS(status) : -1);
        }
        if (child_exit_t >= 0 && now_ms() - child_exit_t > 3000)
            break;
        poll(&pfd, 1, 10);
    }
    if (child > 0 && child_exit_t < 0)
        logf_("call still running at exit");
    logf_("exit keys=%d", keys);
    return 0;
}
