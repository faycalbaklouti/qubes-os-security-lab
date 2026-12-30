/*
 * Includes the real gui-agent/qubes-gui-runuser.c with scripted D-Bus and
 * PAM calls and runs the parts that were changed. Every scenario runs in a
 * child process. Exits with the number of wrong results.
 */
#include <signal.h>
#include <sys/wait.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <err.h>
#include <grp.h>
#include <dbus/dbus.h>
#include <security/pam_appl.h>
#include <sanitizer/lsan_interface.h>

#define initgroups(user, gid) 0
#define setgid(gid) 0
#define setuid(uid) 0
#define main runuser_main
#include "qubes-gui-runuser.c"
#undef main
#undef initgroups
#undef setgid
#undef setuid

static const char *systemd_env[8];
static int systemd_env_len;
static int non_string_at = -1;
static char **pam_env;

#define ITER_OUTER 1
#define ITER_VARIANT 2
#define ITER_ARRAY 3

void dbus_error_init(DBusError *e) { memset(e, 0, sizeof(*e)); }
DBusConnection *dbus_bus_get(DBusBusType type, DBusError *e) { (void) type; (void) e; return (DBusConnection *) 1; }
void dbus_connection_set_exit_on_disconnect(DBusConnection *c, dbus_bool_t b) { (void) c; (void) b; }
DBusMessage *dbus_message_new_method_call(const char *a, const char *b, const char *c, const char *d)
{
    (void) a; (void) b; (void) c; (void) d;
    return (DBusMessage *) 2;
}
dbus_bool_t dbus_message_append_args(DBusMessage *m, int first, ...) { (void) m; (void) first; return TRUE; }
DBusMessage *dbus_connection_send_with_reply_and_block(DBusConnection *c, DBusMessage *m, int t, DBusError *e)
{
    (void) c; (void) m; (void) t; (void) e;
    return (DBusMessage *) 3;
}
int dbus_message_get_type(DBusMessage *m) { (void) m; return DBUS_MESSAGE_TYPE_METHOD_RETURN; }
dbus_bool_t dbus_message_iter_init(DBusMessage *m, DBusMessageIter *it)
{
    (void) m;
    memset(it, 0, sizeof(*it));
    it->dummy1 = (void *) ITER_OUTER;
    return TRUE;
}
int dbus_message_iter_get_arg_type(DBusMessageIter *it)
{
    switch ((long) it->dummy1) {
    case ITER_OUTER: return DBUS_TYPE_VARIANT;
    case ITER_VARIANT: return DBUS_TYPE_ARRAY;
    default:
        if ((int) it->dummy3 >= systemd_env_len)
            return DBUS_TYPE_INVALID;
        return (int) it->dummy3 == non_string_at ? DBUS_TYPE_INT32 : DBUS_TYPE_STRING;
    }
}
void dbus_message_iter_recurse(DBusMessageIter *it, DBusMessageIter *sub)
{
    memset(sub, 0, sizeof(*sub));
    sub->dummy1 = (void *) ((long) it->dummy1 + 1);
}
char *dbus_message_iter_get_signature(DBusMessageIter *it) { (void) it; return strdup("as"); }
void dbus_message_iter_get_basic(DBusMessageIter *it, void *value)
{
    *(const char **) value = systemd_env[it->dummy3];
}
dbus_bool_t dbus_message_iter_next(DBusMessageIter *it) { it->dummy3++; return TRUE; }
void dbus_free(void *p) { free(p); }
void dbus_message_unref(DBusMessage *m) { (void) m; }
void dbus_connection_unref(DBusConnection *c) { (void) c; }

int pam_start(const char *s, const char *u, const struct pam_conv *c, pam_handle_t **h)
{
    static int dummy;
    (void) s; (void) u; (void) c;
    *h = (pam_handle_t *) &dummy;
    return PAM_SUCCESS;
}
int pam_end(pam_handle_t *h, int r) { (void) h; return r; }
int pam_putenv(pam_handle_t *h, const char *s) { (void) h; (void) s; return PAM_SUCCESS; }
int pam_set_item(pam_handle_t *h, int t, const void *i) { (void) h; (void) t; (void) i; return PAM_SUCCESS; }
int pam_authenticate(pam_handle_t *h, int f) { (void) h; (void) f; return PAM_SUCCESS; }
int pam_setcred(pam_handle_t *h, int f) { (void) h; (void) f; return PAM_SUCCESS; }
int pam_open_session(pam_handle_t *h, int f) { (void) h; (void) f; return PAM_SUCCESS; }
int pam_close_session(pam_handle_t *h, int f) { (void) h; (void) f; return PAM_SUCCESS; }
char **pam_getenvlist(pam_handle_t *h) { (void) h; return pam_env; }

static char **heap_env(const char *a, const char *b)
{
    char **e = calloc(3, sizeof(*e));
    e[0] = strdup(a);
    e[1] = b ? strdup(b) : NULL;
    return e;
}

static void s_malformed_entry(void)
{
    char **env = heap_env("HOME=/x", "FOO=old");
    const char *want[] = { "HOME=/x", "FOO=bar", "BAZ=1" };
    int i;

    systemd_env[0] = "FOO=bar";
    systemd_env[1] = "NOEQUALS";
    systemd_env[2] = "BAZ=1";
    systemd_env_len = 3;
    augment_pam_env_with_systemd_env(&env);
    for (i = 0; i < 3; i++)
        if (env[i] == NULL || strcmp(env[i], want[i]))
            exit(43);
    exit(env[3] == NULL ? 0 : 43);
}

static void s_early_error(void)
{
    char **env = heap_env("HOME=/x", NULL);

    systemd_env[0] = "A=1";
    systemd_env[1] = "B=2";
    systemd_env[2] = "C=3";
    systemd_env_len = 3;
    non_string_at = 2;
    augment_pam_env_with_systemd_env(&env);
    exit(strcmp(env[0], "HOME=/x") == 0 && env[1] == NULL ? 0 : 43);
}

static void s_no_pam_env(void)
{
    char *argv[] = { "true", NULL };

    __lsan_disable();
    pam_env = NULL;
    exit(do_execute("root", "/bin/true", argv));
}

static void s_pam_env_ok(void)
{
    char *argv[] = { "true", NULL };

    __lsan_disable();
    systemd_env_len = 0;
    pam_env = heap_env("HOME=/root", "DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent");
    exit(do_execute("root", "/bin/true", argv));
}

static void mark_atexit(void)
{
    if (write(2, "ATEXIT-RAN\n", 11) < 0)
        _exit(44);
}

static void s_signal(void)
{
    fork_pid = 0;
    atexit(mark_atexit);
    signal(SIGTERM, propagate_signal);
    raise(SIGTERM);
    exit(43);
}

static const struct {
    const char *name;
    void (*fn)(void);
    int exit_code;
    const char *stderr_has;
    const char *stderr_lacks;
} scenarios[] = {
    { "systemd entry without '=' is dropped", s_malformed_entry, 0, "Ignoring", "ERROR" },
    { "entries read before an error are freed", s_early_error, 0, "Non-string", "LeakSanitizer" },
    { "PAM environment list is NULL", s_no_pam_env, 1, "pam_getenvlist failed", "AddressSanitizer" },
    { "PAM environment with D-Bus address", s_pam_env_ok, 0, "", "AddressSanitizer" },
    { "SIGTERM before a child exists", s_signal, 0, "", "ATEXIT-RAN" },
};

int main(void)
{
    unsigned i;
    int failures = 0;

    setvbuf(stdout, NULL, _IONBF, 0);
    for (i = 0; i < sizeof(scenarios) / sizeof(scenarios[0]); i++) {
        int errpipe[2], status, n;
        char err[4096] = "";
        pid_t pid;

        if (pipe(errpipe))
            return 99;
        pid = fork();
        if (pid == 0) {
            dup2(errpipe[1], 2);
            close(errpipe[0]);
            alarm(5);
            scenarios[i].fn();
            _exit(44);
        }
        close(errpipe[1]);
        waitpid(pid, &status, 0);
        n = read(errpipe[0], err, sizeof(err) - 1);
        err[n > 0 ? n : 0] = 0;
        close(errpipe[0]);
        if (WIFEXITED(status) && WEXITSTATUS(status) == scenarios[i].exit_code &&
            strstr(err, scenarios[i].stderr_has) &&
            !strstr(err, scenarios[i].stderr_lacks)) {
            printf("ok   %s\n", scenarios[i].name);
        } else {
            failures++;
            if (WIFSIGNALED(status))
                printf("FAIL %s: killed by signal %d\n", scenarios[i].name, WTERMSIG(status));
            else
                printf("FAIL %s: exit %d, stderr \"%.70s\"\n", scenarios[i].name,
                       WEXITSTATUS(status), err);
        }
    }
    printf("%d wrong result(s)\n", failures);
    return failures;
}
