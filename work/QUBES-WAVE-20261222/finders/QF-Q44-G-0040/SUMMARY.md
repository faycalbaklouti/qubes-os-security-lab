# Audit Summary: Chunk Q44-G-0040

Chunk: `Q44-G-0040` (`trees/r44`, class `G`, 671 lines across 4 files)
Model: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Function Counts (`LEDGER.tsv`)
- Total functions: 12
- Clean: 11
- Lead: 1 (`handle_remote_data_v2` in `qubes-core-qrexec/libqrexec/remote.c:35-148`, covering 2 distinct leads in `FINDINGS.md`)
- Unreachable: 0
- Not-built: 0

## Leads Grouped by Confidence (`FINDINGS.md`)
- High (2):
  - `LEAD Q44-G-0040-01` (`qubes-core-qrexec/libqrexec/remote.c:131`): Unvalidated 32-bit `MSG_DATA_EXIT_CODE` allows an untrusted remote service qube to send a non-zero multiple of 256 (e.g., `256`) to override a failing local program's exit status with `0` via `process_io.c:404` and POSIX `exit()` 8-bit truncation (for example triggering `rm -rf` in `qvm-move` despite local `qfile-agent` failure), or send a negative value (e.g., `-1`) colliding with `process_io.c:115`'s `remote_status = -1` sentinel.
  - `LEAD Q44-G-0040-02` (`qubes-core-qrexec/libqrexec/remote.c:109`): Unthrottled `LOG(ERROR)` and `continue` on client-sent `MSG_DATA_STDERR`/`MSG_DATA_EXIT_CODE` inside the unbounded `while (libvchan_data_ready > 0)` loop enables >11x amplified logging into dom0's uncapped `/var/log/qubes/qrexec.<vm>.log` over any allowed dom0 service and starves `qrexec_process_io` event handling.
- Medium (0): none
- Low (0): none

## Non-Security Notes
- `qubes-core-qrexec/libqrexec/toml.c` parses only root-owned files under `QUBES_RPC_CONFIG_PATH` using sanitized service names (`[a-zA-Z0-9_.+-]`, no `/`), so its minor error-handling bugs (`CHECK_TYPE` passing expected type `v` instead of actual `ty` at `toml.c:203`, missing `ferror()` check after `getline()` at `toml.c:209,318`, error-path `*user` leak on later syntax error, unenforced `MAX_CONFIG_SIZE` / `int key_len` at `toml.c:267`) are not cross-boundary security issues.
- All four chunk files and `process_io.c` are byte-identical in `trees/r43`.
