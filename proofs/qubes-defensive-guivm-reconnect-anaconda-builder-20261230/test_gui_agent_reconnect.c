/*
 * Checks how qubes-gui (gui-agent/vmside.c) behaves when the gui-daemon
 * reconnects. The real vmside.c and txrx-vchan.c are compiled into this
 * program. Only libvchan and the few Xlib calls on the replay path are
 * replaced by stand-ins, so no Xen and no X server are needed.
 *
 * Build, from a checkout of qubes-gui-agent-linux (see verify.sh):
 *   gcc -Wall -Wextra -Werror -fsanitize=address,undefined -g -O1 \
 *       -U_FORTIFY_SOURCE -I<tree>/gui-agent -I<tree>/include \
 *       -I<vchan-xen>/vchan -I<gui-common>/include \
 *       $(pkg-config --cflags dbus-1 libpng) \
 *       test_gui_agent_reconnect.c <tree>/gui-agent/{txrx-vchan,list,error,encoding,clipboard-png}.c \
 *       -Wl,--wrap=open -Wl,--wrap=close \
 *       -lX11 -lXdamage -lXcomposite -lXcursor -lXfixes -lunistring -lpng
 *
 * Every check runs in a child process, because the code under test may exit.
 */
#define _GNU_SOURCE
#define main gui_agent_main
#include "vmside.c"
#undef main

#include <setjmp.h>
#include <stdarg.h>

/* Only present once the agent can resume the main loop after a reconnect.
 * The weak reference lets the same test run against the older code. */
extern void vchan_register_restart_point(sigjmp_buf *) __attribute__((weak));

#define EXIT_NULL_DEREF 77

#define CHECK(cond, ...) do { \
        if (!(cond)) { \
            fprintf(stderr, "check failed: " __VA_ARGS__); \
            fputc('\n', stderr); \
            _exit(3); \
        } \
    } while (0)

/* ------------------------------------------------------------- libvchan */

struct libvchan {
    int open_state;
    int fail_io;
    unsigned char rx[256];
    size_t rx_len, rx_pos;
    unsigned char tx[8192];
    size_t tx_len;
};

static struct libvchan *servers[4]; /* what libvchan_server_init returns, in order */
static size_t servers_used;

libvchan_t *libvchan_server_init(int domain, int port, size_t rmin, size_t wmin)
{
    (void)domain; (void)port; (void)rmin; (void)wmin;
    return servers[servers_used++];
}

void libvchan_close(libvchan_t *ctrl)
{
    ctrl->open_state = VCHAN_DISCONNECTED;
}

int libvchan_is_open(libvchan_t *ctrl)
{
    /* the real function reads a field of ctrl */
    if (!ctrl)
        _exit(EXIT_NULL_DEREF);
    return ctrl->open_state;
}

int libvchan_wait(libvchan_t *ctrl)
{
    (void)ctrl;
    return 0;
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    if (ctrl->fail_io)
        return -1;
    CHECK(ctrl->tx_len + size <= sizeof(ctrl->tx), "mock tx buffer full");
    memcpy(ctrl->tx + ctrl->tx_len, data, size);
    ctrl->tx_len += size;
    return (int)size;
}

int libvchan_send(libvchan_t *ctrl, const void *data, size_t size)
{
    return libvchan_write(ctrl, data, size);
}

int libvchan_read(libvchan_t *ctrl, void *data, size_t size)
{
    if (ctrl->fail_io || ctrl->rx_pos >= ctrl->rx_len)
        return -1;
    if (size > ctrl->rx_len - ctrl->rx_pos)
        size = ctrl->rx_len - ctrl->rx_pos;
    memcpy(data, ctrl->rx + ctrl->rx_pos, size);
    ctrl->rx_pos += size;
    return (int)size;
}

int libvchan_data_ready(libvchan_t *ctrl)
{
    return (int)(ctrl->rx_len - ctrl->rx_pos);
}

int libvchan_buffer_space(libvchan_t *ctrl)
{
    return (int)(sizeof(ctrl->tx) - ctrl->tx_len);
}

EVTCHN libvchan_fd_for_select(libvchan_t *ctrl)
{
    (void)ctrl;
    return -1;
}

libvchan_t *libvchan_client_init(int domain, int port)
{
    (void)domain; (void)port;
    return NULL;
}

libvchan_t *libvchan_client_init_async(int domain, int port, EVTCHN *watch_fd)
{
    (void)domain; (void)port; (void)watch_fd;
    return NULL;
}

int libvchan_client_init_async_finish(libvchan_t *ctrl, bool blocking)
{
    (void)ctrl; (void)blocking;
    return 0;
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size)
{
    return libvchan_read(ctrl, data, size);
}

void libvchan_set_blocking(libvchan_t *ctrl, bool blocking)
{
    (void)ctrl; (void)blocking;
}

/* What gui-daemon sends to a new connection: its protocol version and the
 * X configuration, which the agent discards. */
static struct libvchan *new_vchan(int open_state)
{
    static struct libvchan pool[4];
    static size_t used;
    struct libvchan *v = &pool[used++];
    uint32_t version = PROTOCOL_VERSION;
    struct msg_xconf xconf;

    CHECK(used <= 4, "mock vchan pool exhausted");
    memset(&xconf, 0, sizeof(xconf));
    v->open_state = open_state;
    memcpy(v->rx, &version, sizeof(version));
    memcpy(v->rx + sizeof(version), &xconf, sizeof(xconf));
    v->rx_len = sizeof(version) + sizeof(xconf);
    return v;
}

/* ----------------------------------------------------------------- Xlib */

#define ROOT_WINDOW 0x500

Status XGetWindowAttributes(Display *display, Window w,
                            XWindowAttributes *attr)
{
    (void)display; (void)w;
    memset(attr, 0, sizeof(*attr));
    attr->width = 100;
    attr->height = 100;
    attr->map_state = IsViewable;
    return 1;
}

Status XQueryTree(Display *display, Window w, Window *root, Window *parent,
                  Window **children, unsigned int *nchildren)
{
    (void)display; (void)w;
    *root = ROOT_WINDOW;
    *parent = ROOT_WINDOW;
    *children = NULL;
    *nchildren = 0;
    return 1;
}

static Window transient_parent[2][2]; /* {window, its transient_for} */

Status XGetTransientForHint(Display *display, Window w, Window *prop_window)
{
    (void)display;
    for (size_t i = 0; i < 2; i++) {
        if (transient_parent[i][0] == w && transient_parent[i][1]) {
            *prop_window = transient_parent[i][1];
            return 1;
        }
    }
    return 0;
}

/* no property is set on any window */
int XGetWindowProperty(Display *display, Window w, Atom property,
                       long offset, long length, Bool delete, Atom req_type,
                       Atom *actual_type, int *actual_format,
                       unsigned long *nitems, unsigned long *bytes_after,
                       unsigned char **prop)
{
    (void)display; (void)w; (void)property; (void)offset; (void)length;
    (void)delete; (void)req_type;
    *actual_type = None;
    *actual_format = 0;
    *nitems = 0;
    *bytes_after = 0;
    *prop = NULL;
    return BadWindow;
}

Status XGetWMName(Display *display, Window w, XTextProperty *text_prop)
{
    (void)display; (void)w; (void)text_prop;
    return 0;
}

Status XGetWMNormalHints(Display *display, Window w, XSizeHints *hints,
                         long *supplied)
{
    (void)display; (void)w; (void)hints; (void)supplied;
    return 0;
}

Status XGetClassHint(Display *display, Window w, XClassHint *hint)
{
    (void)display; (void)w; (void)hint;
    return 0;
}

/* -------------------------------------------------- open() and close() */

static char status_file_path[256];
static int close_ebadf_count;

int __real_open(const char *path, int flags, ...);
int __real_close(int fd);

int __wrap_open(const char *path, int flags, ...)
{
    mode_t mode = 0;

    if (flags & O_CREAT) {
        va_list ap;
        va_start(ap, flags);
        mode = va_arg(ap, mode_t);
        va_end(ap);
    }
    if (!strcmp(path, STATUS_FILE_PATH))
        path = status_file_path;
    return __real_open(path, flags, mode);
}

int __wrap_close(int fd)
{
    int ret = __real_close(fd);

    if (ret == -1 && errno == EBADF)
        close_ebadf_count++;
    return ret;
}

/* ---------------------------------------------------------------- tests */

/* Pretend to be qubes_drv answering the commands of the replay: '0' for
 * every command, followed by an empty window dump for 'W'. */
static void fake_qubes_drv(Ghandles *g, int nwindows)
{
    int sv[2];
    size_t no_dump = 0;
    char ok = '0';

    CHECK(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0, "socketpair");
    g->xserver_fd = sv[0];
    CHECK(write(sv[1], &ok, 1) == 1, "write");
    for (int i = 0; i < nwindows; i++) {
        CHECK(write(sv[1], &ok, 1) == 1, "write");
        CHECK(write(sv[1], &no_dump, sizeof(no_dump)) == sizeof(no_dump),
              "write");
    }
}

static void add_window(XID w)
{
    struct window_data *wd = calloc(1, sizeof(*wd));

    CHECK(wd && list_insert(windows_list, w, wd), "add_window");
}

struct sent_msg {
    uint32_t type;
    uint32_t window;
    uint32_t transient_for; /* MSG_MAP only */
};

static size_t parse_tx(const struct libvchan *v, size_t pos,
                       struct sent_msg *out, size_t max)
{
    size_t n = 0;

    while (pos + sizeof(struct msg_hdr) <= v->tx_len && n < max) {
        struct msg_hdr hdr;

        memcpy(&hdr, v->tx + pos, sizeof(hdr));
        pos += sizeof(hdr);
        CHECK(pos + hdr.untrusted_len <= v->tx_len, "truncated message");
        out[n].type = hdr.type;
        out[n].window = hdr.window;
        out[n].transient_for = 0;
        if (hdr.type == MSG_MAP) {
            struct msg_map_info map_info;

            CHECK(hdr.untrusted_len == sizeof(map_info), "MSG_MAP length");
            memcpy(&map_info, v->tx + pos, sizeof(map_info));
            out[n].transient_for = map_info.transient_for;
        }
        pos += hdr.untrusted_len;
        n++;
    }
    return n;
}

/* A dialog created after its parent must reach the new gui-daemon after it,
 * or the daemon cannot resolve the transient-for hint. */
static void check_replay_sends_parent_first(void)
{
    Ghandles g;
    struct sent_msg msgs[32];
    size_t n;
    int parent_created = 0, dialog_mapped = 0;

    memset(&g, 0, sizeof(g));
    g.root_win = ROOT_WINDOW;
    g.vchan = new_vchan(VCHAN_CONNECTED);
    windows_list = list_new();
    add_window(0x1001);            /* the parent is created first */
    add_window(0x1002);            /* then the dialog, put at the front */
    transient_parent[0][0] = 0x1002;
    transient_parent[0][1] = 0x1001;
    fake_qubes_drv(&g, 2);

    send_all_windows_info(&g);

    n = parse_tx(g.vchan, 0, msgs, 32);
    for (size_t i = 0; i < n; i++) {
        if (msgs[i].type == MSG_CREATE && msgs[i].window == 0x1001)
            parent_created = 1;
        if (msgs[i].type == MSG_MAP && msgs[i].window == 0x1002) {
            dialog_mapped = 1;
            CHECK(msgs[i].transient_for == 0x1001,
                  "MSG_MAP of the dialog names the parent");
            CHECK(parent_created,
                  "MSG_MAP of the dialog was sent before MSG_CREATE of its parent");
        }
    }
    CHECK(dialog_mapped, "the dialog was replayed");
    _exit(0);
}

/* The vchan breaks in the middle of a message. The agent reconnects, replays
 * its windows and must carry on with the main loop. */
static Ghandles reconnect_handles;
static sigjmp_buf restart_point;

static void prepare_reconnect(struct libvchan *old, size_t nwindows)
{
    memset(&reconnect_handles, 0, sizeof(reconnect_handles));
    reconnect_handles.root_win = ROOT_WINDOW;
    reconnect_handles.vchan = old;
    windows_list = list_new();
    add_window(0x1001);
    transient_parent[0][0] = 0;
    fake_qubes_drv(&reconnect_handles, (int)nwindows);
    ghandles_for_vchan_reinitialize = &reconnect_handles;
    vchan_register_at_eof(handle_guid_disconnect);
    if (vchan_register_restart_point)
        vchan_register_restart_point(&restart_point);
}

static void check_reconnect_resumes_main_loop(void)
{
    struct libvchan *old = new_vchan(VCHAN_DISCONNECTED);
    struct libvchan *fresh = new_vchan(VCHAN_CONNECTED);
    struct sent_msg msgs[32];
    char buf[4];

    old->fail_io = 1;
    servers[0] = fresh;
    prepare_reconnect(old, 1);

    if (sigsetjmp(restart_point, 0) == 0) {
        read_data(reconnect_handles.vchan, buf, sizeof(buf));
        CHECK(0, "read_data() returned to its caller after the reconnect");
    }
    CHECK(reconnect_handles.vchan == fresh, "agent uses the new vchan");
    CHECK(parse_tx(fresh, sizeof(uint32_t), msgs, 32) >= 2,
          "windows were replayed");
    _exit(0);
}

/* The new connection breaks during the replay. The agent connects once more
 * and still resumes the main loop. */
static void check_reconnect_survives_second_disconnect(void)
{
    struct libvchan *old = new_vchan(VCHAN_DISCONNECTED);
    struct libvchan *broken = new_vchan(VCHAN_DISCONNECTED);
    struct libvchan *fresh = new_vchan(VCHAN_CONNECTED);
    struct sent_msg msgs[32];
    char buf[4];

    old->fail_io = 1;
    broken->rx_len = sizeof(uint32_t) - 1;
    servers[0] = broken;
    servers[1] = fresh;
    prepare_reconnect(old, 1);

    if (sigsetjmp(restart_point, 0) == 0) {
        read_data(reconnect_handles.vchan, buf, sizeof(buf));
        CHECK(0, "read_data() returned to its caller after the reconnect");
    }
    CHECK(reconnect_handles.vchan == fresh, "agent uses the last vchan");
    CHECK(parse_tx(fresh, sizeof(uint32_t), msgs, 32) >= 2,
          "windows were replayed on the last vchan");
    _exit(0);
}

static void leave_by_jump(void)
{
    siglongjmp(restart_point, 1);
}

/* A clipboard that the restart cuts short must leave the old one in place.
 * The test leaves the read with its own jump, so it needs no agent support
 * for jumping. */
static void check_interrupted_clipboard_keeps_old_one(void)
{
    struct libvchan *old = new_vchan(VCHAN_DISCONNECTED);

    memset(old->rx, 'x', 4);
    old->rx_len = 4;
    memset(&reconnect_handles, 0, sizeof(reconnect_handles));
    reconnect_handles.vchan = old;
    reconnect_handles.clipboard_data = (unsigned char *)strdup("old");
    reconnect_handles.clipboard_data_len = 3;
    vchan_register_at_eof(leave_by_jump);

    if (sigsetjmp(restart_point, 0) == 0) {
        handle_clipboard_data(&reconnect_handles, 0, 16);
        CHECK(0, "handle_clipboard_data() returned after the interruption");
    }
    CHECK(reconnect_handles.clipboard_data_len == 3 &&
          !strcmp((char *)reconnect_handles.clipboard_data, "old"),
          "the old clipboard was replaced by a partial one");
    _exit(0);
}

/* libvchan_server_init() failing must end the agent with an error message,
 * not with a NULL pointer dereference. */
static void check_reconnect_survives_server_init_failure(void)
{
    Ghandles g;

    memset(&g, 0, sizeof(g));
    g.vchan = new_vchan(VCHAN_DISCONNECTED);
    servers[0] = NULL;
    ghandles_for_vchan_reinitialize = &g;
    handle_guid_disconnect();
    CHECK(0, "handle_guid_disconnect() returned without a vchan");
}

static void check_status_file_closed_once(void)
{
    char content[32] = "";
    FILE *f;

    close_ebadf_count = 0;

    write_status_file("connected\n");

    f = fopen(status_file_path, "r");
    CHECK(f != NULL, "status file exists");
    CHECK(fgets(content, sizeof(content), f) != NULL, "status file content");
    fclose(f);
    CHECK(!strcmp(content, "connected\n"), "status file content is right");
    CHECK(close_ebadf_count == 0,
          "write_status_file() closed a descriptor that was already closed");
    _exit(0);
}

/* ---------------------------------------------------------------- runner */

static int failures;

static void run(const char *name, void (*fn)(void), int expected_exit)
{
    pid_t pid;
    int status;

    fflush(stdout);
    pid = fork();
    if (pid < 0)
        err(2, "fork");
    if (pid == 0) {
        fn();
        _exit(0);
    }
    if (waitpid(pid, &status, 0) != pid)
        err(2, "waitpid");
    if (WIFEXITED(status) && WEXITSTATUS(status) == expected_exit) {
        printf("[PASS] %s\n", name);
        return;
    }
    failures++;
    if (WIFSIGNALED(status))
        printf("[FAIL] %s: killed by signal %d\n", name, WTERMSIG(status));
    else if (WEXITSTATUS(status) == EXIT_NULL_DEREF)
        printf("[FAIL] %s: dereferenced a NULL vchan\n", name);
    else
        printf("[FAIL] %s: exit status %d, wanted %d\n", name,
               WEXITSTATUS(status), expected_exit);
}

int main(void)
{
    char dir[] = "/tmp/gui-agent-test-XXXXXX";

    if (!mkdtemp(dir))
        err(2, "mkdtemp");
    snprintf(status_file_path, sizeof(status_file_path), "%s/status", dir);

    run("replay sends a parent window before its dialog",
        check_replay_sends_parent_first, 0);
    run("agent keeps running after the gui-daemon reconnects",
        check_reconnect_resumes_main_loop, 0);
    run("agent keeps running when the new connection breaks too",
        check_reconnect_survives_second_disconnect, 0);
    run("a clipboard cut short by the restart leaves the old one",
        check_interrupted_clipboard_keeps_old_one, 0);
    run("agent exits with an error when the vchan cannot be recreated",
        check_reconnect_survives_server_init_failure, 1);
    run("status file descriptor is closed once",
        check_status_file_closed_once, 0);
    unlink(status_file_path);
    rmdir(dir);
    if (failures)
        printf("%d check(s) failed\n", failures);
    else
        printf("all checks passed\n");
    return failures ? 1 : 0;
}
