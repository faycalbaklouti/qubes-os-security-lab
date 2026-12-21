# wave_status.py stall check, round 2: fixes for the Gemini 4 Neon review

This round fixes all 5 blocking and 4 non-blocking points of XEN-WAVESTATUS-LABSTALL-REV-20261221. A failure inside the stall check can no longer cost the finder lines. Error stalls now name their structured kind. A lane that is in a new turn no longer counts as turn-ended. Idle housekeeping lines no longer count as activity. Lanes with a lot of spinner output are dated from their own event timestamps.

The command line, the existing XW-* finder lines, the state keys `lanes`, `progress_at` and `final_done`, the single ssh call, the 4 MiB tail read and the rule that no message text is printed are all unchanged.

`PATCH.diff` is round 2 against round 1 (`ORIG/`, which matches `/srv/lanes/xenwave/orchestrator/wavestatus-labstall/` byte for byte). `PATCH-vs-live.diff` is the whole change against the live `/srv/lanes/xenwave/wave_status.py` and `tests/test_wave_status.py`. It applies cleanly to fresh copies of both, and the 61 tests pass on the result. `ledger_check.py` is the same as the live one.

## Blocking points

| Point | Cause | Fix |
|---|---|---|
| B1 a stall-check failure kills the run | unguarded nested `.get()` on transcript JSON, `OSError` on `out.jsonl` or the agent dir, a malformed `state["stalls"]`, and the remote `statuses()` opening `STATUS` with no `try` | `field()` and `objects()` read nested JSON and give `None` or `[]` when a level has the wrong type. `running_lanes()` and `stalls()` catch `OSError`; a lane whose `out.jsonl` can't be read is skipped with one line on stderr. A `stalls` entry that isn't in the expected form (non-dict, non-numeric `at`, `seen` fields that aren't strings) is replaced. `statuses()` treats an unreadable `STATUS` as missing. `main()` runs the stall check in `try/except Exception`: on an error it prints one line to stderr and still prints the finder lines and saves their state. |
| B2 `error=unknown` for common errors | `error_kind()` read only the HTTP status, `stopDetails.type` and `providerDiagnostic.category` | After the HTTP status it takes the first structured kind that says more than `unknown`, `http-status` or `provider_retry_failure`, in this order: `stopDetails.type`, `providerDiagnostic.category`, `diagnostics[].details.kind`, `diagnostics[].type`, then `rawStopReason` unless it's a normal stop (`end_turn`, `stop`, `STOP`, `tool_use`, `toolUse`). The live shapes now give `empty_assistant_response_recovery` and `content_filter`. It never reads `errorMessage` or `content`. |
| B3 turn-ended while `state=running` | only `waiting_background` was exempt, and the previous turn's `stop` message was still the last assistant message | `errors` and `turn-ended` now need a session that has settled: its state is neither `running` nor `waiting_background`, and no tool call is open. A lane woken into a new turn is reported only as `no-activity` after 25 min. The live transcripts show the matching order: `agent_settled` always comes before `waiting_background`, `done` or `failed`, and a nudge starts with `session_lifecycle running`. |
| B4 housekeeping counts as activity | `loaded_surfaces_changed` and `entry_appended` `senpi-memory.*` moved `pos` | Both are housekeeping now, like the spinners: they don't move `pos` or the activity time, so they can't reset the timers or clear `reported`. A survey of 200 live tails found these two, plus the spinners, to be the only lines an idle session writes on its own. |
| B5 spinners on cold start and past 4 MiB | `at` was the file mtime when a run first saw the line, and a tail of spinners only lost every field | `at` is taken from the last activity line's own timestamp when it is a `session_lifecycle` (`lifecycle.observedAt`) or `message_end` (`message.timing.endedAt`) line, capped at the file mtime. An idle session's tail always ends with one of these. Other lines keep the mtime rule, so synthetic tests without timestamps behave as before. Each lane's state entry now keeps `seen`: the reason class and the model, stop and state words. A later run whose 4 MiB hold only spinners (`pos` is None) keeps the entry, its time and its fields, and prints the right reason. No extra read beyond 4 MiB was needed. |

## Non-blocking points

| Point | Fix |
|---|---|
| N1 healthy long waits in `waiting_background` give a no-activity line at 25 min | A lane in `waiting_background` gets `no-activity` after 60 min (`WAIT_SECONDS`). `run_lane_rpc.py` nudges a waiting lane after 30 min of quiet (`NUDGE_AFTER = 1800`), so a healthy wait shows activity before 60 min. A silent tool call in `state=running` still fires at 25 min, as the brief's case (a) asks: after 25 min a single tool call deserves a look. |
| N2 an empty `STATUS` suppresses turn-ended | `turn-ended` now checks `not status[name]`, so an empty or whitespace-only `STATUS` counts as missing. |
| N3 the fake ssh doesn't unquote like a remote shell, and `root` isn't quoted | `collect_remote()` quotes `root` as well as the lane names. Both fake-ssh scripts now run their arguments through `sh -c "$*"`, as sshd does. A new test uses a lanes root with a space in it; it fails on round 1's code. |
| N4 the `XF*` skip uses `LANE_RE` | Kept on purpose: standard finder lanes have XW-NOSTATUS, while re-runs (`XF44-0248-R`) and scoring lanes (`XFC-SCORE-20261220`) don't, so they stay watched. The finder test now also covers a scoring lane. |

## Also changed

`token()` is applied once, when `seen` is built, and the printed line uses those words as they are. `read_tail()` also catches `RecursionError` from deeply nested JSON. The module docstring describes the new rules. Changed non-test lines: `lane_stall.py` +115/-56, `wave_status.py` +9/-3. Most of the growth is the docstring, the `seen` state and the type guards that B1 asked for.
