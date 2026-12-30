/*
 * Includes the real gui-agent/vmside.c and feeds _XEMBED_INFO property
 * changes of docked and not docked windows to process_xevent_property(),
 * on a real X server (needs DISPLAY). Exits with the number of wrong results.
 */
#define main vmside_main
#include "vmside.c"
#undef main

static int failures;

static Window
new_window (Ghandles *g)
{
    return XCreateSimpleWindow (g->display, g->root_win, 0, 0, 10, 10, 0, 0, 0);
}

static void
run (Ghandles *g, const char *name, int docked, int mapped_before,
     int format, const long *items, int nitems, int mapped_expected)
{
    struct window_data *wd = calloc (1, sizeof (*wd));
    Window w = new_window (g);
    XPropertyEvent ev = { 0 };
    XWindowAttributes attr;
    Atom type = g->xembed_info;

    wd->is_docked = docked;
    list_insert (windows_list, w, wd);
    if (mapped_before)
        XMapWindow (g->display, w);
    if (format == 32)
        XChangeProperty (g->display, w, g->xembed_info, type, 32, PropModeReplace,
                         (unsigned char *) items, nitems);
    else if (format == 16)
    {
        short s[2] = { (short) items[0], (short) items[1] };
        XChangeProperty (g->display, w, g->xembed_info, type, 16, PropModeReplace,
                         (unsigned char *) s, nitems);
    }
    else
        XChangeProperty (g->display, w, g->xembed_info, XA_CARDINAL, 32, PropModeReplace,
                         (unsigned char *) items, nitems);
    XSync (g->display, False);

    ev.type = PropertyNotify;
    ev.window = w;
    ev.atom = g->xembed_info;
    process_xevent_property (g, w, &ev);
    XSync (g->display, False);

    XGetWindowAttributes (g->display, w, &attr);
    if ((attr.map_state != IsUnmapped) != mapped_expected)
    {
        failures++;
        printf ("FAIL %-44s window is %s, want %s\n", name,
                attr.map_state == IsUnmapped ? "unmapped" : "mapped",
                mapped_expected ? "mapped" : "unmapped");
    }
    else
    {
        printf ("ok   %-44s %s\n", name, mapped_expected ? "mapped" : "unmapped");
    }
}

int
main (void)
{
    Ghandles g = { 0 };
    static const long map[2] = { 1, 1 };
    static const long unmap[2] = { 1, 0 };

    setvbuf (stdout, NULL, _IONBF, 0);
    g.display = XOpenDisplay (NULL);
    if (!g.display)
    {
        fprintf (stderr, "no display\n");
        return 99;
    }
    g.root_win = DefaultRootWindow (g.display);
    g.xembed_info = XInternAtom (g.display, "_XEMBED_INFO", False);
    windows_list = list_new ();

    run (&g, "docked, flags say mapped", 1, 0, 32, map, 2, 1);
    run (&g, "docked, flags say not mapped", 1, 1, 32, unmap, 2, 0);
    run (&g, "docked, 16 bit property is ignored", 1, 1, 16, unmap, 2, 1);
    run (&g, "docked, other property type is ignored", 1, 1, 0, unmap, 2, 1);
    run (&g, "docked, empty property is ignored", 1, 1, 32, map, 0, 1);
    run (&g, "not docked, flags say mapped", 0, 0, 32, map, 2, 0);
    run (&g, "not docked, empty property", 0, 0, 32, map, 0, 0);

    XCloseDisplay (g.display);
    printf ("%d wrong result(s)\n", failures);
    return failures;
}
