# RESUBMIT-V3-core-agent-linux-2-PR-707-body round 1 (prose, cut-only): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The draft was written by prose_writer.py (model claude-opus-5-5)
from PR-707/FACTS.md; I added the disclosure sentence before the round. Critic: GPT 6.3 Astra (cut and reader).
Result: clean, 0 open reader points. No title change, so the title was not part of the round.

## Cuts (10 applied)

All 10 taken. The two deletions ("With the cups service enabled, the applet starts as before." and "A separate commit
adds a unit test for the entry.") removed no required fact: the cups-on result is in the Testing and verification
fold and the decisive-lines fold, and the test commit is visible in the PR's commit list and in that fold.

## Restored facts or words changed after the cut

- "Ran 36 tests in 0.351s" -> "Ran 36 tests in 0.457s": the fold must quote the log on the proof page. The series was
  re-run on its final commit 880380d0 (same tree 39816272 as the commit whose log gave 0.351s, before a message-only
  reword), and that log, logs/ci/series-880380d0.txt, says 0.457s.
- Two stray spaces the deletions left in paragraph 2 removed (no word changed).

## Reader answers

- Answer 5 (check that the flag exists before autostart runs, cups on still starts, user override still works): the
  first two are what the live run shows (flag present, applet running with cups on); the user override was not run
  and is stated as not covered on the proof page.
- Answer 6 (skimmed: the sentence on the recommendation, the disclosure): the recommendation sentence says who is
  affected and stays; the disclosure always stays.
- Answer 7 (an actual desktop login): the live run checked 25 s after the session started in a GUI qube.

## style-check on the final text

See the lane SUMMARY.md.
