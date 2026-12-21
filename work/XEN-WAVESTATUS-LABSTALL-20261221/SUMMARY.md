# XEN-WAVESTATUS-LABSTALL-20261221: summary

STATUS: `done: 27 tests pass`

The status tool's sandbox copy now prints `XW-STALL <lane> <minutes> <reason> model=... stop=... state=...[ error=...]` for any running lane on aws2 that stopped making progress. This follows the scope extension: every lane with `started.at`, no `ended.at` and no `done`/`blocked` STATUS is watched, except the XF finder lanes. The three reasons are `errors` (case c), `turn-ended` (case b) and `no-activity` (case a). Each stall is reported once, and again only after progress and a new stall. The live tool and its state file were not touched (sha256 unchanged before and after every run).

## Where things are

| What | Path |
|---|---|
| Sandbox (aws2) | `/srv/lanes/xenwave/orchestrator/wavestatus-labstall/` |
| Untouched copies | `ORIG/wave_status.py`, `ORIG/tests/test_wave_status.py` |
| Changed tool | `wave_status.py`, new `lane_stall.py` |
| Tests | `tests/test_lane_stall.py` (13 new), `tests/test_wave_status.py` (14 existing, `run()` points `--agent-lanes` at a tmp path) |
| Records (lab host) | `/srv/qubes-lab/runs/completion-20261212/XEN-WAVESTATUS-LABSTALL-20261221/`: CHANGES.md, TESTS.md, PATCH.diff, SUMMARY.md, STATUS |

PATCH.diff holds all four files, so `patch -p1` in `/srv/lanes/xenwave/` installs the change. This was checked on copies of the live files: it applies cleanly and all 27 tests pass on the result.

## Results

- Tests: 27 passed (TESTS.md has the full output). 14 deliberate mutations of the new rules, each on a throwaway copy, were all caught by the test named for that rule.
- Live read-only run 1 (12:43Z): three lines. XL-007 and XL-012 had sat for 27-28 minutes in state `failed` after two gateway 404 errors, with their drivers alive. That is the writer/judge pattern from the scope extension, seen here in lab lanes. XL-008 was idle after a plain `stop` turn following the driver's nudge, with no STATUS: the morning's refusal pattern. TESTS.md explains each line.
- Live read-only run 2 (12:50Z, final code): only XL-008. XL-007 and XL-012 had been woken by their drivers' 30-minute nudges at 12:45-12:47, so the check had flagged them 2-3 minutes before the driver itself acted.
- Cost: the stall check reads 35 lanes (895 MB of transcripts, last 4 MiB of each) in 0.5 s. The whole run, ssh call included, takes about 3 s.

## Decisions the reviewer should check

These are explained in CHANGES.md.

1. Status spinner lines (`setStatus`, `setWidget`, `notify`) don't count as a change to out.jsonl. Without this, case (a) never fires on an idle session, because the spinners keep the file's mtime fresh: XL-008 had 13,456 spinner lines after its last real event. The lane driver ignores the same lines.
2. A session in `waiting_background` (waiting on its own monitor or background job) is exempt from `turn-ended` but not from `no-activity`.
3. The STATUS read rides on the tool's existing single ssh call. Lane names go in as quoted arguments.
4. With the driver's nudge every 30 minutes, a lane whose model keeps declining is reported again about every 40 minutes. The brief's rule (progress, then a new stall) gives this, and it keeps such a lane visible.

## Follow-ups for the orchestrator

- When installing, add an `XW-STALL` row to the monitor table in `/srv/lanes/xenwave/README.md` (section "Progress monitor"). The README isn't part of the sandbox, so I didn't edit it.
- The review by another model family that the brief asks for before installation has not happened yet. Lanes can't start subagents.
- Nine writer lanes from 15 Dec (`COMMUNITY-SEC-DRAFT`, `REV-1041-BEN` and others) have `started.at` and no `ended.at`, though their transcripts end with `## driver end: STATUS ...`. Their drivers were probably killed before `run_lane2.sh` wrote `ended.at`. The STATUS filter keeps them out of XW-STALL. Any other tool that treats "no ended.at" as "running" counts them wrongly.

## Model record

Taken from this lane's own transcripts (each assistant message's provider and model):

| Step | Model |
|---|---|
| Survey of the tool, the lane driver and the transcripts (attempt 1, 9 turns) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Survey continued, design, code (`lane_stall.py`, `wave_status.py` edits), tests, mutation check, live runs, records (this attempt) | Claude Opus 5.5: 7 turns on `anthropic/claude-opus-5-5`, 41 on `ai-gateway-anthropic/claude-opus-5-5` after the direct route failed (13 provider error stops across both routes, no refusals) |
| Review by another model family | not done in this lane (to be done before installation) |

No other model family answered any turn. Nothing here is submitted upstream, so the submission council doesn't apply.

## Skills and checks

- skills loaded: programming (with its python and testing references) 2026-12-21T12:33Z. qubes-code-quality has no repository guide for our own orchestration tool, so it was not read in full.
- `style-check --kind issue` on CHANGES.md and TESTS.md: all the FAIL lines belong to publication rules (internal paths, host and lane names, model names, the "Written with AI assistance" trailer). These records are internal notes for the operator who installs the tool, and they are never posted or published. Removing the paths and lane names would make them useless for that job, so those lines stay. The WARN lines are about identifier density, sentence length and parentheticals in a document that has to name files, fields and lanes. The longest sentences were split.
- No lane was started, stopped or resumed. Nothing was posted. No subagents were started.
