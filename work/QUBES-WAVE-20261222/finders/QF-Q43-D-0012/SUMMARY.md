# Summary: Q43-D-0012

- **Chunk:** `Q43-D-0012` | tree `r43` | class `R43D` | `qubes-core-qrexec/agent/qrexec-agent-data.c:1-416`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Function Counts
- Total functions: `8`
- Clean: `5` (`sigchld_handler`, `sigusr1_handler`, `prepare_child_env`, `handle_just_exec`, `handle_new_process_common`)
- Lead: `3` (`handle_handshake`, `handle_new_process`, `handle_data_client`)
- Unreachable: `0`
- Not-built: `0`

## Leads Grouped by Confidence

### High Confidence (2)
- **LEAD Q43-D-0012-02** (`qubes-core-qrexec/agent/qrexec-agent-data.c:319`): `handle_new_process()` forks inside `qrexec-agent` (`!qrexec_is_fork_server`) without closing inherited parent FDs (`>= 3`), retaining pending `qrexec-client-vm` trigger sockets (`client_fd`, `trigger_clients[i].fd`), `trigger_fd`, and `ctrl_vchan` FDs for the full RPC lifetime. Because `handle_service_refused()` and `close_trigger_client()` only call `close()` without `shutdown()`, an untrusted peer qube holding an allowed non-fork-server RPC (such as default `qubes.UpdatesProxy`) open suppresses EOF and hangs refused/timed-out victim `qrexec-client-vm` calls indefinitely. Present in `r44` (`:324-345`).
- **LEAD Q43-D-0012-03** (`qubes-core-qrexec/agent/qrexec-agent-data.c:369`): `handle_data_client()` exits with `exit(1)` on `qubes_wait_for_vchan_connection_with_timeout()` failure without calling `libvchan_close(data_vchan)` (unlike `daemon/qrexec-client.c:409`). This skips `xs_rm` of `/local/domain/<victim>/data/vchan/<peer>/<port>`, permanently leaking 3 XenStore nodes per timed-out port (up to 384 entries per malicious peer toward Xen's 1000-entry quota) and leaving stale `ring-ref`/`event-channel` keys that race with and break subsequent calls on port reuse. Present in `r44` (`:373-377`).

### Medium Confidence (1)
- **LEAD Q43-D-0012-01** (`qubes-core-qrexec/agent/qrexec-agent-data.c:91`): `handle_handshake()` performs blocking `libvchan_send()`/`libvchan_recv()` with no timeout immediately after `handle_new_process_common()` (`:230`) and `handle_data_client()` (`:369`) enforce `connection_timeout = 120`. An untrusted peer qube can bypass the timeout after vchan attach to pin forked children, `connection_info[MAX_FDS]`, and parity-half `used_vchan_ports` slots (128/256) in the victim's dom0 `qrexec-daemon` even before service execution (including for non-stdin or nonexistent services). Higher-impact `guest -> dom0` siblings exist in `daemon/qrexec-daemon-common.c:317` (`handle_agent_handshake`) and `daemon/qrexec-daemon.c:235` (`handle_agent_hello`). Present in `r44` (`:91-136`).

### Low Confidence (0)
- None.

## Non-Security Functional Notes
- `handle_new_process_common()` (`:211, 302-305`): zero-initialized `req.logger_fd` remains `0` (`STDIN_FILENO`) instead of `-1` when `cmd->service_descriptor == NULL` (dom0 legacy commands), causing `libqrexec/remote.c:179-180` to write stderr chunks to FD 0; also forks an unused `logger` child for socket/TCP services (`stderr_fd == -1`).
- `handle_just_exec()` (`:148, 152`): shadowed unused outer `struct buffer stdin_buffer`.
