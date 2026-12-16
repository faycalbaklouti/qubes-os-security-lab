# Responses to council round 2 (plan), RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## Blocking

1. Option A duplicates the fix report. Accepted: option B. The body keeps the security grounds, the README promise (now
   linked), the observed result, the cause permalink, the workaround, the PR link, the proof link, one trace fold and the
   disclosure. The fix mechanism and the regression results are left to PR #2 and the proof page.
2. Unlinked maintainer preference. Accepted: the repository has no issues by other people, so the choice is an editorial
   one under D3.1 (PR carries the explanation), not a claim about arkenoi's preference. The README is linked directly.
3. Final review must cover the posted text. Accepted: title and body are revised before round 3, and round 3 reviews both.
   The only change after it is the pipeline's URL repoint by models_step.py (it writes the model list into the proof README
   and moves the link to that commit); this lane can't write to the tracker, and the hold calls that a URL-only change.

## Non-blocking

- Title: accepted, "qubes-dispvm-fetch --sha256 accepts extra files from the disposable into dom0 [sec:low]".
- Opening: accepted, "A compromised disposable can add files to the output directory in dom0 even when the SHA-256 check
  passes." The disposable's control of the tar stream is the next sentence.
- "current main" and "nothing runs them": accepted, the commit `1cb87db` names the tested code, and "the tool doesn't
  execute them".
- Expected/Actual repeat the promise and the opening: accepted, both removed.
- Placeholder reproducer: accepted, the body points to the proof page for the setup and commands.
- Listing lines missing columns: accepted, the two `find -ls` lines are restored verbatim from trace-before-stock.log
  (lines 27-28).
- Model record and disclosure: kept both; the models record has one key per step.

## Decision

Option B with C's opening. Round 3 is a prose round on title.txt and body.md together.
