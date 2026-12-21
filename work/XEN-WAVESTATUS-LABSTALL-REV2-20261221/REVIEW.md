VERDICT: accept

Independent second-family re-review of `XEN-WAVESTATUS-LABSTALL-FIX2-20261221` (`/srv/lanes/xenwave/orchestrator/wavestatus-labstall-fix2/` on `aws2` and `/srv/qubes-lab/runs/completion-20261212/XEN-WAVESTATUS-LABSTALL-FIX2-20261221/` on `aws`) against `XEN-WAVESTATUS-LABSTALL-REV-20261221/REVIEW.md`.

All 5 blocking and 4 non-blocking points from round 1 are fixed. All 61 pytest tests pass, both `PATCH.diff` and `PATCH-vs-live.diff` apply cleanly and match the sandbox files byte-for-byte, and a read-only scratch-state live run confirmed accurate stall detection without false positives, crashes, or transcript text leaks.

## Round-1 review points

### Blocking points

1. B1 (stall-check failure kills the finder run): **fixed**
   - `wave_status.py:96-106`: `statuses()` wraps `open(path, errors="replace")` in `try/except OSError: pass`, leaving `status[name] = None` when `STATUS` is missing, unreadable, or deleted mid-run.
   - `wave_status.py:231-235`: `lane_stall.stalls()` runs inside `try/except Exception as e:`, printing one line to `sys.stderr` while keeping `update()` finder lines and calling `save_state()`.
   - `lane_stall.py:54-65`: `field()` and `objects()` guard nested JSON traversal against non-dict and non-list values.
   - `lane_stall.py:68-75`: `running_lanes()` catches `OSError` on `os.listdir(root)`.
   - `lane_stall.py:113-115`: `json.loads(line)` catches `(ValueError, RecursionError)` (which also covers `UnicodeDecodeError`).
   - `lane_stall.py:162`: joins `str(v)` safely on non-string `provider` or `model`.
   - `lane_stall.py:170, 174-187`: validates `state["stalls"]` is a dict and each entry has numeric `at` plus a `seen` dict with all five string fields, replacing malformed entries; skips `FileNotFoundError` silently and logs other per-lane `OSError` to `sys.stderr` without aborting other lanes.
   - Tests: `tests/test_lane_stall.py:207-252` (19 test cases), plus additional stress checks during this review (invalid UTF-8, deep JSON recursion, 5 MiB single line, empty/truncated/directory/broken-symlink `out.jsonl`).

2. B2 (`error_kind()` printed `error=unknown` for common live error shapes): **fixed**
   - `lane_stall.py:50-51, 136-147`: reads structured fields only (never `errorMessage`, `content`, or `stopDetails.explanation`) in order: `providerDiagnostic.httpStatus`, `diagnostics[].details.statusCode`, `stopDetails.type`, `providerDiagnostic.category`, `diagnostics[].details.kind`, `diagnostics[].type`, and non-normal `rawStopReason`, skipping `GENERIC_KINDS = ("unknown", "http-status", "provider_retry_failure")`.
   - Live metadata audit across 150 recent `/srv/lanes/*/out.jsonl` tails found 99 error turns with 0 `unknown` (`42 empty_assistant_response_recovery`, `25 refusal`, `11 http-404`, `11 http-502`, `10 content_filter`), and 0 error turns carrying `anthropic_input_transformations` or `rawStopReason="tool_calls"`.
   - Live scratch run emitted `error=empty_assistant_response_recovery` for `XL-005` and recorded `content_filter,empty_assistant_response_recovery` for `XL-021`.
   - Tests: `tests/test_lane_stall.py:255-271`.

3. B3 (false positive `turn-ended` while `state=running`): **fixed**
   - `lane_stall.py:155-161`: `settled = not tool_call and tail["state"] not in ("running", "waiting_background")`; both `errors` and `turn-ended` require `settled`.
   - Live metadata audit across 150 recent lanes found 0 instances of `agent_start` or `turn_start` occurring without `session_lifecycle` `state=running`.
   - Observed live on `XL-025` (`stop=stop`, `state=running`): `seen.end` stayed `""` instead of `turn`.
   - Tests: `tests/test_lane_stall.py:274-281`.

4. B4 (idle housekeeping events counted as activity): **fixed**
   - `lane_stall.py:48-49, 78-82, 117-118`: `PARSED` includes `b'"loaded_surfaces_changed"'` and `b'"senpi-memory.'`; `housekeeping()` ignores `extension_ui_request` (`setStatus`, `setWidget`, `notify`), `loaded_surfaces_changed`, and `entry_appended` entries whose `entry.customType` starts with `"senpi-memory."` before updating `tail["pos"]` or `tail["at"]`.
   - Live metadata audit across 150 recent lanes confirmed 0 other non-housekeeping events appear after `session_lifecycle` `done`/`failed`/`idle` before a new turn (apart from the driver's exit footer `## driver end: STATUS`, which runs when `ended.at` is written).
   - Tests: `tests/test_lane_stall.py:284-292`.

5. B5 (spinner-heavy lanes missed cold-start stalls via `mtime` and overflowed 4 MiB tail): **fixed**
   - Cold start (`lane_stall.py:85-93, 119, 186`): `event_time()` reads `message.timing.endedAt / 1000` for `message_end` and ISO-8601 `lifecycle.observedAt` for `session_lifecycle`, clamped to `min(tail["at"], tail["mtime"])`, falling back to `tail["mtime"]` when absent. Live audit confirmed 0 missing `observedAt` across 5,910 `session_lifecycle` events, 0 missing `timing.endedAt` across assistant `message_end` events, and every idle stalled lane's last non-housekeeping line is `session_lifecycle`.
   - >4 MiB spinner overflow (`lane_stall.py:150-164, 181-188`): `state["stalls"][name]` saves `seen` (`end`, `errors`, `model`, `stop`, `state`) with `pos`, `at`, and `reported`; when a later run gets `tail["pos"] is None`, `tail["pos"] not in (None, lane.get("pos"))` is `False`, retaining `at`, `reported`, and `seen` without reading past 4 MiB.
   - Observed live on `XL-027` (`age=23.7m` vs `mtime=7.6m`), `XL-029` (`age=20.2m` vs `mtime=4.4m`), `XL-031` (`age=17.3m` vs `mtime=10.9m`), and `XL-021` (`age=6.9m` vs `mtime=0.6m`).
   - Tests: `tests/test_lane_stall.py:295-315`.

### Non-blocking points

1. N1 (`waiting_background` threshold vs 25 min active silence): **fixed**
   - `lane_stall.py:44, 194`: uses `WAIT_SECONDS = 60 * 60` when `seen["state"] == "waiting_background"` and keeps `STALL_SECONDS = 25 * 60` for `running` / silent tool calls. Matches `/srv/lanes/run_lane_rpc.py:18` (`NUDGE_AFTER = 1800`, 30 min).
   - Tests: `tests/test_lane_stall.py:140-146`.

2. N2 (empty `STATUS` file suppressed `turn-ended`): **fixed**
   - `lane_stall.py:192`: checks `not status[name]` so an empty or whitespace-only `STATUS` counts as missing.
   - Tests: `tests/test_lane_stall.py:318-320`.

3. N3 (`fake-ssh` unquoting and unquoted `root`): **fixed**
   - `wave_status.py:121`: passes `[shlex.quote(a) for a in [root] + names]`.
   - `tests/test_lane_stall.py:24` and `tests/test_wave_status.py:189`: both `fake-ssh` scripts run `exec sh -c "$*"`.
   - Tests: `tests/test_lane_stall.py:323-336`, plus review stress check with `-weird`, spaces, single quotes, `$(...)`, and `;` in lane names (0 command execution, 1 SSH call).

4. N4 (`XF*` skip filter uses `LANE_RE`): **confirmed / fixed**
   - `wave_status.py:51, 225`: standard finder lanes stay on `XW-NOSTATUS`, while finder re-runs (`XF44-0001-R`) and scoring lanes (`XFC-SCORE-20261220`) stay watched.
   - Tests: `tests/test_lane_stall.py:149-154`.

## Safety and operational checks

- No false positives: all 12 active non-done/blocked watched lanes in the live scratch run were verified against their `out.jsonl` metadata. Active running lanes (`DOCS-PROOF-X0075-20261221`, `XEN-WAVE-TRIAGE-B4-20261221`, `XEN-WAVESTATUS-LABSTALL-REV2-20261221`, `XL-025`, `XL-032`, `XV-015S`) and `<10m` `XL-021` stayed silent; stalled lanes (`XL-005`, `XL-027`, `XL-029`, `XL-031`) fired once on run 1, and `XL-022` fired once on run 2 right after crossing 10.0 min with 0 duplicates.
- No crashes on bad JSON or `OSError`: verified with `pytest` and isolated stress tests covering invalid UTF-8 bytes, deeply nested JSON (`RecursionError`), a 5 MiB single line, empty/truncated `out.jsonl`, broken symlink, directory `out.jsonl`, directory `STATUS`, and malformed `state["stalls"]`.
- No transcript message text leaked: verified by code inspection (`lane_stall.py:131-164, 199-200`), live `state.json` inspection, and an 8-field sentinel injection test covering `errorMessage`, `content[].text`, `content[].thinking`, `stopDetails.explanation`, `providerDiagnostic.message`, `diagnostics[].message`, `diagnostics[].details.message`, and `entry.data` (0 sentinel bytes in stdout, stderr, or `state.json`).
- Single SSH call: `wave_status.py:121, 226` collects finder lanes and watched-lane `STATUS` in one `ssh` invocation, verified by both remote tests and our metacharacter stress test (`calls == 1`).
- Bounded reads: `lane_stall.py:46, 99-103` reads at most `TAIL_BYTES` (4,194,304 bytes); verified via a counting wrapper on a 12.01 MiB file (`read_bytes == [4194304]`).

## Minor notes (non-blocking)

- In `lane_stall.py:89` and `lane_stall.py:183`, Python's `isinstance(x, (int, float))` accepts `bool` (`True`/`False`), and `lane_stall.py:183` does not check `math.isfinite(at)` on state loaded from disk. Real transcripts and `wave_status.py`-written state never emit booleans or non-finite floats there, and even manually injected `-Infinity` is caught cleanly by `wave_status.py:231-234` without losing finder output.
- On a cold start where trailing spinners already exceed 4 MiB before the first run, the lane falls back to first-seen time with `model=- stop=- state=-` (warm runs retain `seen` and `at`, and none of the 37 live running lanes had >4 MiB of trailing spinners).

## Verification performed

- Hosts and boot IDs: `qubes-lab-aws2` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), `aws` (`<cloud-host>`, `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`).
- Artifact and patch integrity:
  - All files in `/srv/qubes-lab/runs/completion-20261212/XEN-WAVESTATUS-LABSTALL-FIX2-20261221/` match the sandbox copies on `aws2` byte-for-byte by sha256.
  - `PATCH.diff` applied cleanly (`patch -p1`) to round 1 (`wavestatus-labstall/`) and matched all 5 files byte-for-byte.
  - `PATCH-vs-live.diff` applied cleanly (`patch -p1`) to copies of live `/srv/lanes/xenwave/{wave_status.py,ledger_check.py,tests/test_wave_status.py}` and matched all 5 sandbox files byte-for-byte.
- Test suite:
  - `/srv/lanes/xenwave/venv/bin/python -m pytest -v -p no:cacheprovider tests/` in `/srv/lanes/xenwave/orchestrator/wavestatus-labstall-fix2`: `61 passed in 1.05s`.
- Read-only scratch-state live run (copy of `/root/.cache/xenwave/wave-status.json` in `/srv/lanes/XEN-WAVESTATUS-LABSTALL-REV2-20261221/tmp/review-scratch/wave-status.json`):
  - Run 1 (cold stalls): `rc=0`, `2.89s`, stderr empty, 4 `XW-STALL` lines (`XL-005` 22m `errors` `empty_assistant_response_recovery`, `XL-027` 24m `turn-ended`, `XL-029` 21m `turn-ended`, `XL-031` 18m `turn-ended`).
  - Run 2 (warm idempotency): `rc=0`, `3.09s`, stderr empty, 0 repeats, 1 new line (`XL-022` 10m `turn-ended` after crossing 10.0 min).
  - Verified live `/srv/lanes/xenwave/wave_status.py` (`cbd6003826dcda97...`), `/root/.cache/xenwave/wave-status.json` (`b527aff48bb9365f...`), and all sandbox files unchanged by sha256 before and after all runs.
