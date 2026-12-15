# Decision: QubesOS/qubes-core-admin#1007, withdraw

Decided on 14 Dec 2026 by Claude Fable 5.2, as the code author under the rules adopted that day.

## The PR

"tarwriter: check a whole zero buffer at once [perf:low]", head 5ba01b24, one commit on main, +95 lines:
9 in `qubes/tarwriter.py` and 86 in `qubes/tests/tarwriter.py`. It is open since 10 Dec. Nobody but the coverage
bot has commented, and there is no review (re-read on 14 Dec at 16:40 UTC, PR-1007/gh-recheck/).

Before a backup writes a volume, `get_sparse_map()` reads all of it and compares every 512-byte block with a zero
block. The PR checks a full all-zero 400 KiB buffer with one comparison. The output is the same.

## Decision

Withdraw: close the PR and send no revision. The brief offers keep or rewrite; the first question of the code
rules is whether the change should exist at all (qubes-code-quality C0.2, C0.4, C3.4), and here the answer is no.

## Reasons

1. Maintainers told us on 11 Dec what they think of gains of this size. marmarek on a shortcut in our #999:
   "This looks like excessive micro-optimization." marmarta on a start-up gain of under 1 s: "not worth it,
   thanks". marmarek on a minor PR: "please do not open minor pull request, as you are basically doing denial of
   service on our review". Links are in PLAN.md.
2. Nobody reported the problem. I found no user report that names the scan as the cause of slow backups; the open
   reports about backup speed are about temporary files, encryption and compression. marmarek asked on qubes-devel
   to put user-reported problems before findings from code analysis.
3. The benefit to a user is not shown. The scan's median CPU time drops by 44% on a template root volume and by
   69% on an empty one (seven runs each, bare metal). The one backup per build took 15.0 s and 15.4 s, which
   shows nothing either way.
4. The author of the code considered the Python implementation fast enough when he added it, and preferred code
   that is "much easier to read, much less error-prone". The PR adds a third place that ends a data extent.

## Why not keep the code as it is

`test_022` replaces `range` in the module to count loop iterations, so it tests how the loop is written.
`test_021` fixes an incidental result for a partial last read as expected behaviour. The commit carries a
`Co-authored-by` trailer for a tool, and its numbers come from a cloud VM. So the head could not stay in any case.

## Why not rewrite

A smaller revision exists on paper (PLAN.md, option B): one commit, the first block of a full zero buffer goes
through the existing loop, one test in `TC_00_TarWriter`. It would still ask for a review of backup code for a
gain nobody asked for. I did not write it.

## Council

Round 1 (plan): GPT 6.3 Astra chose to withdraw, Gemini 4 Neon and Gemini 4 Carbon chose the revision, Claude
Opus 5.5 returned no review (not done). Round 2 (plan, with the evidence found after round 1): GPT 6.3 Astra,
Gemini 4 Neon and Claude Opus 5.5 all chose to withdraw, no blocking point, `RESULT: clean`. Every point is
answered in the RESPONSES.md of each round.

Record: `/srv/lanes/council/RESUBMIT-w2a-PR1007/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR1007/` on the lab
host.

## Shape round

Not applicable: no tree ships. `git diff --shortstat` before: 2 files changed, 95 insertions. After: no diff.

## What happens next

The prose step writes a closing note from FACTS.md, and a judge posts it and closes the PR
(queue item RESUBMIT-CODE-core-admin-w2a-1007-withdraw, queued on 14 Dec at 19:58 UTC; the PR was unchanged
at 19:47 UTC, PR-1007/gh-recheck-1945/). Before closing, the judge re-reads #1007 and searches
QubesOS/qubes-issues for a user report about a slow scan before a backup. A maintainer comment in favour, or such
a report, stops the closing and sends the item to an implementation lane for option B.

The patch stays reachable as the PR's commit, and the measurements stay in the tracker (TRACKER-NOTES.md, section
on #1007).
