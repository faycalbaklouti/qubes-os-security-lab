# Tests for round 2 of the stall check

All 61 tests pass on aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`). That is the 27 from round 1, with four of them adjusted, plus 34 new ones (15 new functions, 3 of them parametrized). The verbose log is in `test-output.txt`.

```
$ cd /srv/lanes/xenwave/orchestrator/wavestatus-labstall-fix2
$ /srv/lanes/xenwave/venv/bin/python -m pytest -v -p no:cacheprovider tests/
============================== 61 passed in 1.07s ==============================
```

## The new tests fail on round 1

The same test files were run against round 1's `wave_status.py` and `lane_stall.py` from `ORIG/`. Result: `20 failed, 41 passed`. The table shows which ones fail on round 1. The few that pass there cover shapes or cases round 1 already handled by chance, and they stay as guards.

| Review point | Test | Round 1 | Round 2 |
|---|---|---|---|
| B1 bad field types | `test_unexpected_field_types_in_out_jsonl_keep_finder_lines[0-5]`: `lifecycle` as a string, `providerDiagnostic` as a string, `diagnostics[].details` as a string, `stopDetails` as a string, non-string provider and model, `content` as an int. Each runs alongside a finder lane with two new leads. | 6 fail (crash, no output) | pass; the finder lines and one XW-STALL line are printed, and a second run prints nothing |
| B1 bad field types (more shapes) | `[6-10]`: `message` as a list, `endedAt` as a string, `observedAt` as an int, a JSON list line, a JSON number line | pass (round 1 never reached these fields) | pass |
| B1 `OSError` on out.jsonl | `test_unreadable_out_jsonl_skips_only_that_lane` (out.jsonl is a directory) | fail | pass; the other lane is still reported |
| B1 `OSError` on the agent dir | `test_agent_dir_that_cannot_be_listed_keeps_finder_lines` (`--agent-lanes` is a file) | pass (`isdir` check) | pass |
| B1 `OSError` on STATUS | `test_unreadable_status_counts_as_missing` (STATUS is a directory) | pass locally (round 1's `isfile` skips a directory; the review's race case can't be made in a test without timing) | pass; `open()` is now in `try/except OSError` |
| B1 corrupt `state["stalls"]` | `test_malformed_stalls_state_is_replaced[...]`: `"corrupt"`, a string entry, an entry without `at`, `at` as a string, `seen.end` as null | 2 fail | pass |
| B1 isolation | `test_stall_check_failure_keeps_finder_lines_and_their_state` (`stalls()` raises) | fail | pass; finder lines printed, leads saved, nothing repeated on the next run |
| B2 | `test_error_kind_uses_structured_fields[...]`: http-404, refusal, `empty_assistant_response_recovery`, `content_filter`, unknown, malformed `diagnostics` | 2 fail | pass |
| B2 | `test_errors_line_names_empty_reply_and_content_filter` (full XW-STALL line) | fail (`error=unknown`) | pass |
| B3 | `test_lane_woken_into_a_new_turn_is_not_turn_ended` (nudge, `running`, `agent_start`, `turn_start`, user message, `provider_wait`, quiet 11 min) | fail (false turn-ended) | pass; nothing at 11 min, `no-activity ... state=running` at 26 min |
| B4 | `test_idle_housekeeping_lines_neither_hide_nor_repeat_a_stall` (`loaded_surfaces_changed` x3 during the stall, then `senpi-memory.reflection-completion` after it was reported) | fail | pass; reported at 11 min, not again |
| B5 cold start | `test_cold_start_on_a_spinning_lane_counts_from_the_last_event_time` (`observedAt` 30 min ago, fresh spinner mtime) | fail | pass; `turn-ended` with 30 min |
| B5 timestamps capped | `test_event_time_is_never_later_than_the_file` | pass | pass |
| B5 past 4 MiB | `test_spinners_beyond_the_tail_keep_the_stall_and_its_fields` (4 MiB+ of spinners on a reported lane and on a quiet one) | fail | pass; `pos` is None, the reported lane stays quiet, the quiet lane is reported with its real fields |
| N1 | `test_lane_waiting_on_its_own_monitor_is_reported_only_after_60_minutes` (replaces the 25 min test) | fail | pass |
| N2 | `test_empty_status_counts_as_missing` | fail | pass |
| N3 | `test_remote_mode_quotes_a_lanes_root_with_a_space` (fake ssh runs `sh -c "$*"`) | fail (remote collector traceback) | pass |
| N4 | `test_finder_lanes_are_left_to_nostatus_but_their_reruns_and_scoring_lanes_are_watched` | pass (behaviour kept) | pass |

## Round 1 tests that changed

- `test_lane_waiting_on_its_own_monitor_is_reported_only_after_25_minutes` became the 60-minute test above (N1).
- The finder re-run test also covers `XFC-SCORE-20261220` (N4).
- Both remote-mode tests (`test_remote_mode_uses_one_ssh_call` in `test_wave_status.py` and `test_remote_mode_reads_the_status_of_watched_lanes_in_its_one_ssh_call`) now use a fake ssh that unquotes through `sh -c "$*"` (N3). Both still count exactly one ssh call.

The other 23 round-1 tests are unchanged and pass. They cover the finder lines, the once-per-stall rule, spinners, done or blocked STATUS, `ended.at`, the state keys, and the single ssh call.

## Read-only live check

Run at 2026-12-21T15:07:21Z on aws2 against live `/srv/lanes` and the lab host, with a copy of the live state file. The live `wave_status.py` and `~/.cache/xenwave/wave-status.json` have the same sha256 before and after (`LIVE-UNCHANGED`). The live state file has no `stalls` key, because the live tool doesn't have the stall check yet, so this was a cold start.

```
$ wave_status.py --remote aws --base /srv/lanes/xenwave --state <scratch copy>
XW-STALL XL-005 27 no-activity model=ai-gateway-anthropic/claude-opus-5-5 stop=error state=failed
XW-STALL XL-021 16 errors model=ai-gateway-anthropic/claude-opus-5-5 stop=error state=failed error=content_filter,empty_assistant_response_recovery
XW-STALL XL-022 10 turn-ended model=ai-gateway/gemini/gemini-4-neon stop=stop state=done
XW-STALL XL-027 25 turn-ended model=ai-gateway/gemini/gemini-4-neon stop=stop state=done
XW-STALL XL-029 22 turn-ended model=ai-gateway/gemini/gemini-4-carbon stop=stop state=done
rc=0, 3.88 s, stderr empty
```

None of the five lanes has a STATUS on the lab host or an `ended.at`. Each line was checked against the lane's tail, using event types and structured fields only:

- **XL-005** has these last assistant messages: one `toolUse`, then two `error` (`empty_assistant_response_recovery`), then `agent_settled`, then `session_lifecycle failed` at 14:40:08Z. That is only two errors in a row, so `errors` doesn't apply, and the last message is an error, so `turn-ended` doesn't either. After 27 min of quiet it is `no-activity`, which is right. 34 housekeeping lines come after it.
- **XL-021** ended three assistant turns in errors (`content_filter`, `content_filter`, `empty_assistant_response_recovery`) and went `failed` at 14:50:38Z. Spinners and memory lines then kept its mtime at 14:59:12Z (10,205 housekeeping lines in the tail). Round 1 would have counted from the mtime and printed `error=unknown`. Round 2 counts 16 min from the `failed` event's own time and names both kinds (B2, B5).
- **XL-022** ended its turn with `stop` and went `done` at 14:56:43Z, with 24,080 spinner lines after that. It reads as turn-ended at 10 min.
- **XL-027** (`done` at 14:41:41Z, mtime 14:49:00Z) and **XL-029** (`done` at 14:45:08Z, mtime 14:49:15Z) also ended their turns without STATUS. Their minutes count from the `done` event, not from the later memory and surface lines. Round 1 would have shown about 18 and 18 min.

The three lanes the review reported are no longer watched. XL-007 and XL-012 now have a STATUS starting with `blocked`, and XL-016 has `ended.at`.
