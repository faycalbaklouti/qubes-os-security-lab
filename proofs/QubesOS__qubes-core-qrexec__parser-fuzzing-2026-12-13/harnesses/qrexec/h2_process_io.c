/*
 * qrexec-fuzz H2: the data-stream path every qrexec call runs through, fed by a
 * hostile peer on the data vchan and an adversarial local scheduler:
 * handle_agent_handshake() (dom0 qrexec-client side) or handle_handshake()
 * (qrexec-agent side), then qrexec_process_io() with handle_remote_data_v2(),
 * handle_input_v2(), write_stdin()/flush_client_data() and buffer.c.
 * Oracles: ASan/UBSan, the fd model in u21fuzz.c (use after close, double
 * close) and a ppoll() budget for livelocks.  Leak checking is off for this
 * target: each call runs in a short-lived process that exits afterwards.
 * Input: u16 LE length of the decision stream, the decision stream, then the
 * peer's bytes on the data vchan.
 */
#include "fuzz.h"
#include "libqrexec-utils.h"
#include "qrexec-daemon-common.h"

int handle_handshake(libvchan_t *ctrl);
const bool qrexec_is_fork_server = false;

_Noreturn void handle_vchan_error(const char *op)
{
    (void)op;
    fuzz_exit(1);
}

_Noreturn void do_exec(const char *prog, const char *cmd, const char *user)
{
    (void)prog; (void)cmd; (void)user;
    fuzz_exit(127);
}

static uint8_t local_out[256 * 512];
static uint8_t local_err[256 * 512];
static const char prefix_src[] = "prefix-data-sent-before-local-output-0123456789abcdefghijklmnop";

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    static volatile sig_atomic_t sigchld, sigusr1;

    if (size < 4)
        return 0;
    size_t dlen = (size_t)(data[0] | (data[1] << 8));
    const uint8_t *p = data + 2;
    size_t n = size - 2;
    if (dlen > n)
        dlen = n;
    u21_dec_init(p, dlen);
    const uint8_t *vdata = p + dlen;
    size_t vlen = n - dlen;

    uint8_t c1 = u21_dec_u8(0), c2 = u21_dec_u8(0);
    bool is_service = c1 & 1;
    bool agent_side = c2 & 1;
    pid_t local_pid = (c1 & 2) ? 0 : 4242;
    bool single = (c1 & 4) || (is_service && local_pid == 0);
    bool inherited = !is_service && !single && (c2 & 2);
    int stdin_fd = inherited ? 1 : 100;
    int stdout_fd = single ? stdin_fd : (inherited ? 0 : 101);
    int stderr_fd = (is_service && local_pid != 0 && (c1 & 8)) ? 102 : -1;
    bool rep_out = c1 & 16, rep_err = c1 & 32;
    bool eof_in = c1 & 64, eof_out = c1 & 128;
    size_t prefix_len = (size_t)((c2 >> 2) & 63);
    size_t out_len = (size_t)u21_dec_u8(0) * 512;
    size_t err_len = (size_t)u21_dec_u8(0) * 512;

    memset(local_out, 'o', sizeof(local_out));
    memset(local_err, 'e', sizeof(local_err));
    u21_lfd_reset();
    u21_lfd_add(stdin_fd, single || (c2 & 0x80), local_out, single ? out_len : 0);
    if (!single)
        u21_lfd_add(stdout_fd, (c2 & 0x80) != 0, local_out, out_len);
    if (stderr_fd >= 0)
        u21_lfd_add(stderr_fd, false, local_err, err_len);

    fuzz_file_t *vf = fuzz_file_create(3, vdata, vlen);
    u21_vchan_mode = 1;
    u21_vchan_open = true;
    u21_local_pid = local_pid;
    u21_local_alive = local_pid > 0;
    sigchld = 0;
    sigusr1 = 0;
    u21_sigchld = &sigchld;
    u21_sigusr1 = agent_side ? &sigusr1 : NULL;
    u21_poll_calls = 0;
    u21_socket_mode = 0;
    u21_is_service = is_service;

    struct buffer stdin_buf;
    buffer_init(&stdin_buf);
    char *volatile cmdline = NULL;
    struct qrexec_parsed_command *volatile cmd = NULL;

    u21_exit_armed = true;
    if (setjmp(u21_exit_jmp) == 0) {
        int ver = agent_side ? handle_handshake(vf) : handle_agent_handshake(vf, is_service);
        if (ver >= 0) {
            if (is_service) {
                cmdline = strdup("user:QUBESRPC qubes.U21Test+arg source-vm");
                if (!cmdline)
                    abort();
                cmd = parse_qubes_rpc_command(cmdline, true);
                if (!cmd)
                    abort();
                if (local_pid == 0) {
                    cmd->exit_on_stdin_eof = eof_in;
                    cmd->exit_on_stdout_eof = eof_out;
                }
            }
            struct process_io_request req = { 0 };
            req.vchan = vf;
            req.stdin_buf = &stdin_buf;
            req.stdin_fd = stdin_fd;
            req.stdout_fd = stdout_fd;
            req.stderr_fd = stderr_fd;
            req.logger_fd = -1;
            req.local_pid = local_pid;
            req.is_service = is_service;
            req.replace_chars_stdout = rep_out;
            req.replace_chars_stderr = rep_err;
            req.data_protocol_version = ver;
            req.sigchld = &sigchld;
            req.sigusr1 = u21_sigusr1;
            req.prefix_data.data = prefix_len ? prefix_src : NULL;
            req.prefix_data.len = prefix_len;
            int rc = qrexec_process_io(&req, cmd);
            (void)rc;
        }
    }
    u21_exit_armed = false;
    destroy_qrexec_parsed_command(cmd);
    free(cmdline);
    buffer_free(&stdin_buf);
    u21_free_all_tracked();
    fuzz_file_destroy(vf);
    u21_vchan_mode = 0;
    return 0;
}
