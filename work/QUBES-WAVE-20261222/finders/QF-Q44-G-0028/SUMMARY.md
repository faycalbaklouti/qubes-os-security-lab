# Audit Summary — Chunk Q44-G-0028

- **Chunk:** `Q44-G-0028` (`r44`, class `G`)
- **Target:** `qubes-core-qrexec/daemon/qrexec-daemon-common.c:1-591` (591 lines)
- **Model Run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0028 LEDGER.tsv` -> `OK Q44-G-0028 rows=16` (exit `0`)

## Function Counts

| Category | Count |
| --- | ---: |
| Total functions | 16 |
| `clean` | 15 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (1)
- **`Q44-G-0028-01`** (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:579`, `handshake_and_go`): Unconditional NULL pointer dereference of `cmd->cmdline` when `params->prepare_ret != 0` and `cmd == NULL`. Reachable via two paths: (1) `run_qrexec_to_dom0()` when `parse_qubes_rpc_command()` returns `NULL` (e.g., guest service name `> 255` bytes under a non-default wildcard dom0 policy or OOM, leaking a `policy_pending` slot via `qrexec-daemon.c:822`), and (2) `qrexec-client.c:423` (`qrexec-client -d <vm> -l <local_cmdline>`), which always passes `cmd = NULL` and therefore crashes unconditionally whenever `prepare_ret != 0` (making `handle_failed_exec:465` unreachable and skipping `-k` VM kill). Present in `r44` (`main`) only; not present in `r43`. Path 1 was previously tracked internally (`ADV:16`, `ADV:31`, `11331a-qubes-core-qrexec-daemon-safety-main.patch`) but not submitted upstream; Path 2 is newly noted here.

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.
