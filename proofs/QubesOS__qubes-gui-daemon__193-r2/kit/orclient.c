/* orclient <case>: X11 client run inside the qube with its normal GUI agent.
 * released: map a managed window, withdraw it, wait 1 s, map it again with override-redirect
 * quick:    map a managed window, wait 1 s, withdraw it and map it again with override-redirect at once
 * large:    map an override-redirect window covering the whole screen
 * tray:     ask the qube's tray manager to dock a small window (XEmbed)
 * menu:     map an override-redirect popup at once, like a menu or tooltip
 * grow:     map a small override-redirect popup, wait 1 s, resize it to the whole screen
 * demote:   map an override-redirect popup, wait 1 s, withdraw it, wait 1 s, map it again as a normal window
 * Prints the window id; the window stays until the process is killed. */
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>

int main(int argc, char **argv)
{
    const char *mode = argc > 1 ? argv[1] : "released";
    Display *d = XOpenDisplay(NULL);
    if (!d)
        return 1;
    int scr = DefaultScreen(d);
    if (!strcmp(mode, "tray")) {
        char sel[32];
        snprintf(sel, sizeof sel, "_NET_SYSTEM_TRAY_S%d", scr);
        Window owner = XGetSelectionOwner(d, XInternAtom(d, sel, False));
        XSetWindowAttributes ta = { .background_pixel = 0x33cc33 };
        Window icon = XCreateWindow(d, RootWindow(d, scr), 0, 0, 22, 22, 0, CopyFromParent,
                                    InputOutput, CopyFromParent, CWBackPixel, &ta);
        long info[2] = { 0, 1 };
        XChangeProperty(d, icon, XInternAtom(d, "_XEMBED_INFO", False), XInternAtom(d, "_XEMBED_INFO", False),
                        32, PropModeReplace, (unsigned char *)info, 2);
        XStoreName(d, icon, "orclient-tray");
        XEvent ev = { 0 };
        ev.xclient.type = ClientMessage;
        ev.xclient.window = owner;
        ev.xclient.message_type = XInternAtom(d, "_NET_SYSTEM_TRAY_OPCODE", False);
        ev.xclient.format = 32;
        ev.xclient.data.l[0] = CurrentTime;
        ev.xclient.data.l[1] = 0; /* SYSTEM_TRAY_REQUEST_DOCK */
        ev.xclient.data.l[2] = icon;
        XSendEvent(d, owner, False, NoEventMask, &ev);
        XSync(d, False);
        printf("orclient tray window 0x%lx, tray owner 0x%lx\n", icon, owner);
        fflush(stdout);
        for (;;)
            pause();
    }
    int large = !strcmp(mode, "large");
    int menu = !strcmp(mode, "menu") || !strcmp(mode, "grow") || !strcmp(mode, "demote");
    unsigned w = large ? DisplayWidth(d, scr) : 320, h = large ? DisplayHeight(d, scr) : 200;
    XSetWindowAttributes a = { .background_pixel = 0x3366cc, .override_redirect = large || menu };
    Window win = XCreateWindow(d, RootWindow(d, scr), large ? 0 : 300, large ? 0 : 300, w, h, 0,
                               CopyFromParent, InputOutput, CopyFromParent,
                               CWBackPixel | CWOverrideRedirect, &a);
    char title[64];
    snprintf(title, sizeof title, "orclient-%s", mode);
    XStoreName(d, win, title);
    XMapWindow(d, win);
    XSync(d, False);
    if (!large && !menu) {
        sleep(1);
        XWithdrawWindow(d, win, scr);
        XSync(d, False);
        if (!strcmp(mode, "released"))
            sleep(1);
        a.override_redirect = True;
        XChangeWindowAttributes(d, win, CWOverrideRedirect, &a);
        XMapWindow(d, win);
        XSync(d, False);
    }
    if (!strcmp(mode, "grow")) {
        sleep(1);
        XResizeWindow(d, win, DisplayWidth(d, scr), DisplayHeight(d, scr));
        XSync(d, False);
    }
    if (!strcmp(mode, "demote")) {
        sleep(1);
        XWithdrawWindow(d, win, scr);
        XSync(d, False);
        sleep(1);
        a.override_redirect = False;
        XChangeWindowAttributes(d, win, CWOverrideRedirect, &a);
        XMapWindow(d, win);
        XSync(d, False);
    }
    printf("orclient %s window 0x%lx\n", mode, win);
    fflush(stdout);
    for (;;)
        pause();
}
