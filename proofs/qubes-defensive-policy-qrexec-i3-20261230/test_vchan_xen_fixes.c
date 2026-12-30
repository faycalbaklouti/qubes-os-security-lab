/* Checks the vchan connect wait and the logger descriptor of qrexec-agent.
 *
 * The real libqrexec/vchan_timeout.c and agent/qrexec-agent-data.c are
 * included below, so the test runs the shipped code against scripted
 * libvchan, poll and process stubs.
 *
 * Build, from a qubes-core-qrexec checkout. VCHAN_DIR holds libvchan.h, for
 * example qubes-core-vchan-xen/vchan:
 *   gcc -std=gnu11 -D_GNU_SOURCE=1 -Wall -Wextra -Werror -O1 -g \
 *       -fsanitize=address,undefined -fno-sanitize-recover=undefined \
 *       -I libqrexec -I agent -I $VCHAN_DIR test_vchan_xen_fixes.c \
 *       libqrexec/{buffer,ioall,log,replace}.c -o test_vchan_xen_fixes
 */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

#include "libqrexec-utils.h"

/* the real wait function, under a name that does not clash with the agent */
#define qubes_wait_for_vchan_connection_with_timeout real_wait_for_vchan
#include "vchan_timeout.c"
#undef qubes_wait_for_vchan_connection_with_timeout

#define handle_handshake real_handle_handshake
#include "qrexec-agent-data.c"
#undef handle_handshake

#define SPIN_LIMIT 1000

static int failures;

#define CHECK(cond, ...)                                                      \
    do {                                                                      \
        if (cond) {                                                           \
            printf("[ok]   %s\n", #cond);                                     \
        } else {                                                              \
            printf("[FAIL] %s: ", #cond);                                     \
            printf(__VA_ARGS__);                                              \
            printf("\n");                                                     \
            failures++;                                                       \
        }                                                                     \
    } while (0)

/* scripted poll: the revents to report, or 0 events for a timeout */
static short scripted_revents;
static int ppoll_calls;

int ppoll(struct pollfd *fds, nfds_t nfds, const struct timespec *tmo,
          const sigset_t *sigmask) {
    (void)nfds;
    (void)tmo;
    (void)sigmask;
    ppoll_calls++;
    if (ppoll_calls > SPIN_LIMIT)
        return 0; /* ends a loop that would otherwise spin forever */
    fds->revents = scripted_revents;
    return 1;
}

/* scripted libvchan: the first is_open answers are taken from the list */
static const int *open_script;
static int open_script_len, open_calls, wait_calls;
static int wait_ret;
static int async_finish_ret = -1;

int libvchan_wait(libvchan_t *ctrl) {
    (void)ctrl;
    wait_calls++;
    return wait_ret;
}

int libvchan_is_open(libvchan_t *ctrl) {
    (void)ctrl;
    int idx = open_calls < open_script_len ? open_calls : open_script_len - 1;
    open_calls++;
    return open_script[idx];
}

int libvchan_client_init_async_finish(libvchan_t *ctrl, bool wait) {
    (void)ctrl;
    (void)wait;
    return async_finish_ret;
}

static void reset(short revents, const int *script, int len) {
    scripted_revents = revents;
    ppoll_calls = 0;
    open_script = script;
    open_script_len = len;
    open_calls = 0;
    wait_calls = 0;
    wait_ret = 0;
    async_finish_ret = -1;
}

static void test_server_wake_up_is_not_a_connection(void) {
    static const int script[] = { VCHAN_WAITING, VCHAN_CONNECTED };
    reset(POLLIN, script, 2);
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == 0, "returned %d", ret);
    CHECK(ppoll_calls == 2,
          "gave up after %d wake up(s) while the client had not connected",
          ppoll_calls);
}

static void test_server_connected_at_first_wake_up(void) {
    static const int script[] = { VCHAN_CONNECTED };
    reset(POLLIN, script, 1);
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == 0, "returned %d", ret);
    CHECK(ppoll_calls == 1, "polled %d times", ppoll_calls);
}

static void test_hangup_does_not_spin(void) {
    static const int script[] = { VCHAN_WAITING };
    reset(POLLHUP, script, 1);
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == -1, "returned %d", ret);
    CHECK(ppoll_calls == 1, "polled %d times on a hung up descriptor",
          ppoll_calls);
}

static void test_server_wait_failure_is_an_error(void) {
    static const int script[] = { VCHAN_DISCONNECTED };
    reset(POLLIN, script, 1);
    wait_ret = -1;
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == -1, "returned %d when the vchan wait failed", ret);
    CHECK(ppoll_calls == 1, "polled %d times", ppoll_calls);
}

static void test_server_disconnected_is_an_error(void) {
    static const int script[] = { VCHAN_DISCONNECTED };
    reset(POLLIN, script, 1);
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == -1, "returned %d for a closed vchan", ret);
    CHECK(ppoll_calls == 1, "polled %d times", ppoll_calls);
}

static void test_server_pollin_hangup_while_waiting_does_not_spin(void) {
    static const int script[] = { VCHAN_WAITING };
    reset(POLLIN | POLLHUP, script, 1);
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == -1, "returned %d", ret);
    CHECK(ppoll_calls == 1, "polled %d times on POLLIN | POLLHUP",
          ppoll_calls);
}

static void test_server_pollin_hangup_when_connected_succeeds(void) {
    static const int script[] = { VCHAN_CONNECTED };
    reset(POLLIN | POLLHUP, script, 1);
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, true, 120);
    CHECK(ret == 0, "returned %d", ret);
    CHECK(ppoll_calls == 1, "polled %d times", ppoll_calls);
}

static void test_client_pollin_hangup_when_connected_succeeds(void) {
    static const int script[] = { VCHAN_WAITING };
    reset(POLLIN | POLLHUP, script, 1);
    async_finish_ret = 0;
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, false, 120);
    CHECK(ret == 0, "returned %d", ret);
    CHECK(ppoll_calls == 1, "polled %d times", ppoll_calls);
}

static void test_client_pollin_hangup_while_connecting_does_not_spin(void) {
    static const int script[] = { VCHAN_WAITING };
    reset(POLLIN | POLLHUP, script, 1);
    async_finish_ret = 1;
    int ret = real_wait_for_vchan((libvchan_t *)&failures, 3, false, 120);
    CHECK(ret == -1, "returned %d", ret);
    CHECK(ppoll_calls == 1, "polled %d times on POLLIN | POLLHUP",
          ppoll_calls);
}

/* stubs for handle_new_process_common() */
static int seen_logger_fd = -2;

libvchan_t *libvchan_client_init_async(int domain, int port, EVTCHN *fd) {
    (void)domain;
    (void)port;
    *fd = 3;
    return (libvchan_t *)&failures;
}

int qubes_wait_for_vchan_connection_with_timeout(
        libvchan_t *conn, int wait_fd, bool is_server, time_t timeout) {
    (void)conn;
    (void)wait_fd;
    (void)is_server;
    (void)timeout;
    return 0;
}

int real_handle_handshake(libvchan_t *ctrl);
int handle_handshake(libvchan_t *ctrl) {
    (void)ctrl;
    return 3;
}

int execute_parsed_qubes_rpc_command(
        struct qrexec_parsed_command *cmd, pid_t *pid, int *stdin_fd,
        int *stdout_fd, int *stderr_fd, struct buffer *stdin_buffer) {
    (void)cmd;
    (void)stdin_buffer;
    *pid = 0;
    *stdin_fd = *stdout_fd = *stderr_fd = -1;
    return 0;
}

int qrexec_process_io(const struct process_io_request *req,
                      const struct qrexec_parsed_command *cmd) {
    (void)cmd;
    seen_logger_fd = req->logger_fd;
    return 0;
}

void libvchan_close(libvchan_t *ctrl) {
    (void)ctrl;
}

/* not reached by the checks, needed to link the agent code */
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl;
    (void)data;
    return (int)size;
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    (void)ctrl;
    (void)data;
    return (int)size;
}

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min,
                                 size_t write_min) {
    (void)domain;
    (void)port;
    (void)read_min;
    (void)write_min;
    return NULL;
}

EVTCHN libvchan_fd_for_select(libvchan_t *ctrl) {
    (void)ctrl;
    return -1;
}

int find_qrexec_service(struct qrexec_parsed_command *cmd, int *socket_fd,
                        struct buffer *stdin_buffer,
                        struct buffer *path_buffer) {
    (void)cmd;
    (void)socket_fd;
    (void)stdin_buffer;
    (void)path_buffer;
    return -1;
}

void fix_fds(int fdin, int fdout, int fderr) {
    (void)fdin;
    (void)fdout;
    (void)fderr;
}

int open_logger(struct qrexec_parsed_command *command, int *pid) {
    (void)command;
    *pid = 0;
    return 9;
}

int send_exit_code(libvchan_t *vchan, int status) {
    (void)vchan;
    (void)status;
    return 0;
}

_Noreturn void do_exec(const char *prog, const char *cmd, const char *user) {
    (void)prog;
    (void)cmd;
    (void)user;
    abort();
}

_Noreturn void handle_vchan_error(const char *op) {
    fprintf(stderr, "vchan error: %s\n", op);
    abort();
}

static void test_command_without_service_has_no_logger_fd(void) {
    struct qrexec_parsed_command cmd;
    memset(&cmd, 0, sizeof(cmd));
    cmd.command = "true";
    cmd.cmdline = "user:true";
    int ret = handle_new_process_common(MSG_EXEC_CMDLINE, 1, 1, &cmd, 0,
                                        "true");
    CHECK(ret == 0, "returned %d", ret);
    CHECK(seen_logger_fd == -1,
          "logger_fd is %d, so stderr is copied into that descriptor",
          seen_logger_fd);
}

int main(void) {
    test_server_wake_up_is_not_a_connection();
    test_server_connected_at_first_wake_up();
    test_hangup_does_not_spin();
    test_server_wait_failure_is_an_error();
    test_server_disconnected_is_an_error();
    test_server_pollin_hangup_while_waiting_does_not_spin();
    test_server_pollin_hangup_when_connected_succeeds();
    test_client_pollin_hangup_when_connected_succeeds();
    test_client_pollin_hangup_while_connecting_does_not_spin();
    test_command_without_service_has_no_logger_fd();
    if (failures) {
        printf("%d check(s) failed\n", failures);
        return 1;
    }
    printf("all checks passed\n");
    return 0;
}
