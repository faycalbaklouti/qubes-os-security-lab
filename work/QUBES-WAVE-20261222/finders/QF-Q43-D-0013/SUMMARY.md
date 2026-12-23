# Audit Summary: Q43-D-0013

- **Chunk:** `Q43-D-0013` (`tree: r43`, `class: R43D`)
- **Scope:** `qubes-core-qrexec/agent/qrexec-agent.c:1-884` (884 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0013 LEDGER.tsv` -> `OK Q43-D-0013 rows=22` (exit `0`)

## Function Counts

- **Total functions:** 22
- **clean:** 19
- **lead:** 3
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence

### High confidence (1)

- **LEAD Q43-D-0013-01** (`qubes-core-qrexec/agent/qrexec-agent.c:606`, `handle_server_exec_request_init`): Unchunked `libvchan_recv(ctrl_vchan, params, hdr->len)` on the 4096-byte control vchan ring fails and terminates `qrexec-agent` permanently (no `Restart=` in `qubes-qrexec-agent.service`). Because each guest is the vchan server for its own control vchan (Xen `init_gnt_cli` accepts server ring orders up to `20` = 1 MiB), a compromised peer qube can enlarge its own ring to 64 KiB and send an allowed `> 4 KiB` service argument (e.g., `qubes.UpdatesProxy *` from a TemplateVM to `sys-net` or Whonix updatevm to `sys-whonix` under `90-default.policy`) to permanently kill the target qube's `qrexec-agent` and/or dom0 `qrexec-daemon` on stock `r43` and `r44`. Escalates previously filed self-DoS `QubesOS/qubes-issues#11377` / withdrawn `#261` to a cross-qube persistent DoS on stock Qubes OS.

### Medium confidence (2)

- **LEAD Q43-D-0013-02** (`qubes-core-qrexec/agent/qrexec-agent.c:706`, `handle_server_exec_request_do`): Missing `child_agent < 0` check after `handle_new_process()` passes `(pid=-1, fd=-1)` to `register_vchan_connection()`, creating a permanent unreapable, unpolled slot in `connection_info[MAX_FDS]` and permanently leaking the allocated port in dom0 `qrexec-daemon`'s `used_vchan_ports[]` (never sending `MSG_CONNECTION_TERMINATED`). Present identically in `r44`; new.
- **LEAD Q43-D-0013-03** (`qubes-core-qrexec/agent/qrexec-agent.c:541`, `register_vchan_connection`): When all 256 `connection_info` slots are occupied (e.g., across two peers of opposite domid parity plus outgoing `MSG_SERVICE_CONNECT` / dom0 calls, or after `pid=-1` slot leaks), `register_vchan_connection()` silently logs and returns without closing `fd` or sending `MSG_CONNECTION_TERMINATED`, leaking agent socket FDs and permanently leaking dom0 `qrexec-daemon` `used_vchan_ports[]` entries. Present identically in `r44`; new.

### Low confidence (0)

- None.

## Notable Non-Security Robustness Observations (clean under cross-boundary threat model)

- `handle_service_refused` (`qrexec-agent.c:727`): missing NUL termination on `params.ident` and `if (sscanf(...))` treating `EOF` (`-1`) as truthy to call `close(uninitialized socket_fd)` (dom0-only; already tracked in `ADV:16-LOW`).
- `try_fork_server` (`qrexec-agent.c:490`) & `wait_for_session_maybe` (`563-582`): missing `SOCK_CLOEXEC`/`O_CLOEXEC` and pipe leak on `fork() == -1`.
- `wake_meminfo_writer` (`qrexec-agent.c:453`): rejects `pid > 0xffff` on systems with higher `pid_max`.
- `sigterm_handler` (`qrexec-agent.c:87,770`): `terminate_requested` declared `static int` rather than `volatile sig_atomic_t`.
