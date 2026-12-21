# XEN-WAVESTATUS-LABSTALL-REV-20261221: summary

STATUS: `done: verdict changes (5 blocking, 4 non-blocking); 27 tests pass; scratch live run done`

Independent second-model-family review of `XEN-WAVESTATUS-LABSTALL-20261221`'s stall-check change to `/srv/lanes/xenwave/wave_status.py` (`wave_status.py`, new `lane_stall.py`, `tests/test_lane_stall.py`, and `tests/test_wave_status.py`).

## Verdict and key findings

Verdict: **`changes`** (details with exact file/line references, reproducers, and fixes in `REVIEW.md`).

Blocking defects found:
1. Failure isolation (`wave_status.py:96-104, 223-228`; `lane_stall.py:44, 74, 90-95, 106, 108, 117, 129`): non-dict/badly typed JSON fields, non-`FileNotFoundError` `OSError` on `out.jsonl` or `--agent-lanes`, corrupted `state["stalls"]`, and unreadable/racing remote `STATUS` in `statuses()` crash the whole tool and suppress existing finder checks (`XW-LEAD`, `XW-PROGRESS`) and state persistence.
2. Error kind reporting (`lane_stall.py:88-95`): all 3 live `errors` alerts (`XL-007`, `XL-012`, `XL-016`) printed `error=unknown` because `error_kind()` ignores `diagnostics[*].type` (`empty_assistant_response_recovery`, 19/72 recent errors) and Gemini `rawStopReason` (`content_filter`, 7/72 recent errors).
3. False positive `turn-ended` in `state=running` (`lane_stall.py:72-79, 113-123`): a lane woken from `waiting_background` or nudged after a `stop` turn triggers `turn-ended` at 10 minutes while actively running (`state=running`).
4. Idle housekeeping events (`lane_stall.py:36-37, 68-71`): `loaded_surfaces_changed` (observed live delaying `XL-019` and `XL-020` past 10 minutes) and `entry_appended` `senpi-memory.reflection-completion` (observed 21-24 minutes into idle stalls in `XL-008` and `XL-010`) advance `tail["pos"]`, resetting stall timers and `reported`.
5. Spinner-heavy stalled lanes (`lane_stall.py:35, 53-71, 108-111`): `XL-001` (29 min stalled) reported `age=0.0m` because continuous spinners keep `mtime` at `now` instead of using transcript event timestamps; at ~113-126 KB/min (`XL-001`, `DOCS-PROOF-X0075-20261221`), trailing spinners exceed the 4 MiB tail in ~33 minutes, clearing `assistant`/`state` and losing `errors`/`turn-ended` detection and metadata.

Checks that passed:
- Speed and bounded reads: one SSH call per run, 4 MiB bounded tail reads, `PARSED` pre-filter; live scratch run completed in 3.16 s, 27 pytest tests passed in 0.23 s.
- Transcript safety: no message text (`content[*].text`, `errorMessage`, `stopDetails.explanation`) is ever printed.
- Compatibility of CLI, existing `XW-*` finder output, and existing state keys when no stall-check error occurs.
- `PATCH.diff` applies cleanly to copies of the live files and matches all four sandbox files byte-for-byte.

Non-blocking points (in `REVIEW.md`): documented 25-min `no-activity` trade-off for >25 min lab-kit/monitor waits (`waiting_background`) and silent tool calls, empty `STATUS` file suppressing `turn-ended`, `fake-ssh` shell-quoting discrepancy, and `LANE_RE` vs `XF*` skip scope.

## Model record and second-family verification

- Author lane (`XEN-WAVESTATUS-LABSTALL-20261221`) transcript checked (`/srv/lanes/XEN-WAVESTATUS-LABSTALL-20261221/out.jsonl`): all assistant turns ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5` and `ai-gateway-anthropic/claude-opus-5-5`, Anthropic family).
- This review lane (`XEN-WAVESTATUS-LABSTALL-REV-20261221`) transcript checked (`/srv/lanes/XEN-WAVESTATUS-LABSTALL-REV-20261221/out.jsonl`): every step ran on Google Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, thinking `xhigh`, Google family), with zero refusal fallbacks.

| Step | Model |
|---|---|
| Brief, resume scope, sandbox code, diff, tests, and `run_lane_rpc.py` review | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Live lane transcript metadata audit (no message text) and edge-case reproducers | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Test suite execution (27 passed) and read-only live scratch run | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |

## Hosts and constraints check

- Hosts: `qubes-lab-aws2` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), `aws` (`<cloud-host>`, `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`).
- Live `/srv/lanes/xenwave/wave_status.py` (`cbd6003826dcda97...`) and `/root/.cache/xenwave/wave-status.json` (`b527aff48bb9365f...`) unchanged before and after all runs.
- Sandbox files in `/srv/lanes/xenwave/orchestrator/wavestatus-labstall/` unchanged.
- No lanes were started, stopped, or resumed; no subagents were started; nothing was posted.
