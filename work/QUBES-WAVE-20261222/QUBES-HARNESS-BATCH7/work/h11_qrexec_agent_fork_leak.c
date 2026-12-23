#define _GNU_SOURCE 1
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <unistd.h>

extern pid_t __real_fork(void);
static int g_inject_fork_eagain = 0;
static int g_fork_fail_count = 0;

pid_t __wrap_fork(void) {
    if (g_inject_fork_eagain) {
        g_fork_fail_count++;
        errno = EAGAIN;
        return -1;
    }
    return __real_fork();
}

#define main qrexec_agent_real_main
#include AGENT_C_PATH
#undef main

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d; (void)p; (void)r; (void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d; (void)p; return NULL; }
libvchan_t *libvchan_client_init_async(int d, int p, int *wf) { (void)d; (void)p; (void)wf; return NULL; }
int libvchan_client_init_async_finish(libvchan_t *c, bool b) { (void)c; (void)b; return -1; }
int libvchan_is_open(libvchan_t *c) { return c ? c->is_open : 0; }
void libvchan_close(libvchan_t *c) { if (c) c->is_open = 0; }
int libvchan_read(libvchan_t *c, void *d, size_t s) { (void)c; (void)d; (void)s; return -1; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { (void)c; (void)d; (void)s; return -1; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 65536; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return 0; }

static int g_expect_term_payload = 0;
int libvchan_send(libvchan_t *c, const void *d, size_t s) {
    if (!c) return -1;
    c->send_calls++;
    if (s == sizeof(struct msg_header)) {
        const struct msg_header *h = (const struct msg_header *)d;
        if (h->type == MSG_CONNECTION_TERMINATED) {
            c->terminated_msgs_sent++;
            g_expect_term_payload = 1;
        }
    } else if (g_expect_term_payload && s == sizeof(struct exec_params)) {
        const struct exec_params *p = (const struct exec_params *)d;
        c->last_terminated_domain = p->connect_domain;
        c->last_terminated_port = p->connect_port;
        g_expect_term_payload = 0;
    }
    return (int)s;
}
int libvchan_write(libvchan_t *c, const void *d, size_t s) { return libvchan_send(c, d, s); }

static int count_leaked_minus1_slots(void) {
    int n = 0;
    for (int i = 0; i < MAX_FDS; i++) {
        if (connection_info[i].pid == -1 && connection_info[i].fd == -1)
            n++;
    }
    return n;
}

static int count_free_slots(void) {
    int n = 0;
    for (int i = 0; i < MAX_FDS; i++) {
        if (connection_info[i].pid == 0)
            n++;
    }
    return n;
}

int main(void) {
    libvchan_t mock_ctrl;
    memset(&mock_ctrl, 0, sizeof(mock_ctrl));
    mock_ctrl.is_open = 1;
    ctrl_vchan = &mock_ctrl;
    memset(connection_info, 0, sizeof(connection_info));

    struct qrexec_parsed_command cmd;
    memset(&cmd, 0, sizeof(cmd));
    cmd.username = "user";
    cmd.command = "QUBESRPC qubes.UpdatesProxy+ victim";
    cmd.nogui = true;
    cmd.send_service_descriptor = false;

    bool use_fs = qrexec_cmd_use_fork_server(&cmd);
    printf("1. qrexec_cmd_use_fork_server(skip-service-descriptor=true) = %d (expected 0 -> direct handle_new_process)\n", (int)use_fs);
    assert(!use_fs);

    g_inject_fork_eagain = 1;

    struct {
        struct exec_params hdr;
        char cmdline[64];
    } req;
    memset(&req, 0, sizeof(req));
    strcpy(req.cmdline, "user:QUBESRPC qubes.UpdatesProxy+ srcvm");

    req.hdr.connect_domain = 5;
    req.hdr.connect_port = 513;
    handle_server_exec_request_do(MSG_EXEC_CMDLINE, &cmd, &req.hdr);

    printf("2. After 1 failed fork(): fork_fails=%d slot0={pid=%d, fd=%d, dom=%d, port=%d} MSG_CONNECTION_TERMINATED_sent=%d\n",
           g_fork_fail_count, (int)connection_info[0].pid, connection_info[0].fd,
           connection_info[0].connect_domain, connection_info[0].connect_port,
           mock_ctrl.terminated_msgs_sent);
    assert(g_fork_fail_count == 1);
    assert(connection_info[0].pid == -1);
    assert(connection_info[0].fd == -1);
    assert(connection_info[0].connect_domain == 5 && connection_info[0].connect_port == 513);
    assert(mock_ctrl.terminated_msgs_sent == 0);

    reap_children();
    int pollable = 0;
    for (int i = 0; i < MAX_FDS; i++) {
        if (connection_info[i].fd != -1 && connection_info[i].pid != 0)
            pollable++;
    }
    printf("3. After reap_children(): leaked_minus1_slots=%d free_slots=%d pollable_slots=%d MSG_CONNECTION_TERMINATED_sent=%d\n",
           count_leaked_minus1_slots(), count_free_slots(), pollable, mock_ctrl.terminated_msgs_sent);
    assert(count_leaked_minus1_slots() == 1);
    assert(count_free_slots() == MAX_FDS - 1);
    assert(pollable == 0);
    assert(mock_ctrl.terminated_msgs_sent == 0);

    for (int k = 1; k < MAX_FDS; k++) {
        req.hdr.connect_domain = 5;
        req.hdr.connect_port = 513 + k;
        handle_server_exec_request_do(MSG_EXEC_CMDLINE, &cmd, &req.hdr);
    }
    reap_children();
    printf("4. After %d failed fork() calls: leaked_minus1_slots=%d free_slots=%d MSG_CONNECTION_TERMINATED_sent=%d\n",
           MAX_FDS, count_leaked_minus1_slots(), count_free_slots(), mock_ctrl.terminated_msgs_sent);
    assert(count_leaked_minus1_slots() == MAX_FDS);
    assert(count_free_slots() == 0);
    assert(mock_ctrl.terminated_msgs_sent == 0);

    g_inject_fork_eagain = 0;
    register_vchan_connection(12345, 77, 0, 900);
    int found_healthy = find_connection(12345);
    printf("5. After lifting fork() failure: register_vchan_connection(12345, fd=77, dom=0, port=900) -> find_connection(12345)=%d (PERMANENTLY WEDGED!)\n",
           found_healthy);
    assert(found_healthy == -1);

    printf("PASS [%s]: Q44-G-0024-01 REPRODUCED (ASan+UBSan clean)\n", TREE_TAG);
    return 0;
}
