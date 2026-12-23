# Audit Summary: Q43-D-0018

- **Chunk:** `Q43-D-0018` (`tree r43`, class `R43D`)
- **File & Range:** `qubes-core-qrexec/daemon/qrexec-daemon.c:880-1696` (817 lines)
- **Model Run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0018 LEDGER.tsv` -> `OK Q43-D-0018 rows=14` (exit `0`)

## Function Counts (`LEDGER.tsv`)

| Category | Count |
|---|---|
| Total functions | 14 |
| `clean` | 9 |
| `lead` | 5 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence (`FINDINGS.md`, 3 distinct leads)

### High Confidence (3)
1. **LEAD Q43-D-0018-01** (`qubes-core-qrexec/daemon/qrexec-daemon.c:1630`, `handle_agent_restart`): Clears `policy_pending[]` without killing running `handle_execute_service_child` processes, allowing any compromised qube on default Qubes OS 4.3.2 to bypass the `MAX_CLIENTS = 256` pending-request ceiling via repeated port-512 control vchan reconnects — exhausting dom0 processes, shared `qrexec-policy-daemon` file descriptors (`EMFILE`, breaking qrexec system-wide and triggering unbounded `qrexec-policy-exec` Python forks -> dom0 OOM), and `qrexec-policy-agent` GUI prompts. Present identically in `r44`. (Prior tracker `h01 L2` noted only the low-impact stale-ident collision.)
2. **LEAD Q43-D-0018-02** (`qubes-core-qrexec/daemon/qrexec-daemon.c:1364`, `sanitize_message_from_agent`, `handle_message_from_agent`, `handle_execute_service_child`, `handle_agent_restart`): A compromised qube controls its own port-512 control vchan server ring size and can enlarge it (e.g. to 64 KiB) via `handle_agent_restart()`, allowing `> 4 KiB` `MSG_TRIGGER_SERVICE3/4` requests (up to `MAX_SERVICE_NAME_LEN = 65000`) to pass its own `qrexec-daemon` and crash an honest victim qube's stock 4096-byte-ring `qrexec-daemon` (`libvchan_send` failure -> `exit(1)` until victim reboot). Reachable with zero user interaction under default `90-default.policy` (`qubes.UpdatesProxy *` from any TemplateVM to `sys-net`/`sys-whonix`). Present identically in `r44`. (Refutes the untested assumption in withdrawn tracker PR `QubesOS/qubes-core-qrexec#261-v3` that a caller cannot crash another qube's `qrexec-daemon` on stock 4.3.2.)
3. **LEAD Q43-D-0018-03** (`qubes-core-qrexec/daemon/qrexec-daemon.c:1088`, `connect_daemon_socket`, `handle_execute_service_child`): `connect_daemon_socket()` falls back to `qrexec-policy-exec` without `requested_source_domain` when `/run/qubes/policy.sock` fails or returns `RESPONSE_MALFORMED`, and `handle_execute_service_child()` fails open to `remote_domain_name` when `policy_source` is absent — letting a `RemoteVM` escalate its policy source and `QREXEC_REMOTE_DOMAIN` identity to its `relayvm`. In addition to the daemon-down case (previously noted unmerged in tracker `ADV:41` / `S6-03`), a `RemoteVM` can actively trigger this even against a healthy `qrexec-policy-daemon` via the `4096`-byte `qubes_read_all_to_malloc` cap when `\npolicy_source=<remote-src>` pushes the daemon reply past `4095` bytes while the `qrexec-policy-exec` reply without `policy_source=` fits in `<= 4095` bytes. Present identically in `r44`.

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.
