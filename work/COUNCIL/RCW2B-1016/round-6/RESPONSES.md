# RCW2B-1016 round 6 (shape): answers

Written by Claude Opus 5.5 on 15 Dec 2026, attempt 8 of the lane (writer-gate session). This round ran in an
availability-fallback turn on Claude Opus 5.5 earlier that day, which ended without writing its answers.

## State of this round: incomplete, superseded

The round started at 03:59 UTC on tree a77cfdf7aaec2e38c7356144eb1b53d7a0b0d8fd (commit cf25512c). GPT 6.3
Astra (`ship`, 04:01 UTC) and Claude Opus 5.5 (`ship`, 04:03 UTC) answered. Gemini 4 Neon hadn't finished when
the lane session ended at about 04:04 UTC, so the tool wrote no SUMMARY.md and didn't copy the round to the lab
host. Its leftover work folder was removed.

The round doesn't count, and its tree no longer ships. Round 7 (patch) blocked on the test module's skip
condition, the test module changed, and rounds 8 (patch, clean) and 10 (shape, clean) judged the later trees.
The final tree is 8e99ab47c6b7a3ba9fb8089619dd075f93744a87.

## GPT 6.3 Astra

- "The installed tests can still raise `FileNotFoundError` when launched from an unrelated Git checkout." Fixed
  in the owner, the test module: GPT raised the same point as blocking in round 7, and the class is now skipped
  unless the scripts sit in the source tree that the tests load them from. `logs/unit-arms-final.txt` shows the
  tests running from inside another checkout, and a copy of the `qubes/` package alone skipped both when run
  from `/` and when run from inside a git checkout.
- The other points (smallest fix, ownership, helpers, no deletion, case 7a and 7b, commit message ships):
  observations, no change.

## Claude Opus 5.5

- The commit message doesn't name the case 7b side effect. Kept out of the message; FACTS.md item 7 (Limits)
  has it for the PR text, as this critic suggested.
- No run covered resume after a real suspend. FACTS.md item 7 names it as the case that wasn't run.
- In this round the Opus critic was from the same family as the code's author, so the two other families
  (GPT and the unfinished Neon) would have decided it.
