/*
 * Checks the real GSListener (gs-listener-dbus.c, included below so that its
 * static helpers are reachable) against a private D-Bus daemon that has no
 * logind on it.
 *
 * 1. A refused activation must not be recorded as "active", and a later
 *    activation must still work.
 * 2. Deactivation must still clear the state even when the handler refuses.
 * 3. A session Inhibit that logind could not grant, followed by UnInhibit,
 *    and the release of the sleep inhibitor must not close file descriptor 0
 *    (the test points fd 0 at /dev/null so a stray close is observable).
 */
#include "gs-listener-dbus.c"

#include <fcntl.h>
#include <gio/gio.h>
#include <xfconf/xfconf.h>

/* normally defined by the main program, which this test does not link */
void xfce4_screensaver_quit (void);
void xfce4_screensaver_quit (void) {}

static int failures;

#define CHECK(cond, what)                                   \
    do {                                                    \
        if (cond) {                                         \
            printf ("PASS: %s\n", what);                    \
        } else {                                            \
            printf ("FAIL: %s\n", what);                    \
            failures++;                                     \
        }                                                   \
    } while (0)

static gboolean
refuse_cb (GSListener *listener, gboolean active, gpointer data) {
    return FALSE;
}

static gboolean
accept_cb (GSListener *listener, gboolean active, gpointer data) {
    return TRUE;
}

static int
fd0_is_open (void) {
    return fcntl (0, F_GETFD) != -1;
}

/* fd 0 is the canary: anything that closes it by mistake shows up */
static void
reset_fd0 (void) {
    int devnull = open ("/dev/null", O_RDONLY);

    dup2 (devnull, 0);
    close (devnull);
}

static void
call_done (GObject *source, GAsyncResult *res, gpointer data) {
    GVariant **out = data;
    GError    *error = NULL;

    *out = g_dbus_connection_call_finish (G_DBUS_CONNECTION (source), res, &error);
    if (*out == NULL) {
        printf ("D-Bus call failed: %s\n", error->message);
        g_error_free (error);
    }
    g_main_loop_quit (g_object_get_data (G_OBJECT (source), "loop"));
}

static GVariant *
bus_call (GDBusConnection *bus, const char *method, GVariant *args) {
    GMainLoop *loop = g_main_loop_new (NULL, FALSE);
    GVariant  *out = NULL;

    g_object_set_data (G_OBJECT (bus), "loop", loop);
    g_dbus_connection_call (bus, "org.xfce.ScreenSaver", "/org/xfce/ScreenSaver",
                            "org.xfce.ScreenSaver", method, args, NULL,
                            G_DBUS_CALL_FLAGS_NONE, 5000, NULL, call_done, &out);
    g_main_loop_run (loop);
    g_main_loop_unref (loop);

    return out;
}

int
main (void) {
    GError          *error = NULL;
    GSListener      *listener;
    GDBusConnection *bus;
    GVariant        *reply;
    gulong           handler;
    guint32          cookie = 0;
    gboolean         ok;

    reset_fd0 ();
    if (!xfconf_init (&error)) {
        fprintf (stderr, "setup error: xfconf_init: %s\n", error->message);
        return 2;
    }

    listener = gs_listener_new ();
    ok = gs_listener_acquire (listener, &error);
    if (!ok) {
        fprintf (stderr, "setup error: cannot acquire the service: %s\n", error->message);
        return 2;
    }
    bus = g_bus_get_sync (G_BUS_TYPE_SESSION, NULL, &error);
    if (bus == NULL) {
        fprintf (stderr, "setup error: no session bus: %s\n", error->message);
        return 2;
    }

    CHECK (listener->priv->sleep_inhibitor < 0,
           "sleep inhibitor starts out as not acquired");

    handler = g_signal_connect (listener, "active-changed", G_CALLBACK (refuse_cb), NULL);
    ok = gs_listener_activate_saver (listener, TRUE);
    CHECK (!ok, "refused activation is reported as failed");
    CHECK (!listener->priv->active, "refused activation is not recorded as active");
    g_signal_handler_disconnect (listener, handler);

    handler = g_signal_connect (listener, "active-changed", G_CALLBACK (accept_cb), NULL);
    ok = gs_listener_activate_saver (listener, TRUE);
    CHECK (ok && listener->priv->active, "a later activation still succeeds");
    g_signal_handler_disconnect (listener, handler);

    handler = g_signal_connect (listener, "active-changed", G_CALLBACK (refuse_cb), NULL);
    ok = gs_listener_activate_saver (listener, FALSE);
    CHECK (ok && !listener->priv->active, "deactivation clears the state even if refused");
    g_signal_handler_disconnect (listener, handler);

    reset_fd0 ();
    reply = bus_call (bus, "Inhibit", g_variant_new ("(ss)", "test-app", "test-reason"));
    if (reply == NULL) {
        fprintf (stderr, "setup error: Inhibit call failed\n");
        return 2;
    }
    g_variant_get (reply, "(u)", &cookie);
    g_variant_unref (reply);
    reply = bus_call (bus, "UnInhibit", g_variant_new ("(u)", cookie));
    if (reply == NULL) {
        fprintf (stderr, "setup error: UnInhibit call failed\n");
        return 2;
    }
    g_variant_unref (reply);
    CHECK (fd0_is_open (), "UnInhibit of a session inhibitor logind refused keeps fd 0 open");

    reset_fd0 ();
    remove_sleep_inhibit (listener);
    remove_sleep_inhibit (listener);
    CHECK (fd0_is_open (), "releasing a sleep inhibitor logind refused keeps fd 0 open");

    reset_fd0 ();
    g_object_unref (listener);
    CHECK (fd0_is_open (), "finalizing the listener keeps fd 0 open");

    printf ("%d check(s) failed\n", failures);
    return failures ? 1 : 0;
}
