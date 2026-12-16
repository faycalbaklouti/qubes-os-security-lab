/*
 * qrexec-fuzz H3: qrexec-agent handling of control-vchan messages from dom0
 * (trusted direction, robustness only): MSG_EXEC_CMDLINE, MSG_JUST_EXEC,
 * MSG_SERVICE_CONNECT and MSG_SERVICE_REFUSED as message sequences, through
 * parse_qubes_rpc_command(), load_service_config_v2(), the fork-server path
 * and connection bookkeeping.  Leak checking is off: the agent exits on every
 * vchan error and the sender (dom0) is trusted.
 */
#include "fuzz.h"

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-parameter"
#pragma clang diagnostic ignored "-Wunused-variable"
#pragma clang diagnostic ignored "-Wunused-but-set-variable"
#pragma clang diagnostic ignored "-Wreturn-type"
#include "u21_track.h"
#include "qrexec-agent.c"
#pragma clang diagnostic pop
#undef malloc
#undef free

static void reset_agent_state(void)
{
    for (int i = 0; i < MAX_FDS; i++) {
        if (requests_waiting_for_session[i].params) {
            destroy_qrexec_parsed_command(requests_waiting_for_session[i].cmd);
            free(requests_waiting_for_session[i].params);
        }
    }
    memset(connection_info, 0, sizeof(connection_info));
    memset(requests_waiting_for_session, 0, sizeof(requests_waiting_for_session));
    wait_for_session_pid = -1;
    meminfo_write_started = 1;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    reset_agent_state();
    u21_vchan_mode = 0;
    u21_fork_result = 1;
    u21_socket_mode = 0;
    u21_close_hits_fuzz_files = false;
    fuzz_file_t *vf = fuzz_file_create(4, data, size);
    ctrl_vchan = vf;
    u21_exit_armed = true;
    if (setjmp(u21_exit_jmp) == 0) {
        while (vf->input_size > 0)
            handle_server_cmd();
    }
    u21_exit_armed = false;
    fuzz_file_destroy(vf);
    reset_agent_state();
    u21_free_all_tracked();
    return 0;
}
