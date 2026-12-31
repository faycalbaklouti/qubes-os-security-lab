/*
 * Checks for qubes-gui-daemon. The real gui-daemon/xside.c is compiled into
 * this program, so the static functions under test are the ones that ship.
 * Nothing here talks to Xen, an X server or the real /var/run/qubes: the
 * program works in a private mount namespace with an empty tmpfs on /run.
 */
#define _GNU_SOURCE 1
#include <dirent.h>
#include <sched.h>
#include <sys/mount.h>

#define main xside_main
#include "xside.c"
#undef main

static int failures;

static void check(int ok, const char *name)
{
    printf("%s: %s\n", ok ? "PASS" : "FAIL", name);
    if (!ok)
        failures++;
}

static int waitpid_interrupts_once;
static int fork_fails;
static int fread_fails;
static int getrandom_interrupts_once;

pid_t __real_waitpid(pid_t pid, int *status, int options);
pid_t __wrap_waitpid(pid_t pid, int *status, int options)
{
    if (waitpid_interrupts_once) {
        waitpid_interrupts_once = 0;
        errno = EINTR;
        return -1;
    }
    return __real_waitpid(pid, status, options);
}

pid_t __real_fork(void);
pid_t __wrap_fork(void)
{
    if (fork_fails) {
        errno = EAGAIN;
        return -1;
    }
    return __real_fork();
}

size_t __real_fread(void *ptr, size_t size, size_t nmemb, FILE *stream);
size_t __wrap_fread(void *ptr, size_t size, size_t nmemb, FILE *stream)
{
    if (fread_fails)
        return 0;
    return __real_fread(ptr, size, nmemb, stream);
}

ssize_t __wrap_getrandom(void *buf, size_t buflen, unsigned int flags)
{
    const uint32_t value = 0x12345678;

    (void)flags;
    if (getrandom_interrupts_once) {
        getrandom_interrupts_once = 0;
        errno = EINTR;
        return -1;
    }
    memcpy(buf, &value, buflen < sizeof(value) ? buflen : sizeof(value));
    return sizeof(value);
}

static int fwrite_fails_for_size;

size_t __real_fwrite(const void *ptr, size_t size, size_t nmemb, FILE *stream);
size_t __wrap_fwrite(const void *ptr, size_t size, size_t nmemb, FILE *stream)
{
    if (fwrite_fails_for_size && nmemb == (size_t)fwrite_fails_for_size)
        return 0;
    return __real_fwrite(ptr, size, nmemb, stream);
}

int __wrap_read_data(libvchan_t *vchan, char *buf, int size)
{
    (void)vchan;
    memset(buf, 'x', size);
    return size;
}

int __wrap_XCloseDisplay(Display *display)
{
    (void)display;
    return 0;
}

gboolean __wrap_notify_notification_show(NotifyNotification *notification,
        GError **error)
{
    (void)notification;
    (void)error;
    return TRUE;
}

static int open_fds(void)
{
    int count = 0;
    DIR *dir = opendir("/proc/self/fd");
    struct dirent *entry;

    while ((entry = readdir(dir)) != NULL)
        count++;
    closedir(dir);
    return count;
}

static void write_file(const char *path, const char *content)
{
    FILE *file = fopen(path, "w");

    if (!file || fputs(content, file) == EOF || fclose(file) == EOF) {
        perror(path);
        exit(2);
    }
}

static void write_proc(const char *path, const char *content)
{
    int fd = open(path, O_WRONLY);

    if (fd < 0 || write(fd, content, strlen(content)) < 0) {
        perror(path);
        exit(2);
    }
    close(fd);
}

static void enter_private_run(void)
{
    char map[64];
    uid_t uid = getuid();
    gid_t gid = getgid();

    if (unshare(CLONE_NEWNS) != 0) {
        if (unshare(CLONE_NEWUSER | CLONE_NEWNS) != 0) {
            perror("unshare");
            exit(2);
        }
        write_proc("/proc/self/setgroups", "deny");
        snprintf(map, sizeof(map), "0 %u 1", uid);
        write_proc("/proc/self/uid_map", map);
        snprintf(map, sizeof(map), "0 %u 1", gid);
        write_proc("/proc/self/gid_map", map);
    }
    if (mount(NULL, "/", NULL, MS_REC | MS_PRIVATE, NULL) != 0 ||
            mount("tmpfs", "/run", "tmpfs", 0, "mode=755") != 0 ||
            mkdir("/run/qubes", 0755) != 0) {
        perror("private /run");
        exit(2);
    }
}

static void test_clipboard_rpc_retries_waitpid(void)
{
    Ghandles g;
    int result;

    memset(&g, 0, sizeof(g));
    /* The child cannot open the missing clipboard file and exits with 1. */
    waitpid_interrupts_once = 1;
    result = run_clipboard_rpc(&g, CLIPBOARD_PASTE);
    check(result == 0, "run_clipboard_rpc reports the failed child after an interrupted waitpid");
}

static void test_policy_fork_failure_closes_sockets(void)
{
    Ghandles g;
    int before, after;
    bool result;

    memset(&g, 0, sizeof(g));
    before = open_fds();
    fork_fails = 1;
    result = evaluate_clipboard_policy_domU(&g, "source", false);
    fork_fails = 0;
    after = open_fds();
    check(!result && before == after,
            "evaluate_clipboard_policy_domU closes both sockets when fork fails");
}

static void test_short_clipboard_read_is_an_error(void)
{
    Ghandles g;
    char *data = NULL;
    int len = -1;

    memset(&g, 0, sizeof(g));
    write_file(QUBES_CLIPBOARD_FILENAME, "0123456789");
    fread_fails = 1;
    get_qubes_clipboard(&g, &data, &len, 0);
    fread_fails = 0;
    check(data == NULL && len == 0,
            "get_qubes_clipboard returns no data when fread reads nothing");
    free(data);
}

static void test_random_delay_retries_interrupted_getrandom(void)
{
    uint32_t delay;

    getrandom_interrupts_once = 1;
    delay = ebuf_random_delay(1000, 0);
    check(delay == 0x12345678u % 1001u,
            "ebuf_random_delay uses the value of the retried getrandom");
}

static void test_cmdline_keeps_log_level_of_the_config(void)
{
    static char *argv[] = { "qubes-guid", "-d", "5", "-N", "testvm", NULL };
    Ghandles g;
    int status = 0;
    pid_t pid;

    write_file("/run/qubes/guid-test.conf", "global: { log_level = 3; };\n");
    fflush(NULL);
    /* parse_config() never destroys its libconfig object, so run it in a
     * child that leaves with _exit() and reports through the exit status */
    pid = fork();
    if (pid == 0) {
        memset(&g, 0, sizeof(g));
        load_default_config_values(&g);
        snprintf(g.config_path, sizeof(g.config_path), "/run/qubes/guid-test.conf");
        parse_config(&g);
        parse_cmdline(&g, 5, argv);
        _exit(g.log_level == 3 ? 0 : 1);
    }
    waitpid(pid, &status, 0);
    check(WIFEXITED(status) && WEXITSTATUS(status) == 0,
            "log_level of the config file survives the command line parser");
}

static void test_failed_copy_clears_the_clipboard(void)
{
    Ghandles g;
    struct clipboard_metadata old = {0}, now = {0};
    bool loaded;

    memset(&g, 0, sizeof(g));
    g.inter_appviewer_lock_fd = open("/run/qubes/lock", O_CREAT | O_RDWR, 0600);
    g.clipboard_buffer_size = 4096;
    g.clipboard_requested = 1;
    g.last_copy_xevent_time = 100;
    g.protocol_version = PROTOCOL_VERSION(PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);
    strcpy(old.vmname, "oldvm");
    old.copy_action = true;
    old.successful = true;
    old.xevent_timestamp = 50;
    save_clipboard_metadata(&old);
    save_clipboard_source_vmname("oldvm");

    strcpy(g.vmname, "newvm");
    fwrite_fails_for_size = 11;
    handle_clipboard_data(&g, 11);
    fwrite_fails_for_size = 0;
    loaded = load_clipboard_metadata(&now, false);
    check(loaded && now.cleared,
            "handle_clipboard_data clears the old metadata when the write fails");
    close(g.inter_appviewer_lock_fd);
}

static void test_failed_restart_exits(void)
{
    static char *argv[] = { "qubes-guid", NULL };
    int status = 0;
    pid_t pid;

    if (access("/usr/bin/qubes-guid", X_OK) == 0) {
        printf("SKIP: restart_guid, /usr/bin/qubes-guid exists here\n");
        return;
    }
    fflush(NULL);
    pid = fork();
    if (pid == 0) {
        restart_argv = argv;
        ghandles.hostname.value = NULL;
        ghandles.inter_appviewer_lock_fd = dup(2);
        restart_guid();
        _exit(42);
    }
    waitpid(pid, &status, 0);
    check(WIFEXITED(status) && WEXITSTATUS(status) == 1,
            "restart_guid exits with status 1 when execv fails");
}

int main(void)
{
    enter_private_run();
    test_clipboard_rpc_retries_waitpid();
    test_policy_fork_failure_closes_sockets();
    test_short_clipboard_read_is_an_error();
    test_random_delay_retries_interrupted_getrandom();
    test_cmdline_keeps_log_level_of_the_config();
    test_failed_copy_clears_the_clipboard();
    test_failed_restart_exits();
    return failures != 0;
}
