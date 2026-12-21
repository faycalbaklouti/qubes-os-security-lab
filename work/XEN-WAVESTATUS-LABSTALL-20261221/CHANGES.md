# wave_status.py: XW-STALL check for every running lane

The status tool now also reports lanes on aws2 that stopped making progress while their process stayed alive. It prints one new kind of line:

```
XW-STALL <lane> <minutes> <reason> model=<provider/model> stop=<stopReason> state=<lifecycle state>[ error=<kinds>]
```

The monitor's `^XW-` filter matches it, so nothing changes on the monitor side. The command line, the existing XW- lines and the existing keys of the state file stay as they were.

## Which lanes are watched

A lane is watched when all of these hold:

- `/srv/lanes/<LANE>` on aws2 has `started.at` and no `ended.at`;
- `/srv/qubes-lab/runs/completion-20261212/<LANE>/STATUS` on the lab host doesn't start with `done` or `blocked` (case-insensitive, as in `run_lane_rpc.py`);
- the lane is not a finder lane (`XF44-NNNN`, `XF43-NNNN`, `XFC-NNNN`), which XW-NOSTATUS already covers. Finder re-runs such as `XF44-0248-R` don't match that pattern, so they are watched.

This covers lab, writer, judge and every other lane, as the scope extension asked.

## When a lane is reported

"Activity" means a line appended to `out.jsonl`, except the status spinners (`extension_ui_request` with method `setStatus`, `setWidget` or `notify`). <minutes> counts from the last activity.

| reason | condition |
|---|---|
| `errors` | the last three assistant messages ended in `stopReason` `error`, and no activity for 10 min |
| `turn-ended` | the last assistant message ended the turn (`stopReason` not `error`, no tool call in it and no tool started after it), the lane has no STATUS, the session isn't in `waiting_background`, and no activity for 10 min |
| `no-activity` | no activity for 25 min |

They are checked in that order, so a lane gets the most specific reason. `error=` lists the distinct kinds of the three errors: `http-<status>` (for example `http-404`, `http-502`), else the stop detail (`refusal`) or the provider's error category (`network`, `provider_unavailable`), else `unknown`. The line never carries message text. Each field is reduced to `[A-Za-z0-9._:/+-]`, at most 60 characters, and an unknown field prints as `-`.

Each stall is printed once. The lane is printed again only after new activity followed by a new stall. The state lives in a new key, `state["stalls"]`, holding one entry per watched lane: `pos` (byte offset where the last activity line ends), `at` (when a run first saw that offset) and `reported`. Lanes that stop being watched drop out of the key on the next run.

## Three choices that differ from the brief's literal wording

1. **Spinner lines don't count as a change to out.jsonl.** The brief's case (a) says "out.jsonl hasn't changed for 25 minutes". Idle sessions keep writing `setStatus` spinner lines on their own, though. XL-008 had 13,456 of them after its last real event, and its file mtime was 0 minutes old while the agent had been idle for 20 minutes. A plain mtime test would never fire on such a lane. `run_lane_rpc.py` ignores the same three methods for its own `EVENT_STALL` check (`UI_NOISE`). So the tool tracks the offset of the last non-spinner line instead of the mtime. The time of that line comes from the file's mtime when a run first sees the offset, because most events carry no timestamp. A lane whose spinners kept writing is therefore counted from that run (at most 5 minutes late when the monitor runs every 5 minutes), and a lane first seen when it was already quiet is counted from its real mtime.
2. **`waiting_background` blocks `turn-ended` only.** A session that ended its turn to wait on its own monitor, background command or cell has lifecycle state `waiting_background` and isn't stuck. Case (b) would flag it 10 minutes after the turn ended, so `turn-ended` skips that state. `no-activity` still applies after 25 minutes, so a lane whose monitor died is still found. A long build that prints nothing for 25 minutes is reported once too, with `state=waiting_background` in the line, so the orchestrator can tell that case apart.
3. **The STATUS read rides on the existing ssh call.** The tool already makes one ssh call to the lab host for the finder lanes. The watched lane names are now passed as extra arguments to that same call (quoted with `shlex.quote`), and the collector returns `[finder lanes, {lane: first STATUS line or null}]`. A run still makes exactly one remote call, and a test counts it.

## Lane-driver behaviour worth knowing when reading the lines

- `run_lane_rpc.py` nudges an idle lane without STATUS every 30 min, up to 16 times. A nudge and the model's reply are activity. A lane whose model keeps declining is therefore reported again about 10 minutes after each nudge: one `turn-ended` line every 40 minutes, until the lane writes STATUS or the driver gives up. This follows the brief's rule (progress, then a new stall) and makes a refusing lane impossible to miss.
- The driver stops a lane itself after 20 error turns in a row (`MAX_ERROR_STREAK`). The `errors` case fires earlier, when retries stopped and the session went quiet after three errors, as XL-007 and XL-012 did today (404s from the gateway, state `failed`).

## Files

| File | Change |
|---|---|
| `wave_status.py` | `--agent-lanes DIR` (default `/srv/lanes`); the collector also returns the STATUS lines of the watched lanes; `main()` appends `lane_stall.stalls()` output to the existing lines; docstring and `--help` mention XW-STALL |
| `lane_stall.py` (new) | the check: running lanes, tail reader (last 4 MiB), error kinds, once-per-stall state. A separate module because wave_status.py already has 180 lines of code and the check is a distinct decision (lane health vs. finder results) |
| `tests/test_lane_stall.py` (new) | 13 tests, see TESTS.md |
| `tests/test_wave_status.py` | `run()` passes `--agent-lanes` to an empty tmp path, so the finder tests don't read the real `/srv/lanes` |

Install: copy `wave_status.py`, `lane_stall.py` and both test files next to the live `wave_status.py` in `/srv/lanes/xenwave/`, or apply `PATCH.diff` there with `patch -p1` (checked on copies of the live files: it applies cleanly and all 27 tests pass on the result). The live state file needs no migration: its first run adds `stalls` and leaves the other keys alone.

Cost per run, measured on aws2: the stall check alone took 0.5 s for 35 running lanes with 895 MB of transcripts. It reads each `out.jsonl` only from its last 4 MiB. Only lines that may be one of the four event types it needs go through `json.loads`. The whole live run, finder side and ssh call included, took 2.9-3.5 s at 38 MB peak RSS.

Not changed: the live `/srv/lanes/xenwave/wave_status.py` and its state file `~/.cache/xenwave/wave-status.json` (sha256 checked before and after every run, both unchanged), and no lane was started, stopped or resumed.
