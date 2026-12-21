# Tests

Run on aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) at 2026-12-21T12:56:24Z with the wave's venv:

```
cd /srv/lanes/xenwave/orchestrator/wavestatus-labstall
/srv/lanes/xenwave/venv/bin/python -m pytest -v -p no:cacheprovider tests/
```

Result: **27 passed** (13 new stall tests, 14 existing finder tests unchanged apart from `run()` pointing `--agent-lanes` at an empty tmp path). PATCH.diff was also applied with `patch -p1` to fresh copies of the live `wave_status.py`, `ledger_check.py` and `tests/test_wave_status.py`, and the same 27 tests passed there.

## What each new test covers

The fake lanes are tmp dirs with `started.at`, optionally `ended.at`, and an `out.jsonl` built from the event shapes found in the live transcripts (`message_end` with `stopReason`, `provider`, `model`, `content`; `tool_execution_start`; `session_lifecycle` with `state`; `setStatus` spinners; error messages with `providerDiagnostic`, `diagnostics` and `stopDetails`). STATUS files go in a fake lab-host runs dir. Every run passes `--now`, and the file mtimes are set with `os.utime`, so nothing depends on wall-clock timing.

| Test | Scenario asked for | What it checks |
|---|---|---|
| `test_lane_quiet_for_20_minutes_in_a_tool_call_is_not_reported` | healthy lane | quiet for 20 min inside a running tool call: no line |
| `test_lane_without_activity_for_25_minutes_is_reported` | case (a) | quiet for 26 min: `no-activity`; a lane quiet for 24 min: nothing |
| `test_turn_ended_without_status_is_reported_after_10_minutes` | case (b) | turn ended, no STATUS, 11 min: `turn-ended` with model and stop reason; 9 min: nothing |
| `test_writer_lane_whose_last_three_turns_failed_is_reported_with_the_error_kind` | case (c), non-XL lane | last three turns failed (two 404s, one refusal) on `XEN-LABKIT-FIX2-20261221`: `errors ... error=http-404,refusal`; the error text in the fixture never appears |
| `test_lane_with_status_done_or_blocked_is_not_reported` | finished lane | STATUS `done: ...` and `blocked: ...`, quiet for an hour: no line |
| `test_lane_with_ended_at_is_not_reported` | lane with ended.at | quiet for an hour with `ended.at`: no line |
| `test_stall_is_reported_once` | repeated run | the same stall 30 min later: no second line |
| `test_lane_is_reported_again_after_progress_and_a_new_stall` | recovery, then a new stall | a driver nudge and a new reply are activity: no line right after; 11 min later the new stall is reported again |
| `test_status_spinner_lines_do_not_count_as_activity` | idle lane with spinners | 200 `setStatus` lines written 11 min after the turn ended don't hide the stall |
| `test_lane_waiting_on_its_own_monitor_is_reported_only_after_25_minutes` | lane waiting on its own monitor | `waiting_background` after a turn: no `turn-ended` at 15 min, `no-activity ... state=waiting_background` at 26 min |
| `test_finder_lanes_are_left_to_nostatus_but_their_reruns_are_watched` | XF scope | `XF44-0001` is skipped; the re-run `XF44-0001-R` is watched |
| `test_state_file_without_a_stalls_key_keeps_its_keys` | state format | an existing state file keeps `lanes`, `progress_at` and `final_done` byte-for-byte equal; only `stalls` is added |
| `test_remote_mode_reads_the_status_of_watched_lanes_in_its_one_ssh_call` | one remote call | with `--remote` and a fake ssh, the STATUS of the watched lanes is read through the existing call: one call, and the `done` lane is skipped |

## The tests can fail

Each rule was broken on a throwaway copy of the code (the sandbox files were checked unchanged afterwards), and the suite was run on the broken copy. All 14 mutations were caught:

| Mutation | Test that failed |
|---|---|
| spinner lines counted as activity | `test_status_spinner_lines_do_not_count_as_activity` |
| `reported` flag ignored | `test_stall_is_reported_once` |
| progress doesn't reset the stall | `test_lane_is_reported_again_after_progress_and_a_new_stall` |
| STATUS `done`/`blocked` ignored | `test_lane_with_status_done_or_blocked_is_not_reported`, `test_remote_mode_reads_the_status_of_watched_lanes_in_its_one_ssh_call` |
| error kind taken from the message text | `test_writer_lane_whose_last_three_turns_failed_is_reported_with_the_error_kind` |
| HTTP status not used | `test_writer_lane_whose_last_three_turns_failed_is_reported_with_the_error_kind` |
| one error instead of three triggers `errors` | `test_lane_without_activity_for_25_minutes_is_reported` |
| 10 min threshold changed to 9 | `test_turn_ended_without_status_is_reported_after_10_minutes` |
| `ended.at` ignored | `test_lane_with_ended_at_is_not_reported` |
| tool calls ignored | `test_lane_quiet_for_20_minutes_in_a_tool_call_is_not_reported` |
| finder lanes not skipped | `test_finder_lanes_are_left_to_nostatus_but_their_reruns_are_watched` |
| lane names not passed to the ssh call | `test_remote_mode_reads_the_status_of_watched_lanes_in_its_one_ssh_call` |
| `waiting_background` ignored | `test_lane_waiting_on_its_own_monitor_is_reported_only_after_25_minutes` |
| `waiting_background` also blocks `no-activity` | `test_lane_waiting_on_its_own_monitor_is_reported_only_after_25_minutes` |

## Full pytest output

```
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-9.2.0, pluggy-1.7.0 -- /srv/lanes/xenwave/venv/bin/python
rootdir: /srv/lanes/xenwave/orchestrator/wavestatus-labstall
collecting ... collected 27 items

tests/test_lane_stall.py::test_lane_quiet_for_20_minutes_in_a_tool_call_is_not_reported PASSED [  3%]
tests/test_lane_stall.py::test_lane_without_activity_for_25_minutes_is_reported PASSED [  7%]
tests/test_lane_stall.py::test_turn_ended_without_status_is_reported_after_10_minutes PASSED [ 11%]
tests/test_lane_stall.py::test_writer_lane_whose_last_three_turns_failed_is_reported_with_the_error_kind PASSED [ 14%]
tests/test_lane_stall.py::test_lane_with_status_done_or_blocked_is_not_reported PASSED [ 18%]
tests/test_lane_stall.py::test_lane_with_ended_at_is_not_reported PASSED [ 22%]
tests/test_lane_stall.py::test_stall_is_reported_once PASSED             [ 25%]
tests/test_lane_stall.py::test_lane_is_reported_again_after_progress_and_a_new_stall PASSED [ 29%]
tests/test_lane_stall.py::test_status_spinner_lines_do_not_count_as_activity PASSED [ 33%]
tests/test_lane_stall.py::test_lane_waiting_on_its_own_monitor_is_reported_only_after_25_minutes PASSED [ 37%]
tests/test_lane_stall.py::test_finder_lanes_are_left_to_nostatus_but_their_reruns_are_watched PASSED [ 40%]
tests/test_lane_stall.py::test_state_file_without_a_stalls_key_keeps_its_keys PASSED [ 44%]
tests/test_lane_stall.py::test_remote_mode_reads_the_status_of_watched_lanes_in_its_one_ssh_call PASSED [ 48%]
tests/test_wave_status.py::test_new_leads_reported_once PASSED           [ 51%]
tests/test_wave_status.py::test_gate_failure_reported_once_and_again_on_change PASSED [ 55%]
tests/test_wave_status.py::test_missing_ledger_fails_the_gate PASSED     [ 59%]
tests/test_wave_status.py::test_missing_ledger_fails_a_zero_function_chunk PASSED [ 62%]
tests/test_wave_status.py::test_lane_whose_chunk_is_not_in_chunks_tsv_is_ignored PASSED [ 66%]
tests/test_wave_status.py::test_repeated_lead_id_counts_once PASSED      [ 70%]
tests/test_wave_status.py::test_broken_symlink_in_lane_dir_does_not_stop_the_run PASSED [ 74%]
tests/test_wave_status.py::test_old_file_in_a_new_lane_dir_is_not_reported PASSED [ 77%]
tests/test_wave_status.py::test_lane_without_status_reported_after_three_hours PASSED [ 81%]
tests/test_wave_status.py::test_malformed_lead_line PASSED               [ 85%]
tests/test_wave_status.py::test_progress_every_25_and_when_all_chunks_finished PASSED [ 88%]
tests/test_wave_status.py::test_calibration_lane_maps_to_calibration_chunk PASSED [ 92%]
tests/test_wave_status.py::test_lane_dirs_are_not_modified PASSED        [ 96%]
tests/test_wave_status.py::test_remote_mode_uses_one_ssh_call PASSED     [100%]

============================== 27 passed in 0.24s ==============================
```

## Read-only run against the live lanes

The changed copy ran twice against the live lanes, each time with a fresh copy of the live state file in `scratch/`, never the live state file itself:

```
cp /root/.cache/xenwave/wave-status.json scratch/state-final.json
/srv/lanes/xenwave/venv/bin/python wave_status.py --remote aws --base /srv/lanes/xenwave --state scratch/state-final.json
```

The sha256 of the live `wave_status.py` (`cbd60038...`) and of the live state file (`b527aff4...`) were the same before and after both runs. Neither run printed a finder line, because every finder line the live tool can print is already in the copied state.

**First run, 12:43:51Z (exit 0, 3.5 s, 38 MB RSS), 20 lanes watched:**

```
XW-STALL XL-007 28 no-activity model=ai-gateway-anthropic/claude-opus-5-5 stop=error state=failed
XW-STALL XL-008 10 turn-ended model=ai-gateway/gemini/gemini-4-carbon stop=stop state=done
XW-STALL XL-012 27 no-activity model=ai-gateway-anthropic/claude-opus-5-5 stop=error state=failed
```

- **XL-007 and XL-012** are real stalls of the kind the scope extension describes. Each lane's last assistant turns were a tool call, then two error stops, both `http-404` from the Anthropic gateway (12:13-12:14 and 12:15-12:16). After that the session went to lifecycle state `failed` and wrote nothing more. The out.jsonl of each had not changed for 28 and 27 minutes. They got `no-activity` rather than `errors` because only two of their last three assistant messages were errors (the third one back was a `toolUse`). Their drivers stayed alive, because the driver's own error check needs 20 errors in a row. At 12:45:46 and 12:46:55, 30 minutes after each session went idle, the driver's nudge woke them (the next lines in out.jsonl are the driver's prompt and a new turn). By the second run they were writing again and were no longer stalled, so the tool resets them, as its recovery rule says. The check flagged both lanes 2-3 minutes before the driver's own 30-minute nudge would have.
- **XL-008** matches case (b), the brief's original morning pattern. Its last assistant message (Gemini 4 Carbon, `stopReason` `stop`, no tool call) ended a turn at 12:31, right after the driver's 30-minute nudge, and it has no STATUS. Lifecycle state `done`. Since then only `setStatus` spinner lines had been written, which is why its file mtime looked fresh.

**Second run, 12:50:02Z, on the final code (exit 0, 2.9 s, 38 MB RSS), 19 lanes watched:**

```
XW-STALL XL-008 17 turn-ended model=ai-gateway/gemini/gemini-4-carbon stop=stop state=done
```

This is the same XL-008 stall as above. It shows again only because this run started from a new copy of the live state file, which has never seen a stall. In the live monitor it would print once. XL-007 and XL-012 were writing again by then (quiet 1.8 and 0.5 min). None of the other 16 watched lanes was quiet for more than 6 minutes. XL-005 (state `done`, last stop `stop`, quiet 5.9 min) and XL-042 (`waiting_background`) were the closest. XL-042 waits on its own monitor, so it doesn't get `turn-ended`.

Lanes the run left out, as intended: the `XF44-`, `XF43-` and `XFC-` finder lanes. Also left out: 15 lanes with `started.at` and no `ended.at` whose STATUS on the lab host starts with `done` or `blocked` (counted right after the run), for example `XL-002`, `POSTJUDGE-20261221-1023-1` and nine writer lanes started on 15 Dec whose drivers ended without writing `ended.at` (`COMMUNITY-SEC-DRAFT`, `REV-1041-BEN` and others). Without the STATUS filter these nine would each be reported as quiet for about 8,000 minutes.
