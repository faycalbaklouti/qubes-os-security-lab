/*
 * Checks the overlay size handling of the real GSManager (gs-manager.c,
 * included below so that its static screen_size_changed() is reachable).
 *
 * The overlay starts at 7680x4320 and must only ever grow. After a screen
 * size change it has to be at least as large as before in each dimension
 * and at least as large as the screen.
 */
#include "gs-manager.c"

#include <xfconf/xfconf.h>

#define OVERLAY_W 7680
#define OVERLAY_H 4320

int
main (int argc, char **argv) {
    GError    *error = NULL;
    GSManager *manager;
    GdkScreen *screen;
    gint       screen_w, screen_h, want_w, want_h, got_w, got_h;

    gtk_init (&argc, &argv);
    if (!xfconf_init (&error)) {
        fprintf (stderr, "setup error: xfconf_init: %s\n", error->message);
        return 2;
    }

    manager = gs_manager_new ();
    screen = gdk_screen_get_default ();
    G_GNUC_BEGIN_IGNORE_DEPRECATIONS
    screen_w = gdk_screen_get_width (screen);
    screen_h = gdk_screen_get_height (screen);
    G_GNUC_END_IGNORE_DEPRECATIONS

    screen_size_changed (screen, manager);
    gtk_window_get_size (GTK_WINDOW (manager->priv->overlay), &got_w, &got_h);

    want_w = MAX (screen_w, OVERLAY_W);
    want_h = MAX (screen_h, OVERLAY_H);
    printf ("screen %dx%d, overlay %dx%d, expected %dx%d\n",
            screen_w, screen_h, got_w, got_h, want_w, want_h);
    if (got_w != want_w || got_h != want_h) {
        printf ("FAIL: overlay is not max(screen, previous overlay) in each dimension\n");
        return 1;
    }
    printf ("PASS: overlay is max(screen, previous overlay) in each dimension\n");
    return 0;
}
