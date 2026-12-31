/*
 * Compiles the real pipewire/qubes-pw-module.c into this program, replaces
 * libvchan, QubesDB and the parts of PipeWire that need a running daemon
 * with in-process stand-ins, and exercises the module's own functions.
 * Prints one PASS or FAIL line per check and exits with the number of
 * failures.
 */
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/timerfd.h>
#include <unistd.h>

#include "qubes-pw-module.c"

static int failures;

static void check(int ok, const char *name)
{
    printf("%s: %s\n", ok ? "PASS" : "FAIL", name);
    if (!ok)
        failures++;
}

/* ---- QubesDB stand-ins ---- */

static const char *qdb_value;
static int qdb_close_calls;
static int qdb_closed_after_removal;
static int source_removals;
static struct spa_source *removed_source;
static struct spa_source *expected_removed_source;

qdb_handle_t qdb_open(char *vmname)
{
    (void)vmname;
    return (qdb_handle_t)calloc(1, 1);
}

void qdb_close(qdb_handle_t h)
{
    qdb_close_calls++;
    if (removed_source != NULL && removed_source == expected_removed_source)
        qdb_closed_after_removal = 1;
    free(h);
}

char *qdb_read(qdb_handle_t h, char *path, unsigned int *len)
{
    (void)h; (void)path; (void)len;
    if (qdb_value == NULL) {
        errno = ENOENT;
        return NULL;
    }
    return strdup(qdb_value);
}

static int qdb_watch_fails;

int qdb_watch(qdb_handle_t h, char *path)
{
    (void)h; (void)path;
    if (qdb_watch_fails) {
        errno = EIO;
        return 0;
    }
    return 1;
}

int qdb_watch_fd(qdb_handle_t h)
{
    (void)h;
    return 0;
}

/* ---- libvchan stand-ins: record the peer the module connects to ---- */

static int connected_domid = -1;

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min,
        size_t write_min)
{
    (void)port; (void)read_min; (void)write_min;
    connected_domid = domain;
    return NULL;
}

void libvchan_close(libvchan_t *ctrl) { (void)ctrl; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_data_ready(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_fd_for_select(libvchan_t *ctrl) { (void)ctrl; return -1; }
int libvchan_is_open(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_read(libvchan_t *ctrl, void *d, size_t s) { (void)ctrl; (void)d; (void)s; return -1; }
int libvchan_recv(libvchan_t *ctrl, void *d, size_t s) { (void)ctrl; (void)d; (void)s; return -1; }
int libvchan_send(libvchan_t *ctrl, const void *d, size_t s) { (void)ctrl; (void)d; (void)s; return -1; }
int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return -1; }

/* ---- an in-process loop and system ---- */

static int loop_add_source(void *object, struct spa_source *source)
{
    (void)object; (void)source;
    return 0;
}

static int loop_update_source(void *object, struct spa_source *source)
{
    (void)object; (void)source;
    return 0;
}

static int loop_remove_source(void *object, struct spa_source *source)
{
    (void)object;
    source_removals++;
    removed_source = source;
    return 0;
}

static int loop_invoke(void *object, spa_invoke_func_t func, uint32_t seq,
        const void *data, size_t size, bool block, void *user_data)
{
    return func((struct spa_loop *)object, false, seq, data, size, user_data);
}

static const struct spa_loop_methods loop_methods = {
    SPA_VERSION_LOOP_METHODS,
    .add_source = loop_add_source,
    .update_source = loop_update_source,
    .remove_source = loop_remove_source,
    .invoke = loop_invoke,
};

static struct spa_loop fake_loop = {
    { SPA_TYPE_INTERFACE_Loop, SPA_VERSION_LOOP, SPA_CALLBACKS_INIT(&loop_methods, &fake_loop) },
};

static int system_timerfd_create(void *object, int clockid, int flags)
{
    (void)object;
    int fd = timerfd_create(clockid, TFD_CLOEXEC | TFD_NONBLOCK);

    (void)flags;
    return fd < 0 ? -errno : fd;
}

static int system_close(void *object, int fd)
{
    (void)object;
    return close(fd) < 0 ? -errno : 0;
}

static const struct spa_system_methods system_methods = {
    SPA_VERSION_SYSTEM_METHODS,
    .timerfd_create = system_timerfd_create,
    .close = system_close,
};

static struct spa_system fake_system = {
    { SPA_TYPE_INTERFACE_System, SPA_VERSION_SYSTEM, SPA_CALLBACKS_INIT(&system_methods, &fake_system) },
};

static struct spa_source *loop_utils_add_event(void *object,
        spa_source_event_func_t func, void *data)
{
    (void)object; (void)func; (void)data;
    return calloc(1, sizeof(struct spa_source));
}

static const struct spa_loop_utils_methods utils_methods = {
    SPA_VERSION_LOOP_UTILS_METHODS,
    .add_event = loop_utils_add_event,
};

static struct spa_loop_utils fake_utils = {
    { SPA_TYPE_INTERFACE_LoopUtils, SPA_VERSION_LOOP_UTILS, SPA_CALLBACKS_INIT(&utils_methods, &fake_utils) },
};

static struct pw_loop fake_pw_loop = {
    .system = &fake_system,
    .loop = &fake_loop,
    .control = NULL,
    .utils = &fake_utils,
};

/* ---- the PipeWire daemon-facing calls used by pipewire__module_init() ---- */

static struct pw_properties *context_props;
static int module_object;
static struct spa_interface fake_core;

struct pw_context *pw_impl_module_get_context(struct pw_impl_module *module)
{
    return (struct pw_context *)module;
}

struct pw_data_loop *pw_context_get_data_loop(struct pw_context *c)
{
    return (struct pw_data_loop *)c;
}

struct pw_loop *pw_data_loop_get_loop(struct pw_data_loop *l)
{
    (void)l;
    return &fake_pw_loop;
}

struct pw_loop *pw_context_get_main_loop(struct pw_context *c)
{
    (void)c;
    return &fake_pw_loop;
}

const struct pw_properties *pw_context_get_properties(struct pw_context *c)
{
    (void)c;
    return context_props;
}

void *pw_context_get_object(struct pw_context *c, const char *type)
{
    (void)c; (void)type;
    return &fake_core;
}

struct pw_core *pw_context_connect(struct pw_context *c,
        struct pw_properties *p, size_t user_data_size)
{
    (void)c; (void)p; (void)user_data_size;
    return NULL;
}

void pw_proxy_add_listener(struct pw_proxy *p, struct spa_hook *l,
        const struct pw_proxy_events *e, void *data)
{
    (void)p; (void)e; (void)data;
    spa_list_init(&l->link);
}

static int core_add_listener(void *object, struct spa_hook *listener,
        const struct pw_core_events *events, void *data)
{
    (void)object; (void)events; (void)data;
    spa_list_init(&listener->link);
    return 0;
}

static const struct pw_core_methods core_methods = {
    PW_VERSION_CORE_METHODS,
    .add_listener = core_add_listener,
};

static void init_core_object(void)
{
    fake_core = SPA_INTERFACE_INIT(PW_TYPE_INTERFACE_Core, PW_VERSION_CORE,
            &core_methods, &fake_core);
}

struct pw_stream *pw_stream_new(struct pw_core *c, const char *name,
        struct pw_properties *p)
{
    (void)c; (void)name;
    pw_properties_free(p);
    return calloc(1, 1);
}

void pw_stream_add_listener(struct pw_stream *s, struct spa_hook *l,
        const struct pw_stream_events *e, void *data)
{
    (void)s; (void)e; (void)data;
    spa_list_init(&l->link);
}

void pw_stream_destroy(struct pw_stream *s) { free(s); }

int pw_impl_module_update_properties(struct pw_impl_module *m,
        const struct spa_dict *d)
{
    (void)m; (void)d;
    return 0;
}

void pw_impl_module_add_listener(struct pw_impl_module *m,
        struct spa_hook *l, const struct pw_impl_module_events *e, void *data)
{
    (void)m; (void)l; (void)e; (void)data;
}

void pw_impl_module_schedule_destroy(struct pw_impl_module *m) { (void)m; }

/* ---- helpers ---- */

static int count_open_fds(void)
{
    int count = 0;

    for (int fd = 0; fd < 1024; ++fd)
        if (fcntl(fd, F_GETFD) != -1)
            count++;
    return count;
}

static struct pw_properties *props_with_domid(const char *value)
{
    struct pw_properties *p = pw_properties_new(NULL, NULL);

    if (value != NULL)
        pw_properties_set(p, QUBES_AUDIOVM_PW_KEY, value);
    return p;
}

static void test_domid_parsing(void)
{
    static const char *const bad[] = { "5abc", "invalid", "1073741824", "", "-1" };
    char name[96];
    struct pw_properties *p;
    int ok = 1;

    for (size_t i = 0; i < sizeof(bad) / sizeof(bad[0]); ++i) {
        p = props_with_domid(bad[i]);
        snprintf(name, sizeof(name), "module argument \"%s\" is rejected", bad[i]);
        check(get_domid_from_props(p) < 0, name);
        pw_properties_free(p);

        qdb_value = bad[i];
        snprintf(name, sizeof(name), "QubesDB value \"%s\" is rejected", bad[i]);
        check(get_domid_from_qdb((qdb_handle_t)&ok) < 0, name);
    }

    p = props_with_domid("5");
    check(get_domid_from_props(p) == 5, "module argument 5 is accepted");
    pw_properties_free(p);
    p = props_with_domid("0");
    check(get_domid_from_props(p) == 0, "module argument 0 is accepted");
    pw_properties_free(p);
    p = props_with_domid(NULL);
    check(get_domid_from_props(p) < 0, "a missing module argument is reported");
    pw_properties_free(p);
    qdb_value = "7";
    check(get_domid_from_qdb((qdb_handle_t)&ok) == 7, "QubesDB value 7 is accepted");
    qdb_value = NULL;
}

static int run_init(const char *domid_arg, const char *qdb)
{
    char args[64] = "";
    int res;

    if (domid_arg != NULL)
        snprintf(args, sizeof(args), "%s=%s", QUBES_AUDIOVM_PW_KEY, domid_arg);
    qdb_value = qdb;
    connected_domid = -1;
    context_props = pw_properties_new(NULL, NULL);
    res = pipewire__module_init((struct pw_impl_module *)&module_object, args);
    pw_properties_free(context_props);
    return res;
}

static void test_module_init(void)
{
    int res;

    run_init("5", NULL);
    check(connected_domid == 5,
          "an explicit audio domain ID is used for the connection");
    res = run_init("5abc", "7");
    check(res < 0 && connected_domid == -1,
          "a malformed audio domain ID fails the module load");
    run_init(NULL, "7");
    check(connected_domid == 7,
          "without an argument the QubesDB value is used");
    qdb_watch_fails = 1;
    res = run_init(NULL, "7");
    check(res < 0, "a failing QubesDB watch fails the module load");
    qdb_watch_fails = 0;
}

static void test_timers(void)
{
    struct impl *impl = calloc(1, sizeof(*impl));
    int fds_before = count_open_fds();
    int res;

    impl->data_loop = &fake_loop;
    impl->data_system = &fake_system;
    res = add_timeout_cb(&fake_loop, false, 0, NULL, 0, impl);
    check(res == 0, "add_timeout_cb succeeds");
    for (int i = 0; i < 2; ++i)
        close(impl->stream[i].timer.fd);
    check(count_open_fds() == fds_before,
          "add_timeout_cb leaves no timer descriptor besides the two stream timers");
    free(impl);
}

static void test_qdb_teardown(void)
{
    struct impl *impl = calloc(1, sizeof(*impl));

    impl->reference_count = 1;
    impl->data_loop = &fake_loop;
    impl->main_loop = &fake_loop;
    impl->data_system = &fake_system;
    impl->qdb = qdb_open(NULL);
    impl->qdb_watch_source.loop = &fake_loop;
    for (int i = 0; i < 2; ++i) {
        impl->stream[i].impl = impl;
        impl->stream[i].timer.fd = -1;
        impl->stream[i].source.fd = -1;
    }
    expected_removed_source = &impl->qdb_watch_source;
    removed_source = NULL;
    qdb_close_calls = 0;
    qdb_closed_after_removal = 0;
    impl_decref(impl);
    check(qdb_close_calls == 1, "freeing the module closes the QubesDB connection");
    check(qdb_closed_after_removal,
          "the QubesDB watch is removed from the loop before the connection is closed");
}

int main(void)
{
    pw_log_set_level(SPA_LOG_LEVEL_NONE);
    init_core_object();
    test_domid_parsing();
    test_module_init();
    test_timers();
    test_qdb_teardown();
    return failures;
}
