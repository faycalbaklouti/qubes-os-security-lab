/*
 * Runs the getQubesVmName() code that is pasted from src/client.c (the
 * snippet is selected by verify.sh with awk, before and after the patch)
 * against a real X server. Build with:
 *   gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *       -DSNIPPET='"snippet.c"' xfwm4-vmname-harness.c $(pkg-config --cflags --libs glib-2.0 x11)
 * Needs DISPLAY. Exits with the number of wrong results.
 */
#include <stdio.h>
#include <string.h>
#include <glib.h>
#include <X11/Xlib.h>
#include <X11/Xatom.h>

#define _(x) x
#define TRACE(...) ((void) 0)

typedef struct { Display *dpy; } DisplayInfo;
typedef struct { DisplayInfo *display_info; } ScreenInfo;
typedef struct { ScreenInfo *screen_info; Window window; gchar *qubes_vmname; } Client;

static Window race_window;
static Atom race_atom;
static int race_call, race_armed;

/* Optionally removes the property between the first and the second request. */
static int
hook_get_property (Display *dpy, Window w, Atom property, long off, long len,
                   Bool del, Atom req_type, Atom *type, int *format,
                   unsigned long *nitems, unsigned long *left, unsigned char **data)
{
    if (race_armed && ++race_call == 2)
    {
        XDeleteProperty (dpy, race_window, race_atom);
        XSync (dpy, False);
    }
    return XGetWindowProperty (dpy, w, property, off, len, del, req_type, type,
                               format, nitems, left, data);
}
#define XGetWindowProperty hook_get_property

#include SNIPPET

#undef XGetWindowProperty

static int
ignore_x_error (Display *dpy, XErrorEvent *ev)
{
    (void) dpy;
    (void) ev;
    return 0;
}

static int failures;

static void
check (const char *what, Display *dpy, Window w, const char *expected)
{
    DisplayInfo di = { dpy };
    ScreenInfo si = { &di };
    Client c = { &si, w, NULL };
    const char *got;

    getQubesVmName (&c);
    got = c.qubes_vmname ? c.qubes_vmname : "(null)";
    if (strcmp (got, expected))
    {
        failures++;
        printf ("FAIL %-34s got \"%.40s\" want \"%s\"\n", what, got, expected);
    }
    else
    {
        printf ("ok   %-34s \"%s\"\n", what, got);
    }
    g_free (c.qubes_vmname);
}

static Window
new_window (Display *dpy)
{
    return XCreateSimpleWindow (dpy, DefaultRootWindow (dpy), 0, 0, 10, 10, 0, 0, 0);
}

int
main (void)
{
    static const char err[] = "[ERROR Reading VM name?!] ";
    Display *dpy = XOpenDisplay (NULL);
    Atom vm, utf8;
    Window w;
    char longname[101];
    unsigned long card = 7;

    setvbuf (stdout, NULL, _IONBF, 0);
    if (!dpy)
    {
        fprintf (stderr, "no display\n");
        return 99;
    }
    XSetErrorHandler (ignore_x_error);
    vm = XInternAtom (dpy, "_QUBES_VMNAME", False);
    utf8 = XInternAtom (dpy, "UTF8_STRING", False);
    memset (longname, 'A', 100);
    longname[100] = 0;

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_STRING, 8, PropModeReplace, (unsigned char *) "work", 4);
    check ("plain name", dpy, w, "[work] ");

    w = new_window (dpy);
    check ("no property, atom exists (dom0)", dpy, w, "[dom0] ");

    w = new_window (dpy);
    XChangeProperty (dpy, DefaultRootWindow (dpy), vm, XA_STRING, 8, PropModeReplace,
                     (unsigned char *) "sys-gui", 7);
    check ("no property, GuiVM root window", dpy, w, "[sys-gui] ");
    XDeleteProperty (dpy, DefaultRootWindow (dpy), vm);

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_CARDINAL, 32, PropModeReplace, (unsigned char *) &card, 1);
    check ("wrong type and format", dpy, w, err);

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, utf8, 8, PropModeReplace, (unsigned char *) "work", 4);
    check ("wrong type, 8 bit", dpy, w, err);

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_STRING, 8, PropModeReplace, (unsigned char *) longname, 100);
    check ("name longer than a qube name", dpy, w, err);

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_STRING, 8, PropModeReplace, (unsigned char *) "", 0);
    check ("empty value", dpy, w, err);

    check ("window does not exist", dpy, 0x7ffffff, err);

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_STRING, 8, PropModeReplace, (unsigned char *) longname, 31);
    check ("31 character name", dpy, w, "[AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA] ");

    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_STRING, 8, PropModeReplace,
                     (unsigned char *) "01234567890123456789012345678901234567890123456789012345678901234", 65);
    check ("65 byte name (over the read limit)", dpy, w, err);

    /* The property goes away after the first request. */
    w = new_window (dpy);
    XChangeProperty (dpy, w, vm, XA_STRING, 8, PropModeReplace, (unsigned char *) "work", 4);
    race_window = w;
    race_atom = vm;
    race_armed = 1;
    check ("property removed during the read", dpy, w, "[work] ");
    race_armed = 0;

    XCloseDisplay (dpy);
    printf ("%d wrong result(s)\n", failures);
    return failures;
}
