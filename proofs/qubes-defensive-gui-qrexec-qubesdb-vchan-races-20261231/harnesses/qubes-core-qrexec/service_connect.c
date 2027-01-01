/*
 * Checks how qrexec-daemon pairs a finished policy child with the
 * MSG_SERVICE_CONNECT that the child sent. The test includes the real
 * daemon/qrexec-daemon.c and its real client handlers, forks real children,
 * and replaces only libvchan: whatever the daemon sends to the agent is
 * captured here.
 *
 * For a call between two qubes the child writes MSG_SERVICE_CONNECT to the
 * daemon's socket and exits at once, without waiting for an answer. The
 * daemon needs a few loop iterations to read that message, and it may see
 * the SIGCHLD of the child first.
 */
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>

#define main daemon_main
#include QD_SOURCE
#undef main

static int failures;

#define CHECK(cond, what) do {                                          \
    int ok_ = !!(cond);                                                 \
    printf("%s: %s\n", ok_ ? "ok" : "FAIL", what);                      \
    if (!ok_)                                                           \
        failures++;                                                     \
} while (0)

/* what the daemon sent to the agent */
static unsigned char to_agent[4096];
static size_t to_agent_len;

int libvchan_send(libvchan_t *c, const void *d, size_t s) {
    (void)c;
    if (to_agent_len + s > sizeof(to_agent))
        abort();
    memcpy(to_agent + to_agent_len, d, s);
    to_agent_len += s;
    return s;
}
int libvchan_recv(libvchan_t *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    abort();
}
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    abort();
}
int libvchan_write(libvchan_t *c, const void *d, size_t s) {
    (void)c; (void)d; (void)s;
    abort();
}
int libvchan_wait(libvchan_t *c) { (void)c; abort(); }
void libvchan_close(libvchan_t *c) { (void)c; abort(); }
int libvchan_is_open(libvchan_t *c) { (void)c; return VCHAN_CONNECTED; }
int libvchan_data_ready(libvchan_t *c) { (void)c; abort(); }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 1 << 16; }
EVTCHN libvchan_fd_for_select(libvchan_t *c) { (void)c; abort(); }
libvchan_t *libvchan_client_init(int domain, int port) {
    (void)domain; (void)port;
    abort();
}
libvchan_t *libvchan_client_init_async(int domain, int port, EVTCHN *watch_fd) {
    (void)domain; (void)port; (void)watch_fd;
    abort();
}
int libvchan_client_init_async_finish(libvchan_t *c, bool blocking) {
    (void)c; (void)blocking;
    abort();
}

static const char IDENT[] = "SOCKET42";

static void reset_state(void) {
    int i;

    for (i = 0; i < MAX_CLIENTS; i++) {
        clients[i].state = CLIENT_INVALID;
        policy_pending[i].pid = 0;
        used_vchan_ports[i] = VCHAN_PORT_UNUSED;
        vchan_port_notify_client[i] = VCHAN_PORT_UNUSED;
    }
    policy_pending_max = -1;
    max_client_fd = -1;
    child_exited = 0;
    to_agent_len = 0;
}

/* Like handle_execute_service(): a child that exits with this status. */
static pid_t start_policy_child(int status) {
    pid_t pid = fork();

    if (pid == 0)
        _exit(status);
    assert(pid > 0);
    find_policy_pending_slot();
    policy_pending[0].pid = pid;
    memset(&policy_pending[0].params, 0, sizeof(policy_pending[0].params));
    strcpy(policy_pending[0].params.ident, IDENT);
    policy_pending[0].response_sent = RESPONSE_PENDING;
    return pid;
}

/* Wait until the child has exited, but leave it for reap_children(). */
static void wait_for_exit(pid_t pid) {
    siginfo_t info;

    assert(waitid(P_PID, pid, &info, WEXITED | WNOWAIT) == 0);
    child_exited = 1;
}

/* A client that has said hello and now sends MSG_SERVICE_CONNECT. */
static int connected_client(const char *ident) {
    int sv[2];

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    clients[sv[0]].state = CLIENT_CMDLINE;
    clients[sv[0]].version = QREXEC_PROTOCOL_VERSION;
    if (sv[0] > max_client_fd)
        max_client_fd = sv[0];
    assert(send_service_connect(sv[1], ident, 5, VCHAN_BASE_DATA_PORT + 3));
    close(sv[1]);
    return sv[0];
}

static bool sent_to_agent(uint32_t type) {
    struct msg_header hdr;

    if (to_agent_len < sizeof(hdr))
        return false;
    memcpy(&hdr, to_agent, sizeof(hdr));
    return hdr.type == type;
}

static void pending_slot_free(const char *what) {
    CHECK(policy_pending[0].pid == 0, what);
}

int main(void) {
    pid_t pid;
    int fd;

    vchan = (libvchan_t *)&failures;    /* only handed to the stand-ins above */

    /* normal use: the connection is read before the child is reaped */
    reset_state();
    pid = start_policy_child(0);
    fd = connected_client(IDENT);
    handle_message_from_client(fd);
    CHECK(sent_to_agent(MSG_SERVICE_CONNECT) &&
            clients[fd].state == CLIENT_RUNNING,
          "connect read before the child is reaped: forwarded to the agent");
    wait_for_exit(pid);
    reap_children();
    pending_slot_free("... and the slot is free after the child is reaped");
    terminate_client(fd);

    /* the race: the child is reaped before its connection is read */
    reset_state();
    pid = start_policy_child(0);
    fd = connected_client(IDENT);
    wait_for_exit(pid);
    reap_children();
    handle_message_from_client(fd);
    CHECK(sent_to_agent(MSG_SERVICE_CONNECT) &&
            clients[fd].state == CLIENT_RUNNING,
          "child reaped before the connect is read: forwarded to the agent");
    pending_slot_free("... and the slot is free afterwards");
    if (clients[fd].state != CLIENT_INVALID)
        terminate_client(fd);

    /* a second connect for the same call is still refused */
    fd = connected_client(IDENT);
    to_agent_len = 0;
    handle_message_from_client(fd);
    CHECK(!sent_to_agent(MSG_SERVICE_CONNECT) &&
            clients[fd].state == CLIENT_INVALID,
          "a repeated connect for the same call is refused");

    /* so is a connect for a call that nobody asked for */
    reset_state();
    pid = start_policy_child(0);
    wait_for_exit(pid);
    reap_children();
    fd = connected_client("SOCKET43");
    handle_message_from_client(fd);
    CHECK(!sent_to_agent(MSG_SERVICE_CONNECT) &&
            clients[fd].state == CLIENT_INVALID,
          "a connect with an unknown identifier is refused");

    /* a child that fails before sending the connect: the agent is told */
    reset_state();
    pid = start_policy_child(QREXEC_EXIT_REQUEST_REFUSED);
    wait_for_exit(pid);
    reap_children();
    CHECK(sent_to_agent(MSG_SERVICE_REFUSED),
          "failed child: the agent gets MSG_SERVICE_REFUSED");
    pending_slot_free("... and the slot is free");

    printf("%s\n", failures ? "qrexec-daemon checks FAILED" :
            "qrexec-daemon checks passed");
    return failures != 0;
}
