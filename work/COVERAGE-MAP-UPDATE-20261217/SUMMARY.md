# COVERAGE-MAP-UPDATE-20261217: summary

Done at 17 Dec 2026 about 14:50 UTC. Internal bookkeeping only: nothing was posted, mailed, pushed or queued, no queue item changed, no subagent started, nothing went to Matrix.

## What changed

| File (on aws, R = /srv/qubes-lab/runs/completion-20261212) | Change |
|---|---|
| R/COVERAGE-GAPS-20261217/PLAN.md | In place (old copy `PLAN.md.prev-20261217T1450Z`): new status column "17 Dec 14:45", one round-5 evidence line on 15 rows, updated counts (covered 94, partly 2, uncovered 0, hardware-only 1, tracker-only 1, total 98), a round-5 paragraph, a state note under section 5, and a method line in section 6 |
| R/COVERAGE-GAPS-20261217/GAPS-STATUS-20261217.md | New: per ranked gap the review and verifier lanes, finished-message model counts, each lead with its verdict and the verifier's line, the state of each confirmed finding, and all sends of 17 Dec |
| R/SUBMISSION-GAP-20261217/TABLE.md | In place (old copy `TABLE.md.prev-20261217T1450Z`): 13 findings moved to Submitted with links or Message-IDs, 3 round-5 findings added as Held, counts 101 = 3 open + 4 held + 67 submitted + 13 mailed early + 14 fixed, D1, D2 and D4 marked resolved, action list rewritten |
| R/COVERAGE-MAP-UPDATE-20261217/OPEN.md | New: what still lacks a review, a cross-family verifier or a submission decision |

Copies of all four files are in this lane dir under `out/`.

## Main results

- A2 (finished review): 6 of 7 ranked gaps. EXP-U69 has only a source pass and is running its live part on Claude Opus 5.5 since 14:27Z.
- A3 (cross-family verifier, counted from transcripts): 6 of 7. EXP-U69-ver hasn't started and is configured on Claude, the same family as the resumed finder.
- A4 (submission decision): three confirmed round-5 security findings (EXP-U67-01, EXP-U70-F01, EXP-U71-F02), all held; reasons and next steps in OPEN.md items 6 to 8. Every earlier security finding sent today is recorded with its link or Message-ID.
- Map: rows 1, 27, 40, 48, 51, 95, 97 and 98 moved to covered; 10 and 33 stay partly.
- One lane's model record is wrong: LHF-SWEEP-SH-RUST-20261217-ver says GPT did the verdicts, but the transcript shows Claude did, and GPT only refused.

## Style check

`style-check --kind issue` on the four files: FAILs only of the classes model-name, internal (lane IDs, run IDs, host names) and disclosure, plus one dash. Internal orchestrator records must name lanes, hosts and models, and none of these files is posted, so those classes stay, as in SUBMISSION-GAP-20261217. The dash is inside a verbatim quote of EXP-U68-ver's verdict line and stays verbatim. WARNs (long sentences, identifier density in tables) are table cells that carry paths and IDs a lane has to look up; they stay.

## Model record

| Step | Model |
|---|---|
| Reading lane records, queue and ACTIONS.md; transcript model counts; PLAN.md, GAPS-STATUS, TABLE.md and OPEN.md; this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), every assistant message of this session; no refusal and no fallback |
| Verdicts and findings quoted | not redone; each names its verifier lane |

skills loaded: none read in full (internal bookkeeping, no code and no submitted text); style-check run on every output.
