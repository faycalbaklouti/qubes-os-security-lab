# Summary: Q44-G-0049

- Chunk: `Q44-G-0049` (tree `r44`, class `G`, 378 lines)
- File: `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:1-378` (`r43` identical to `r44`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts (`LEDGER.tsv`)
- Total functions: `8`
- Clean: `5` (`<module-top>`, `_extract_qrexec_parameters`, `handle_qrexec_connection`, `start_serving`, `main`)
- Lead: `3` (`handle_client_connection`, `read_all_up_to_limit`, `qrexec_policy_eval`) covering `2` distinct leads in `FINDINGS.md`
- Unreachable: `0`
- Not-built: `0`

## Leads by Confidence (`FINDINGS.md`)
- High: `0`
- Medium: `2`
  - `Q44-G-0049-01` (`qrexec_policy_daemon.py:207`, `read_all_up_to_limit` / `qrexec_policy_eval`): Missing read timeout and concurrency cap in `policy.EvalGUI`/`policy.EvalSimple` allows a compromised opt-in GuiVM (or permitted VM) to silently hold dom0 socket FDs indefinitely and, combined with `qrexec-daemon.c` port/restart handling, exhaust `qrexec-policy-daemon` FDs (`EMFILE`).
  - `Q44-G-0049-02` (`qrexec_policy_daemon.py:129`, `handle_client_connection`): Unbounded concurrent pending `ask` requests on `policy.sock` (holding 2 FDs per request, with no per-source cap, timeout, or peer-disconnect cancellation) allow two compromised AppVMs under default policies, or one AppVM via `handle_agent_restart`, to exhaust `qrexec-policy-daemon` FDs (`EMFILE`).
- Low: `0`

## Non-Security Robustness Notes (`CHECKLIST.md`)
- In `qrexec_policy_eval` (`qrexec_policy_daemon.py:246`), `get_system_info()` does not catch `QubesMgmtException` (unlike `qrexec_policy_exec.py:371-375`).
- When `check_gui=False` (`policy.EvalSimple`, not granted to domUs under Qubes OS defaults), `source` is not checked against `system_info["domains"]`, causing an unhandled `KeyError` in `parser.py:1906` on `ask` rules (failing closed) or returning `result=allow\n` on `@anyvm` `allow` rules for nonexistent sources.
- `start_serving` (`qrexec_policy_daemon.py:358-363`) uses `asyncio.wait` with default `ALL_COMPLETED` rather than `FIRST_COMPLETED` / `FIRST_EXCEPTION`, and `qrexec_policy_daemon.py:201-202` has a missing space in a warning log format string (`"but%s"`).
