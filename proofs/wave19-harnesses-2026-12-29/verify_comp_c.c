#define _GNU_SOURCE 1
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#include "libvchan.h"
#include "qrexec.h"
#include "libqrexec-utils.h"
#include "remote.h"
#include "qubes-gui-protocol.h"
#include "list.h"

struct libvchan {
    int wait_fd;
    int open_state;
    int wait_calls;
    int write_ret;
    int buffer_space;
    uint8_t sent_buf[4096];
    size_t sent_len;
};

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min)
{
    (void)domain;
    (void)port;
    (void)read_min;
    (void)write_min;
    return NULL;
}

libvchan_t *libvchan_client_init(int domain, int port)
{
    (void)domain;
    (void)port;
    return NULL;
}

libvchan_t *libvchan_client_init_async(int domain, int port, int *watch_fd)
{
    (void)domain;
    (void)port;
    (void)watch_fd;
    return NULL;
}

int libvchan_client_init_async_finish(libvchan_t *ctrl, bool blocking)
{
    (void)ctrl;
    (void)blocking;
    return 0;
}

int libvchan_wait(libvchan_t *ctrl)
{
    char c;
    ctrl->wait_calls++;
    if (ctrl->wait_fd >= 0) {
        ssize_t r = read(ctrl->wait_fd, &c, 1);
        (void)r;
    }
    return 0;
}

void libvchan_close(libvchan_t *ctrl)
{
    (void)ctrl;
}

EVTCHN libvchan_fd_for_select(libvchan_t *ctrl)
{
    return ctrl->wait_fd;
}

int libvchan_is_open(libvchan_t *ctrl)
{
    return ctrl->open_state;
}

int libvchan_data_ready(libvchan_t *ctrl)
{
    (void)ctrl;
    return 0;
}

int libvchan_buffer_space(libvchan_t *ctrl)
{
    return ctrl->buffer_space;
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    if (ctrl->write_ret < 0)
        return ctrl->write_ret;
    if (size > sizeof(ctrl->sent_buf) - ctrl->sent_len)
        size = sizeof(ctrl->sent_buf) - ctrl->sent_len;
    if (size > 0 && data != NULL) {
        memcpy(ctrl->sent_buf + ctrl->sent_len, data, size);
        ctrl->sent_len += size;
    }
    return (int)size;
}

int libvchan_send(libvchan_t *ctrl, const void *data, size_t size)
{
    return libvchan_write(ctrl, data, size);
}

int libvchan_read(libvchan_t *ctrl, void *data, size_t size)
{
    (void)ctrl;
    (void)data;
    (void)size;
    return -1;
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size)
{
    (void)ctrl;
    (void)data;
    (void)size;
    return -1;
}

extern void gui_agent_vchan_register_at_eof(void (*new_vchan_at_eof)(void));
extern int gui_agent_write_data(libvchan_t *vchan, char *buf, int size);

struct mock_vm_win {
    uint32_t transient_for;
};

static void test_w19_3_03_transient_for_lifo_replay(void)
{
    struct genlist *windows_list = list_new();
    struct genlist *xside_remote2local = list_new();
    assert(windows_list && xside_remote2local);

    struct mock_vm_win parent_w = { .transient_for = 0 };
    struct mock_vm_win dialog_w = { .transient_for = 0x1001 };

    list_insert(windows_list, 0x1001, &parent_w);
    list_insert(windows_list, 0x1002, &dialog_w);

    assert(windows_list->next->key == 0x1002);
    assert(windows_list->next->next->key == 0x1001);

    int dialog_transient_preserved_forward = 0;
    for (struct genlist *curr = windows_list->next; curr != windows_list; curr = curr->next) {
        struct mock_vm_win *wd = curr->data;
        list_insert(xside_remote2local, curr->key, wd);
        if (wd->transient_for != 0) {
            if (list_lookup(xside_remote2local, wd->transient_for) != NULL)
                dialog_transient_preserved_forward = 1;
        }
    }
    assert(dialog_transient_preserved_forward == 0);

    while (xside_remote2local->next != xside_remote2local)
        list_remove(xside_remote2local->next);

    int dialog_transient_preserved_reverse = 0;
    for (struct genlist *curr = windows_list->prev; curr != windows_list; curr = curr->prev) {
        struct mock_vm_win *wd = curr->data;
        list_insert(xside_remote2local, curr->key, wd);
        if (wd->transient_for != 0) {
            if (list_lookup(xside_remote2local, wd->transient_for) != NULL)
                dialog_transient_preserved_reverse = 1;
        }
    }
    assert(dialog_transient_preserved_reverse == 1);

    while (xside_remote2local->next != xside_remote2local)
        list_remove(xside_remote2local->next);
    while (windows_list->next != windows_list)
        list_remove(windows_list->next);
    free(xside_remote2local);
    free(windows_list);
    printf("[PASS] C1a (W19-3-03): LIFO windows_list forward replay drops WM_TRANSIENT_FOR in xside handle_map\n");
}

static int g_eof_callback_pipe_w = -1;
static void mock_handle_guid_disconnect(void)
{
    const char marker = 'R';
    ssize_t w = write(g_eof_callback_pipe_w, &marker, 1);
    (void)w;
}

static void test_w19_3_03_txrx_eof_exit_after_reconnect(void)
{
    int pfd[2];
    assert(pipe2(pfd, O_CLOEXEC) == 0);

    fflush(stdout);
    pid_t pid = fork();
    assert(pid >= 0);
    if (pid == 0) {
        close(pfd[0]);
        int devnull = open("/dev/null", O_WRONLY);
        if (devnull >= 0) {
            dup2(devnull, STDERR_FILENO);
            close(devnull);
        }
        g_eof_callback_pipe_w = pfd[1];
        gui_agent_vchan_register_at_eof(mock_handle_guid_disconnect);

        struct libvchan disconnected_vchan = {
            .wait_fd = -1,
            .open_state = VCHAN_DISCONNECTED,
            .write_ret = -1,
            .buffer_space = 0,
        };
        char payload = 'X';
        gui_agent_write_data(&disconnected_vchan, &payload, 1);
        _exit(0);
    }

    close(pfd[1]);
    char marker = 0;
    ssize_t r = read(pfd[0], &marker, 1);
    close(pfd[0]);

    int status = 0;
    assert(waitpid(pid, &status, 0) == pid);
    assert(r == 1 && marker == 'R');
    assert(WIFEXITED(status) && WEXITSTATUS(status) == 1);
    printf("[PASS] C1b (W19-3-03): gui-agent handle_vchan_error() executes errx(1) after vchan_at_eof() reconnect returns\n");
}

struct one_biased_qubes_pixmap {
    size_t pages;
    uint32_t refcount;
    bool unshared;
};

static void sim_free_pixmap_private(struct one_biased_qubes_pixmap *priv)
{
    if (priv->refcount == 0) {
        priv->unshared = true;
    } else {
        priv->refcount--;
    }
}

static void sim_pixmap_add_to_list(struct genlist *queue, struct one_biased_qubes_pixmap *priv)
{
    priv->refcount++;
    struct genlist *q = list_insert(queue, 0, priv);
    assert(q != NULL);
}

static void sim_pixmap_remove_list_head(struct genlist *queue)
{
    struct genlist *prev = queue->prev;
    if (queue == prev)
        return;
    sim_free_pixmap_private(prev->data);
    list_remove(prev);
}

static size_t sim_dump_window_grant_refs(struct genlist *queue,
                                         struct one_biased_qubes_pixmap *priv,
                                         uint32_t width, uint32_t height)
{
    sim_pixmap_add_to_list(queue, priv);
    if (width > MAX_WINDOW_WIDTH || height > MAX_WINDOW_HEIGHT ||
        priv->pages > MAX_GRANT_REFS_COUNT) {
        return 0;
    }
    return MSG_WINDOW_DUMP_HDR_LEN + priv->pages * SIZEOF_GRANT_REF;
}

static void test_w19_3_04_window_dump_ack_fifo_desync(void)
{
    struct genlist queue = { .key = 0, .data = NULL, .next = &queue, .prev = &queue };
    struct one_biased_qubes_pixmap priv_oversized = { .pages = 1600, .refcount = 0, .unshared = false };
    struct one_biased_qubes_pixmap priv_normal = { .pages = 469, .refcount = 0, .unshared = false };

    size_t len1 = sim_dump_window_grant_refs(&queue, &priv_oversized, MAX_WINDOW_WIDTH + 1, 100);
    assert(len1 == 0);
    assert(priv_oversized.refcount == 1);

    sim_free_pixmap_private(&priv_oversized);
    assert(priv_oversized.unshared == false);

    size_t len2 = sim_dump_window_grant_refs(&queue, &priv_normal, 800, 600);
    assert(len2 > 0);
    sim_pixmap_remove_list_head(&queue);
    assert(priv_oversized.unshared == true);

    sim_free_pixmap_private(&priv_normal);
    assert(priv_normal.unshared == false);
    assert(queue.prev != &queue && queue.prev->data == &priv_normal);

    sim_pixmap_remove_list_head(&queue);
    assert(priv_normal.unshared == true);
    printf("[PASS] C1c (W19-3-04): Pre-validation xf86_qubes_pixmap_add_to_list desynchronizes MSG_WINDOW_DUMP_ACK FIFO\n");
}

static void test_w19_3_05_vchan_timeout_and_logger_fd(void)
{
    int evt_pipe[2];
    assert(pipe2(evt_pipe, O_CLOEXEC | O_NONBLOCK) == 0);
    assert(write(evt_pipe[1], "!", 1) == 1);

    struct libvchan srv_vchan = {
        .wait_fd = evt_pipe[0],
        .open_state = VCHAN_WAITING,
        .wait_calls = 0,
        .write_ret = 0,
        .buffer_space = 65536,
    };

    int wait_rc = qubes_wait_for_vchan_connection_with_timeout(&srv_vchan, evt_pipe[0], true, 5);
    assert(wait_rc == 0);
    assert(srv_vchan.wait_calls == 1);
    assert(libvchan_is_open(&srv_vchan) == VCHAN_WAITING);
    assert(!libvchan_is_open(&srv_vchan) == 0);

    close(evt_pipe[0]);
    close(evt_pipe[1]);
    printf("[PASS] C2a (W19-3-05): qubes_wait_for_vchan_connection_with_timeout returns 0 while server is VCHAN_WAITING (2)\n");

    int fake_stdin_pipe[2];
    int stderr_pipe[2];
    assert(pipe2(fake_stdin_pipe, O_CLOEXEC | O_NONBLOCK) == 0);
    assert(pipe2(stderr_pipe, O_CLOEXEC | O_NONBLOCK) == 0);

    const char *err_msg = "legacy-cmd-stderr-leak";
    assert(write(stderr_pipe[1], err_msg, strlen(err_msg)) == (ssize_t)strlen(err_msg));
    close(stderr_pipe[1]);

    int saved_fd0 = dup(STDIN_FILENO);
    assert(saved_fd0 >= 0);
    assert(dup2(fake_stdin_pipe[1], STDIN_FILENO) == STDIN_FILENO);

    struct process_io_request zero_initialized_req = { 0 };
    assert(zero_initialized_req.logger_fd == 0);

    struct libvchan data_vchan = {
        .wait_fd = -1,
        .open_state = VCHAN_CONNECTED,
        .write_ret = 0,
        .buffer_space = 4096,
    };
    char chunk_storage[512];
    struct buffer remote_buffer = { .data = chunk_storage, .buflen = (int)sizeof(chunk_storage) };
    struct prefix_data empty = { .data = NULL, .len = 0 };

    int h_rc = handle_input_v2(&data_vchan, stderr_pipe[0], MSG_DATA_STDERR,
                               &empty, &remote_buffer, zero_initialized_req.logger_fd);
    assert(dup2(saved_fd0, STDIN_FILENO) == STDIN_FILENO);
    close(saved_fd0);
    close(fake_stdin_pipe[1]);
    close(stderr_pipe[0]);

    assert(h_rc == REMOTE_EOF);
    char leaked_to_fd0[64] = { 0 };
    ssize_t got = read(fake_stdin_pipe[0], leaked_to_fd0, sizeof(leaked_to_fd0) - 1);
    close(fake_stdin_pipe[0]);
    assert(got == (ssize_t)strlen(err_msg));
    assert(strcmp(leaked_to_fd0, err_msg) == 0);
    printf("[PASS] C2b (W19-3-05): Zero-initialized req.logger_fd == 0 duplicates non-RPC stderr into FD 0\n");

    struct qrexec_parsed_command *rpc_cmd =
        parse_qubes_rpc_command("user:QUBESRPC qubes.Filecopy+ vm1", true);
    assert(rpc_cmd != NULL);
    assert(strcmp(rpc_cmd->username, "user") == 0);
    assert(strcmp(rpc_cmd->service_name, "qubes.Filecopy") == 0);
    assert(strcmp(rpc_cmd->source_domain, "vm1") == 0);
    assert(qrexec_cmd_use_fork_server(rpc_cmd) == true);
    rpc_cmd->send_service_descriptor = false;
    assert(qrexec_cmd_use_fork_server(rpc_cmd) == false);
    destroy_qrexec_parsed_command(rpc_cmd);

    struct qrexec_parsed_command *bad_cmd =
        parse_qubes_rpc_command("user:QUBESRPC +badarg vm1", true);
    assert(bad_cmd == NULL);
    printf("[PASS] C2c (W19-3-CLEAN-01/02): parse_qubes_rpc_command and qrexec_cmd_use_fork_server invariants hold\n");
}

int main(void)
{
    setup_logging("verify_comp_c");
    test_w19_3_03_transient_for_lifo_replay();
    test_w19_3_03_txrx_eof_exit_after_reconnect();
    test_w19_3_04_window_dump_ack_fifo_desync();
    test_w19_3_05_vchan_timeout_and_logger_fd();
    printf("ALL C COMPOSITIONAL INVARIANT TESTS PASSED\n");
    return 0;
}
