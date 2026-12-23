# Audit Summary: Chunk Q44-G-0023

- **Chunk:** `Q44-G-0023` (`qubes-core-qrexec/agent/qrexec-agent-data.c:1-420`, tree `r44`, class `G`, 420 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Comparison tree checked:** `r43` (`qubes-core-qrexec/agent/qrexec-agent-data.c:1-416`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0023 LEDGER.tsv` -> `OK Q44-G-0023 rows=8` (exit 0)

## Exact Counts
- **Functions audited:** `8`
- **clean:** `4` (`sigchld_handler`, `sigusr1_handler`, `prepare_child_env`, `handle_just_exec`)
- **lead (ledger rows):** `4` (`handle_handshake`, `handle_new_process_common`, `handle_new_process`, `handle_data_client`)
- **distinct leads (FINDINGS.md):** `3`
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence

### High (1)
- **LEAD Q44-G-0023-02** (`qubes-core-qrexec/agent/qrexec-agent-data.c:331`, `handle_new_process`): Forked `qrexec-agent` child inherits all parent FDs (`ctrl_vchan`, `trigger_fd`, pending `qrexec-client-vm` sockets, active `connection_info` sockets) without calling `close_range(3, ~0U, 0)` when `!qrexec_is_fork_server`. An untrusted peer holding an incoming call open (for example via `qubes.UpdatesProxy` under default policy) prevents EOF on `handle_service_refused()` / `close_trigger_client()`, indefinitely hanging refused `qrexec-client-vm` processes in the victim qube, and pins `ctrl_vchan` across `qrexec-agent` restarts (`KillMode=process`). Present identically in `r43`.

### Medium (2)
- **LEAD Q44-G-0023-01** (`qubes-core-qrexec/agent/qrexec-agent-data.c:102`, `handle_handshake` and `handle_new_process_common:236,268-271`): Unbounded blocking `libvchan_send()`/`libvchan_recv()` in `handle_handshake()` and blocking spawn-failure replies in `handle_new_process_common()` bypass `connection_timeout = 120` and any service-side timeouts or missing-service exits, allowing an untrusted peer qube with an `allow` rule (e.g., `TemplateVM -> sys-net` or `whonix-updatevm -> sys-whonix` via `qubes.UpdatesProxy`) to pin target `qrexec-agent` children and exhaust all 256 `used_vchan_ports` slots in dom0's `qrexec-daemon` for that target. Also identified a higher-impact `guest -> dom0` sibling in `daemon/qrexec-daemon-common.c:handle_agent_handshake()` reachable via default `@anyvm -> dom0` services. Present identically in `r43`.
- **LEAD Q44-G-0023-03** (`qubes-core-qrexec/agent/qrexec-agent-data.c:373`, `handle_data_client`): On 120-second vchan server wait timeout, `handle_data_client()` calls `exit(1)` without calling `libvchan_close(data_vchan)` (unlike `daemon/qrexec-client.c:409`), permanently leaking XenStore entries `/local/domain/<caller>/data/vchan/<target>/<port>/{ring-ref,event-channel}`. This creates a TOCTOU race that breaks subsequent calls on the reused port (because `qrexec_execute_vm` notifies target before caller) and permanently consumes the caller qube's XenStore entry quota across DispVM calls. Present identically in `r43`.

### Low (0)
- None.

## Non-Security Observations Noted in CHECKLIST.md
- `handle_new_process_common` (`qrexec-agent-data.c:212,307-308`): `req.logger_fd` defaults to `0` instead of `-1`, so dom0 non-QUBESRPC commands (`cmd->service_descriptor == NULL`) write stderr to fd `0`; and `open_logger()` is forked needlessly for socket/`/dev/tcp` services where `stderr_fd == -1`.
- `handle_new_process` (`qrexec-agent-data.c:331`): inherits `qrexec-agent`'s `sigterm_handler` instead of restoring `SIGTERM` to `SIG_DFL`.
- `handle_just_exec` (`qrexec-agent-data.c:148-153,160`): shadows `struct buffer stdin_buffer` and omits freeing/closing before immediate process exit.
