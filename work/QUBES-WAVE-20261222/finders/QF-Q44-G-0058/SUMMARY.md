# Audit Summary — Q44-G-0058

- **Chunk:** `Q44-G-0058` (`r44`, class `G`, priority `G04 qubesdb`)
- **Source range:** `qubes-core-qubesdb/daemon/db-daemon.c:870-1080` (211 lines; identical in `r43` and `r44`, commit `ec6e829`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0058 LEDGER.tsv` -> `OK Q44-G-0058 rows=1` (exit 0)

## Function Counts

| Metric | Count |
|---|---|
| Total functions | 1 |
| `clean` | 1 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **high:** 0
- **medium:** 0
- **low:** 0

## Summary

The single function in this chunk (`main`, lines 874–1080; `fuzz_main` under `FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION`) handles `qubesdb-daemon` CLI parsing, fork/pipe or systemd daemonization, database/socket/vchan initialization, VM-only initial DB sync from dom0, pidfile creation, `mainloop` invocation, and shutdown cleanup. All CLI arguments and environment inputs come from trusted dom0 (`qubesd` with `qubes.vm.validate_name` and stripped `NOTIFY_SOCKET`) or systemd/Windows SCM units, and untrusted guest vchan traffic is handled outside this chunk in `mainloop` and `handle_vchan_data`. Only minor non-security local hygiene issues were observed (signed/unsigned comparison on `ready_pipe` read at line 989, unchecked `atoi`/`snprintf`/`create_pidfile`, closed stdin fd 0 without `/dev/null`, `#ifndef WIN32` vs `_WIN32` at line 1075, and skipped `libvchan_close`/`qubesdb_destroy` on exit), none of which cross a Qubes OS trust boundary.
