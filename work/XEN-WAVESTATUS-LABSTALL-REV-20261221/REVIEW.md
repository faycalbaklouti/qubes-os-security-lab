VERDICT: changes

Review of `XEN-WAVESTATUS-LABSTALL-20261221` (`/srv/lanes/xenwave/orchestrator/wavestatus-labstall/` on `aws2`, matching `PATCH.diff` byte-for-byte against live `wave_status.py`, `ledger_check.py`, and `tests/test_wave_status.py`).

## Summary of checks

1. Stall detection (false positives, false negatives, once-per-stall): **Needs changes.** Blocking issues 2, 3, 4, and 5 below were reproduced in isolated tests and observed live on running lanes during this review (`XL-001`, `XL-007`, `XL-012`, `XL-016`, `XL-019`, `XL-020`, `DOCS-PROOF-X0075-20261221`).
2. Backwards compatibility and failure isolation: **Needs changes.** Existing CLI flags, finder `XW-*` lines, and state keys (`lanes`, `progress_at`, `final_done`) are preserved, and `--remote` failure behaves the same as the live tool. However, failures in the new stall check are not isolated from existing finder checks (blocking issue 1).
3. Speed and bounded reads: **Pass.** Exactly one SSH call per run (`wave_status.py:119, 224`), tail reads capped at 4 MiB (`lane_stall.py:35, 53-55`), and `PARSED` substring pre-filtering avoids unnecessary `json.loads`. Full live scratch run across 23 watched lanes and all finder lanes finished in 3.16 s; all 27 tests passed in 0.23 s.
4. No transcript message text printed: **Pass.** Output (`lane_stall.py:88-95, 129-131`) formats only `provider`, `model`, `stopReason`, `lifecycle.state`, HTTP status code, `stopDetails.type`, and `providerDiagnostic.category`, sanitized via `token()` to `[A-Za-z0-9._:/+-]` (max 60 chars). Never reads `content[*].text`, `errorMessage`, or `stopDetails.explanation`.

## Blocking points

### B1. Failures in the new stall check crash the whole run and suppress existing finder checks
- File and lines: `wave_status.py:96-104, 223-228`; `lane_stall.py:44, 74, 90-95, 106, 108, 117, 129`
- Failing case:
  Reproduced in isolated test runs that also had a new finder lead (`XF44-0001`, expecting `XW-LEAD` and `XW-PROGRESS`). Each of these caused `wave_status.py` to exit 1 with empty stdout and unsaved finder state:
  1. Valid JSON line with unexpected field type in `out.jsonl`: `{"type":"session_lifecycle","lifecycle":"running"}` (`AttributeError` at `lane_stall.py:74`), `providerDiagnostic: "bad"` (`AttributeError` at `lane_stall.py:92`), `diagnostics: [{"details":"bad"}]` (`AttributeError` at `lane_stall.py:91`), `stopDetails: "bad"` (`AttributeError` at `lane_stall.py:95`), `provider: 123` (`TypeError` at `lane_stall.py:129`), or non-iterable `content` (`TypeError` at `lane_stall.py:117`).
  2. Non-`FileNotFoundError` `OSError` on `out.jsonl` (reproduced with `out.jsonl` as a directory -> `IsADirectoryError` at `lane_stall.py:106`; same for `PermissionError`) or on `os.listdir(root)` in `running_lanes()` (`lane_stall.py:44`).
  3. Malformed `state["stalls"]` in `state.json` (reproduced with `"stalls": "corrupt"` -> `AttributeError` at `lane_stall.py:108`).
  4. In `wave_status.py:101-103`, remote `statuses()` inside `COLLECTOR` opens `STATUS` without `try/except OSError` (unlike `collect()` above it). Because `ssh aws` runs as non-root `ubuntu`, one unreadable `STATUS` or a delete race between `os.path.isfile(path)` and `open(path)` aborts `COLLECTOR` and kills all finder checks.
- Proposed fix:
  1. In `wave_status.py:101-103`, wrap the `open(path)` inside `statuses()` in `try ... except OSError: pass` so a single unreadable/racing `STATUS` leaves `status[name] = None`.
  2. In `lane_stall.py`, catch `OSError` in `running_lanes()` and per-lane in `stalls()`, guard every nested JSON access (`isinstance(..., dict)` / `isinstance(..., list)`, `str()` when joining provider/model, `isinstance(state.get("stalls"), dict)` and lane entry dict checks).
  3. In `wave_status.py:223-228`, wrap the stall-check calls (`running_lanes()` and `stalls()`) so an unexpected stall-check error writes a short note to `sys.stderr` and falls back to `names = []` / `stall_out = []`, letting `update()`, `save_state()`, and finder output succeed.
  4. Add regression tests for bad JSON field types, `OSError` on `out.jsonl`/`STATUS`, and verifying finder `XW-LEAD`/`XW-PROGRESS` lines still print.

### B2. `error_kind()` prints `error=unknown` for the two most common live error types
- File and lines: `lane_stall.py:88-95`
- Failing case:
  During our live read-only scratch run at 13:31Z, all three `errors` alerts printed `error=unknown`:
  - `XW-STALL XL-007 30 errors model=anthropic/claude-opus-5-5 stop=error state=failed error=unknown`
  - `XW-STALL XL-012 29 errors model=anthropic/claude-opus-5-5 stop=error state=failed error=unknown`
  - `XW-STALL XL-016 13 errors model=ai-gateway-anthropic/claude-opus-5-5 stop=error state=failed error=unknown`
  Across 72 recent error `message_end` events in `/srv/lanes/*/out.jsonl`, 26 (36%) carried structured, non-text error kinds that `error_kind()` ignored:
  - 19 errors (`XL-006`, `XL-007`, `XL-012`, `XL-013`, `XL-016`, `XL-001`, `DOCS-PROOF-X0075-20261221`) had `providerDiagnostic: null`, `stopDetails: null`, and `diagnostics: [{"type": "empty_assistant_response_recovery", "details": {"retries": 1}}]`.
  - 7 Gemini errors (`XL-016`, `XL-002`) had `providerDiagnostic: null`, `stopDetails: null`, `diagnostics: []`, and `rawStopReason: "content_filter"`.
- Proposed fix:
  In `error_kind()`, keep reading structured fields only (never `errorMessage` or `content`), and extend the fallback chain after HTTP status, `stopDetails.type`, and `providerDiagnostic.category` (when not `"unknown"`):
  1. Check `diagnostics[*].details.kind` (ignoring `"unknown"` and `"http-status"`) and `diagnostics[*].type` (ignoring generic `"provider_retry_failure"`), which reports `empty_assistant_response_recovery`.
  2. Check `message.get("rawStopReason")` when it is not a normal stop token (not in `("end_turn", "stop", "STOP", "tool_use", "toolUse", "")`), which reports `content_filter`.
  3. Fall back to `"unknown"` only if none of those structured fields is present.
  Add unit tests covering both shapes.

### B3. False positive `turn-ended` while a lane is actively `state=running`
- File and lines: `lane_stall.py:72-79, 113-123`
- Failing case:
  Reproduced in isolated test (`turn-ended-fp-when-state-running`): a lane finishes a turn with `stopReason: "stop"` (e.g. before entering `waiting_background` on a monitor, or before a 30-min driver nudge), then wakes into a new turn (`session_lifecycle` `state=running`, `agent_start`, `turn_start`, `message_end` with `role=user`, `provider_wait`), and waits 11 minutes for a slow model response or compaction. Because `tail["assistant"][-1]` is still the previous turn's `stop` message, `tool_call` is `False`, and `stalls()` only exempts `state == "waiting_background"`, it falsely prints:
  `XW-STALL XL-WAKE 11 turn-ended model=anthropic/claude-opus-5-5 stop=stop state=running`
  A running turn should not fire `turn-ended` at 10 minutes; it should only hit `no-activity` at 25 minutes.
- Proposed fix:
  Exempt `tail["state"] == "running"` from `turn-ended` and/or track an active-turn flag in `read_tail()` (set active on `agent_start`, `turn_start`, or `message_end` with `role == "user"`; clear on `agent_settled` or assistant `message_end`). Require `tail["state"] not in ("running", "waiting_background")` and no new user/turn start after the last assistant message before firing `turn-ended`. Add a test for a lane woken into `state=running` and quiet for 11 minutes.

### B4. Idle housekeeping events (`loaded_surfaces_changed`, `senpi-memory.reflection-*`) count as activity, hiding stalls and breaking once-per-stall
- File and lines: `lane_stall.py:36-37, 68-71`
- Failing case:
  Observed live on running lanes during this review:
  1. `XL-019` and `XL-020` ended their turns (`state=done`, `stop=stop`, no `STATUS`) at `13:21:20Z` and `13:20:26Z`. At our `13:31:35Z` live run (10.2 and 11.1 minutes idle, past the 10-minute `turn-ended` threshold), neither was reported because three `{"type": "loaded_surfaces_changed"}` events fired at `13:26Z` in all idle sessions, advancing `tail["pos"]` and resetting `age` to `5.2m` and `5.1m`.
  2. Scanning 50 recent lanes for events emitted after `session_lifecycle: done/failed` (before any `agent_start` or nudge) showed `entry_appended` with `customType: "senpi-memory.reflection-completion"` firing minutes or 21-24 minutes into idle stalls (`XL-008`: 21.3 min after `done`; `XL-010`: 23.7 min after `failed`; `XL-016`: 4.1 min after `failed`). Advancing `tail["pos"]` on `senpi-memory.reflection-completion` resets the 25-minute `no-activity` timer right before it fires (`XL-010`) and flips `reported` back to `False` on an already-reported `turn-ended` stall (`XL-008`), causing duplicate alerts for the same stall with no agent progress.
- Proposed fix:
  Ignore idle non-agent events alongside `UI_NOISE` in `read_tail()` so they do not advance `tail["pos"]`:
  - `kind == "loaded_surfaces_changed"`
  - `kind == "entry_appended"` when `entry.customType` is a `senpi-memory.*` event (e.g. `senpi-memory.reflection-launched`, `senpi-memory.reflection-completion`).
  Add `b'"loaded_surfaces_changed"'` and `b'"senpi-memory.'` to `PARSED` (or check them before updating `tail["pos"]`), and add unit tests verifying neither event hides a stall or clears `reported`.

### B5. Spinner-heavy stalled lanes miss stalls on cold start (`mtime` stays at `now`) and overflow the 4 MiB tail in ~33 minutes
- File and lines: `lane_stall.py:35, 53-71, 108-111`
- Failing case:
  Observed live during this review:
  1. `XL-001` stalled in `state=failed` at `13:02:34Z`. At our `13:31:35Z` live run (29 minutes stalled, past the 25-minute `no-activity` threshold), `wave_status.py` did not report it and recorded `age=0.0m`, because continuous `setStatus`/`setWidget` (`omo-senpi-lsp`) spinners kept `out.jsonl`'s `mtime` at `now`. Reproduced in `spinner-fresh-mtime-cold-start-30m`: a lane already stalled for 30 minutes with fresh spinner `mtime` goes unreported for another 25 minutes on first observation (and after any spinner write during a poll interval, `at` lags by up to a poll interval).
  2. `DOCS-PROOF-X0075-20261221` emitted 3.55 MiB of spinners in 29 minutes (~126 KB/min) and `XL-001` emitted 3.38 MiB in 30 minutes (~113 KB/min) while idle. At ~126 KB/min, 33 minutes of spinning exceeds `TAIL_BYTES = 4 MiB`. Reproduced in `spinner-overflow-4mib-at-15m` and `spinner-overflow-4mib-at-26m`: once trailing spinners exceed 4 MiB, `tail["pos"]` becomes `None`, `tail["assistant"]` becomes `[]`, and `tail["state"]` becomes `None`, so `errors` and `turn-ended` cannot match at all and `no-activity` degrades to `model=- stop=- state=-`.
- Proposed fix:
  1. In `read_tail()`, track the latest real-event timestamp from `entry_appended` (`entry.timestamp`, ISO-8601 UTC) and `message_end` (`message.timestamp`, epoch ms), clamped to `<= st.st_mtime`. Use that timestamp for `lane["at"]` when present, falling back to `tail["mtime"]` when no timestamped event exists (keeps synthetic tests without timestamps working).
  2. In `state["stalls"][name]`, preserve the last known `model`, `stop`, and `state` (and error summary if relevant) so that if spinners later push past 4 MiB (`tail["pos"] is None`), the lane keeps its real `at` and metadata instead of degrading to `-`. Optionally, if the final 4 MiB contains zero non-spinner lines, step back by bounded chunks up to a small hard cap (e.g. 12 MiB total) and stop as soon as non-spinner lines are found.
  Add unit tests for cold-start spinner `mtime` with embedded event timestamps and for >4 MiB trailing spinners.

## Non-blocking points

### N1. Trade-off on healthy >25 min lab-kit waits (`waiting_background`) and silent long tool calls
- File and lines: `lane_stall.py:115-125`
- Detail: Lab lanes waiting for the shared lab kit start a background monitor polling every 10 minutes for up to 4 hours (`XL-001/prompt.md:84`), sitting in `state=waiting_background` (like `XL-042` waiting on bare-metal `intlab` boot). Similarly, a silent >25 min `eval`/`bash` tool call sits in `stop=toolUse state=running`. Both are correctly exempt from 10-min `turn-ended`, and both fire `no-activity` at 25 min with `state=waiting_background` or `stop=toolUse state=running`. This matches the brief's literal 25-minute case (a) and is documented in `CHANGES.md`, but note that healthy >25 min lab-kit or bare-metal monitor waits will generate one `XW-STALL ... no-activity ... state=waiting_background` line (and repeat every ~55 min if `run_lane_rpc.py`'s 30-min nudge wakes the lane). If that noise is unwanted, `waiting_background` could use a longer threshold (e.g. 60 min).

### N2. Empty `STATUS` file suppresses `turn-ended`
- File and lines: `wave_status.py:101-103`, `lane_stall.py:121`
- Detail: If a lane creates an empty or whitespace-only `STATUS` file, `statuses()` returns `""` (not `None`), so `status[name] is None` in `lane_stall.py:121` is `False` and `turn-ended` is skipped (caught at 25 min by `no-activity`). Checking `not status[name]` instead of `status[name] is None` treats an empty `STATUS` as missing.

### N3. `fake-ssh` in `test_lane_stall.py` does not emulate remote shell unquoting
- File and lines: `tests/test_lane_stall.py:155-157`, `wave_status.py:119`
- Detail: `collect_remote()` passes `[shlex.quote(n) for n in names]` (correct for real `ssh`, which joins arguments through a remote shell), whereas `fake-ssh` runs `exec "$@"` directly without a shell. It passes only because the test lane names need no quoting. Also, `root` in `wave_status.py:119` is not shell-quoted (pre-existing).

### N4. `XF*` skip filter uses `LANE_RE` rather than prefix `XF`
- File and lines: `wave_status.py:55, 223`
- Detail: Skipping `^XF(44|43|C)-\d{4}$` leaves standard finder lanes to `XW-NOSTATUS` while watching finder re-runs (`XF44-0248-R`, `XF44-0117-R2`) and scoring lanes (`XFC-SCORE-20261220`), which `XW-NOSTATUS` ignores. Confirming this matches the orchestrator's intent; no change needed unless all `XF*` directories should be skipped.

## Verification performed

- Hosts and boot IDs:
  - `qubes-lab-aws2` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`)
  - `aws` (`<cloud-host>`, `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`)
- Patch and file integrity:
  - Confirmed sandbox records (`CHANGES.md`, `PATCH.diff`, `SUMMARY.md`, `TESTS.md`) match `/srv/qubes-lab/runs/completion-20261212/XEN-WAVESTATUS-LABSTALL-20261221/` on `aws` by sha256.
  - Applied `PATCH.diff` (`patch -p1`) to fresh copies of live `wave_status.py`, `ledger_check.py`, and `tests/test_wave_status.py` in a temp dir: clean apply, all 4 resulting files match the sandbox copies byte-for-byte.
- Test suite:
  - Ran `/srv/lanes/xenwave/venv/bin/python -m pytest -v -p no:cacheprovider tests/` in `/srv/lanes/xenwave/orchestrator/wavestatus-labstall`: `27 passed in 0.23s`.
- Read-only live scratch run:
  - Copied `/root/.cache/xenwave/wave-status.json` to `/srv/lanes/XEN-WAVESTATUS-LABSTALL-REV-20261221/tmp/review-scratch/wave-status.json` and ran sandbox `wave_status.py --remote aws --base /srv/lanes/xenwave --state <scratch>`: exit 0 in `3.16s`, 23 lanes watched, 3 `XW-STALL` lines (`XL-007`, `XL-012`, `XL-016`, all with `error=unknown`).
  - Live `/srv/lanes/xenwave/wave_status.py` (`cbd6003826dcda97...`) and `/root/.cache/xenwave/wave-status.json` (`b527aff48bb9365f...`) sha256 verified unchanged before and after all runs.
- Isolated edge-case reproducers (temp dirs only): reproduced B1 (6 crash cases), B3 (`turn-ended` in `state=running`), B5 (cold-start spinner `mtime` and >4 MiB spinner overflow), and N2 (empty `STATUS`).
