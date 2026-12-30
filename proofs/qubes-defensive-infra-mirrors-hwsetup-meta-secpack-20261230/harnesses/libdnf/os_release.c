#include <glib.h>
#include <stdio.h>
#include <string.h>

static char *released;
#define dnf_context_set_release_ver(context, v) ((void)(context), g_free(released), released = g_strdup(v))

static gboolean
set_os_release(const char *os_release, GError **error)
{
    g_autoptr(GKeyFile) key_file = g_key_file_new();
    g_autofree gchar *maybe_quoted_version = NULL;
    g_autofree gchar *version = NULL;
    gboolean ok;
    GString *str = g_string_new(os_release);

    g_string_prepend(str, "[os-release]\n");
    ok = g_key_file_load_from_data(key_file, str->str, -1, G_KEY_FILE_NONE, error);
    g_string_free(str, TRUE);
    if (!ok)
        return FALSE;
    void *context = NULL;
#include FRAGMENT
}

static int
run(const char *name, const char *os_release, gboolean want_ok, const char *want_version)
{
    GError *error = NULL;
    gboolean ok;

    g_free(released);
    released = NULL;
    ok = set_os_release(os_release, &error);
    if (ok != want_ok || (want_ok && g_strcmp0(released, want_version) != 0)) {
        printf("%s: got %s version %s, wanted %s version %s\n", name, ok ? "success" : "failure",
               released ? released : "(none)", want_ok ? "success" : "failure", want_version ? want_version : "(none)");
        return 1;
    }
    if (want_ok ? error != NULL : error == NULL) {
        printf("%s: %s but the error is %s\n", name, ok ? "success" : "failure", error ? "set" : "NULL");
        return 1;
    }
    printf("%s: ok\n", name);
    g_clear_error(&error);
    return 0;
}

int
main(void)
{
    int failed = 0;

    g_log_set_always_fatal(G_LOG_LEVEL_CRITICAL | G_LOG_LEVEL_WARNING);
    failed += run("debian without a version gets the fake one", "ID=debian\n", TRUE, "999");
    failed += run("a quoted debian id works too", "ID=\"debian\"\n", TRUE, "999");
    failed += run("another system without a version fails with an error", "ID=fedora\n", FALSE, NULL);
    failed += run("a version is used as it is", "ID=fedora\nVERSION_ID=\"41\"\n", TRUE, "41");
    failed += run("an id with a broken quote fails", "ID=\"debian\n", FALSE, NULL);
    return failed ? 1 : 0;
}
