# Chunk Q44-G-0031 Audit Summary

- **Chunk**: `Q44-G-0031` (`tree: r44`, `class: G`, `qubes-core-qrexec/daemon/qrexec-daemon.c:880-1689`, 810 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0031 LEDGER.tsv` -> `OK Q44-G-0031 rows=14` (exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 14 |
| `clean` | 11 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence (2)
1. **LEAD Q44-G-0031-01** (`qubes-core-qrexec/daemon/qrexec-daemon.c:1621`, `handle_agent_restart`): Clears `policy_pending[i].pid = 0` without terminating running policy-handler children. Any untrusted guest (which owns the control vchan server on port 512) can repeatedly close/reopen port 512 to bypass `MAX_CLIENTS` (256) and spawn unbounded dom0 processes, open 2 FDs per `policy.Ask` call inside the single shared `qrexec-policy-daemon` (exhausting `RLIMIT_NOFILE` system-wide and triggering unbounded Python `qrexec-policy-exec` fallback forks), open unbounded GTK prompts, and (chained with `handle_connection_terminated` premature `connect_domain=0` port release) accumulate unbounded dom0 RPC handlers even from headless qubes (`sys-net`/`sys-firewall`/`sys-usb`). Affects default Qubes OS (`r44` and `r43`); `ADV:25` only noted a benign `SOCKET<fd>` ident collision and missed the dom0/policy-daemon DoS.
2. **LEAD Q44-G-0031-02** (`qubes-core-qrexec/daemon/qrexec-daemon.c:1261`, `handle_execute_service_child`, paired with `sanitize_message_from_agent:1358-1378`): Accepts `service_name` up to `MAX_SERVICE_NAME_LEN` (65000) and forwards `cmd` up to `MAX_QREXEC_CMD_LEN` (65535) to a target qube's `qrexec-daemon`, where single-shot `libvchan_send` fails with `-1` and exits on the target's stock 4096-byte control vchan ring. Because a compromised caller is the vchan server on port 512 and can widen its own ring (>4 KiB), it can permanently kill a victim qube's `qrexec-daemon` in dom0 on unmodified stock packages (default `90-default.policy`: TemplateVM -> `sys-net`, `@tag:whonix-updatevm` -> `sys-whonix` via `qubes.UpdatesProxy *`). Present in `r44` and `r43`; new cross-qube attack refuting the self-DoS-only assumption in `#11377` / `ADV:25` / withdrawn `PR#261`.

### Medium confidence (1)
3. **LEAD Q44-G-0031-03** (`qubes-core-qrexec/daemon/qrexec-daemon.c:1088`, `connect_daemon_socket`): Fallback to `qrexec-policy-exec` on `/run/qubes/policy.sock` failure or `RESPONSE_MALFORMED` omits `requested_source_domain`, silently evaluating relayed `RemoteVM` calls as the relay VM (`remote_domain_name`) and reporting `remote_domain_name` as `QREXEC_REMOTE_DOMAIN`. Compounded by the hardcoded 4096-byte `qubes_read_all_to_malloc` reply cap (`qrexec-daemon.c:1088,1148`), which `RemoteVM` `service=` responses can overflow even from a stock 4 KiB control ring, and by LEAD Q44-G-0031-01 policy-daemon exhaustion. Present in `r44` and `r43`; previously tracked as opt-in `S6-03` (unfixed upstream), now with attacker-triggerable fallback paths; confidence rated `medium` overall because `RemoteVM` is opt-in (code defect itself is `high`).

### Low confidence (0)
- None.

## Deliverables
- `LEDGER.tsv` and `LEDGER.times`
- `CHECKLIST.md`
- `FINDINGS.md`
- `SUMMARY.md`
- `STATUS`
