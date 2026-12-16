/*
 * qrexec-fuzz H1: qrexec-daemon (dom0) parsing control-vchan messages sent by a
 * qube's agent, protocol V2..V4 (upstream OSS-Fuzz stops at V3, so
 * MSG_TRIGGER_SERVICE4 is new here), as message sequences, plus the forked
 * policy child up to the hand-off to the target.  Oracles:
 *  O1 policy-daemon request parses under qrexec_policy_daemon.py's rules to
 *     exactly source/[requested_source]/intended_target/service_and_arg,
 *     source equals the trusted domain name, values use only allowed bytes;
 *  O2 the command line handed to the target round-trips through
 *     parse_qubes_rpc_command() with the same user, service descriptor and
 *     source domain, and nothing after the expected fields.
 * Byte 0: bit0 = take the forked child path, bits1-3 = canned policy reply;
 * byte 1: negotiated protocol version; rest: agent -> daemon vchan stream.
 */
#include "fuzz.h"
#if defined(__has_feature) && __has_feature(address_sanitizer)
#include <sanitizer/lsan_interface.h>
#else
#define __lsan_disable() do { } while (0)
#define __lsan_enable() do { } while (0)
#endif

#define run_qrexec_to_dom0 u21_run_qrexec_to_dom0
#define qrexec_execute_vm u21_qrexec_execute_vm
#define register_exec_func u21_register_exec_func
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-parameter"
#pragma clang diagnostic ignored "-Wunused-variable"
#pragma clang diagnostic ignored "-Wunused-but-set-variable"
#include "qrexec-daemon.c"
#pragma clang diagnostic pop
#undef run_qrexec_to_dom0
#undef qrexec_execute_vm
#undef register_exec_func

void u21_register_exec_func(do_exec_t *func)
{
    if (!func)
        u21_fail("harness: NULL exec function registered");
}

static const char *const responses[] = {
    "result=deny\n",
    "result=allow\ntarget=dom0\nautostart=True\nrequested_target=@adminvm\nuser=DEFAULT\n",
    "result=allow\ntarget=work\nautostart=True\nrequested_target=work\nuser=user\n",
    ("result=allow\ntarget=work\ntarget_uuid=uuid:4c63d4d5-1dfe-4b1b-a4f1-0a1c7f2a7c11\n"
     "autostart=False\nrequested_target=@uuid:4c63d4d5-1dfe-4b1b-a4f1-0a1c7f2a7c11\nuser=user\n"),
    "result=allow\ntarget=dom0\nautostart=True\nrequested_target=dom0\nuser=DEFAULT\n",
};
#define NRESP (sizeof(responses) / sizeof(responses[0]))

static const char *const expected_dom0_tail[NRESP] = {
    NULL, "keyword adminvm", NULL, NULL, "name dom0",
};

static unsigned resp_idx;
static bool have_expected;
static char expected_descr[MAX_SERVICE_NAME_LEN + 2];

static bool only_name_bytes(const char *s, size_t n, const char *extra)
{
    for (size_t i = 0; i < n; i++) {
        unsigned char c = (unsigned char)s[i];
        if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
            (c >= '0' && c <= '9') || c == '_' || c == '-' || c == '.')
            continue;
        if (c && strchr(extra, c))
            continue;
        return false;
    }
    return true;
}

static void o1_check_request(void)
{
    const char *req = u21_req_buf;
    size_t len = u21_req_len;
    bool seen_src = false, seen_rsrc = false, seen_tgt = false, seen_svc = false;

    if (len < 2 || req[len - 1] != '\n' || req[len - 2] != '\n')
        u21_fail("O1: policy request is not terminated by an empty line");
    for (size_t i = 0; i < len; i++) {
        unsigned char c = (unsigned char)req[i];
        if (c != '\n' && (c < 0x21 || c > 0x7e))
            u21_fail("O1: policy request has a byte the daemon cannot decode as ASCII");
    }
    size_t pos = 0;
    while (pos < len) {
        const char *line = req + pos;
        const char *nl = memchr(line, '\n', len - pos);
        size_t ll = (size_t)(nl - line);
        if (ll == 0) {
            if (pos + 1 != len)
                u21_fail("O1: data after the empty line that ends the request");
            break;
        }
        const char *eq = memchr(line, '=', ll);
        if (!eq)
            u21_fail("O1: request line without '='");
        size_t kl = (size_t)(eq - line);
        const char *val = eq + 1;
        size_t vl = ll - kl - 1;
        if (kl == 6 && !memcmp(line, "source", 6)) {
            if (seen_src)
                u21_fail("O1: duplicate source");
            seen_src = true;
            if (vl != strlen(remote_domain_name) || memcmp(val, remote_domain_name, vl))
                u21_fail("O1: source differs from the trusted domain name");
        } else if (kl == 16 && !memcmp(line, "requested_source", 16)) {
            if (seen_rsrc)
                u21_fail("O1: duplicate requested_source");
            seen_rsrc = true;
            if (!only_name_bytes(val, vl, "@:"))
                u21_fail("O1: requested_source has a byte outside the allowed set");
        } else if (kl == 15 && !memcmp(line, "intended_target", 15)) {
            if (seen_tgt)
                u21_fail("O1: duplicate intended_target");
            seen_tgt = true;
            if (!only_name_bytes(val, vl, "@:"))
                u21_fail("O1: intended_target has a byte outside the allowed set");
        } else if (kl == 15 && !memcmp(line, "service_and_arg", 15)) {
            if (seen_svc)
                u21_fail("O1: duplicate service_and_arg");
            seen_svc = true;
            if (vl == 0 || val[0] == '+' || !only_name_bytes(val, vl, "+"))
                u21_fail("O1: service_and_arg empty, starts with '+' or has a forbidden byte");
            if (vl > MAX_SERVICE_NAME_LEN)
                u21_fail("O1: service_and_arg longer than MAX_SERVICE_NAME_LEN");
            memcpy(expected_descr, val, vl);
            expected_descr[vl] = '\0';
            if (!memchr(val, '+', vl))
                strcat(expected_descr, "+");
        } else {
            u21_fail("O1: unexpected key in the policy request");
        }
        pos += ll + 1;
    }
    if (!seen_src || !seen_tgt || !seen_svc)
        u21_fail("O1: required key missing from the policy request");
    have_expected = true;
}

int u21_run_qrexec_to_dom0(const struct service_params *svc_params,
                           int src_domain_id, const char *src_domain_name,
                           char *remote_cmdline, int connection_timeout,
                           bool exit_with_code, const char *prefix_data)
{
    (void)svc_params; (void)connection_timeout; (void)exit_with_code; (void)prefix_data;
    if (!have_expected)
        u21_fail("O2: dom0 command built without a checked policy request");
    if (src_domain_id != remote_domain_id || strcmp(src_domain_name, remote_domain_name))
        u21_fail("O2: source domain changed on the way to dom0");
    if (!expected_dom0_tail[resp_idx])
        u21_fail("O2: dom0 path taken for a VM policy reply");
    struct qrexec_parsed_command *cmd = parse_qubes_rpc_command(remote_cmdline, false);
    if (!cmd || !cmd->service_descriptor)
        u21_fail("O2: dom0 command line does not parse");
    if (strcmp(cmd->service_descriptor, expected_descr))
        u21_fail("O2: service descriptor changed on the way to dom0");
    if (strcmp(cmd->source_domain, remote_domain_name))
        u21_fail("O2: source domain spoofed in the dom0 command line");
    size_t head = strlen("QUBESRPC ") + strlen(expected_descr) + 1 + strlen(remote_domain_name) + 1;
    if (strlen(remote_cmdline) < head || strcmp(remote_cmdline + head, expected_dom0_tail[resp_idx]))
        u21_fail("O2: unexpected fields after the source domain");
    destroy_qrexec_parsed_command(cmd);
    return 0;
}

bool u21_qrexec_execute_vm(const char *target, bool autostart, int remote_id,
                           const char *cmd, size_t service_length, const char *request_id,
                           bool just_exec, bool wait_connection_end, bool use_uuid)
{
    (void)autostart; (void)remote_id; (void)request_id; (void)just_exec; (void)wait_connection_end;
    if (!have_expected)
        u21_fail("O2: VM command built without a checked policy request");
    if (expected_dom0_tail[resp_idx])
        u21_fail("O2: VM path taken for a dom0 policy reply");
    if (service_length != strlen(cmd) + 1)
        u21_fail("O2: service_length does not match the command line");
    if (strcmp(target, use_uuid ? "uuid:4c63d4d5-1dfe-4b1b-a4f1-0a1c7f2a7c11" : "work"))
        u21_fail("O2: target differs from the policy reply");
    struct qrexec_parsed_command *pc = parse_qubes_rpc_command(cmd, true);
    if (!pc || !pc->service_descriptor)
        u21_fail("O2: VM command line does not parse");
    if (strcmp(pc->username, "user"))
        u21_fail("O2: user changed in the VM command line");
    if (strcmp(pc->service_descriptor, expected_descr))
        u21_fail("O2: service descriptor changed in the VM command line");
    if (strcmp(pc->source_domain, remote_domain_name))
        u21_fail("O2: source domain spoofed in the VM command line");
    if (strlen(cmd) != strlen("user:QUBESRPC ") + strlen(expected_descr) + 1 + strlen(remote_domain_name))
        u21_fail("O2: unexpected fields after the source domain");
    destroy_qrexec_parsed_command(pc);
    return true;
}

static void reset_daemon_state(void)
{
    memset(policy_pending, 0, sizeof(policy_pending));
    policy_pending_max = -1;
    for (int i = 0; i < MAX_CLIENTS; i++) {
        used_vchan_ports[i] = VCHAN_PORT_UNUSED;
        vchan_port_notify_client[i] = VCHAN_PORT_UNUSED;
    }
    used_vchan_ports[0] = 7;
    used_vchan_ports[1] = 7;
    used_vchan_ports[2] = 0;
    vchan_port_notify_client[1] = 200;
    remote_domain_name = "untrusted-vm";
    remote_domain_uuid = "uuid:0b6c0b65-1b9e-4a39-9d1e-3d1c39a8a7a4";
    remote_domain_id = 7;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    if (size < 2)
        return 0;
    bool child = data[0] & 1;
    resp_idx = (data[0] >> 1) % NRESP;
    protocol_version = QREXEC_PROTOCOL_V2 + data[1] % 3;

    reset_daemon_state();
    u21_vchan_mode = 0;
    u21_fork_result = child ? 0 : 1;
    u21_socket_mode = 1;
    u21_policy_response = responses[resp_idx];
    u21_policy_req_hook = o1_check_request;
    have_expected = false;

    fuzz_file_t *vf = fuzz_file_create(1, data + 2, size - 2);
    vchan = vf;
    if (child)
        __lsan_disable();
    u21_exit_armed = true;
    if (setjmp(u21_exit_jmp) == 0) {
        while (vf->input_size > 0)
            handle_message_from_agent();
    }
    u21_exit_armed = false;
    if (child)
        __lsan_enable();
    fuzz_file_destroy(vf);
    u21_policy_close();
    return 0;
}
