#include <glib.h>
#include <gio/gio.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *install_root;
    GFileMonitor *monitor_rpmdb;
} Priv;

static int monitor_calls;
static int forced_failures;

static GFileMonitor *
forced_monitor(GFile *file, GFileMonitorFlags flags, GCancellable *cancellable, GError **error)
{
    if (monitor_calls++ < forced_failures) {
        g_set_error(error, G_IO_ERROR, G_IO_ERROR_FAILED, "forced failure %d", monitor_calls);
        return NULL;
    }
    return (g_file_monitor_file)(file, flags, cancellable, error);
}

#define g_file_monitor_file forced_monitor

static gboolean
setup(Priv *priv, GError **error)
{
    g_autofree char *rpmdb_path = NULL;
    g_autoptr(GFile) file_rpmdb = NULL;
#include FRAGMENT
    return TRUE;
}

int
main(int argc, char **argv)
{
    Priv priv = { "/", NULL };
    GError *error = NULL;
    gboolean ok;

    if (argc != 2)
        return 2;
    g_log_set_always_fatal(G_LOG_LEVEL_CRITICAL | G_LOG_LEVEL_WARNING);
    forced_failures = atoi(argv[1]);
    ok = setup(&priv, &error);
    if (forced_failures == 1) {
        if (!ok || priv.monitor_rpmdb == NULL) {
            printf("the fallback to /var/lib/rpm did not work\n");
            return 1;
        }
        if (error != NULL) {
            printf("the monitor works but the error is still set: %s\n", error->message);
            return 1;
        }
        printf("the fallback worked and left no error\n");
    } else {
        if (ok || error == NULL) {
            printf("two failures did not give FALSE with an error\n");
            return 1;
        }
        printf("two failures gave one error: %s\n", error->message);
    }
    g_clear_error(&error);
    g_clear_object(&priv.monitor_rpmdb);
    return 0;
}
