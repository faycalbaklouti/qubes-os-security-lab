# QubesOS/qubes-core-admin#1017: decision

Decision: keep the code of the held rework, split into two commits (pr-revision). Written by Claude Opus 5.5
(lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026.

## The PR today
Head fc22566c on main d6f47cb4, one commit, +35 -2, written by Gemini 4 Carbon and Claude Opus 5.5 (attribution.json).
No review and no comment by a person (Codecov bot only; GitHub snapshot of 16 Dec 06:16 UTC). Closes
QubesOS/qubes-issues#11374.

## Reused code
Held rework RESUBMIT-CODE-core-admin-w2b-1017 (bundle commit fa0f7488, tree f2dd29ee on main 54618967), written by
Claude Fable 5.2 in lane RESUBMIT-CODE-core-admin-w2b, attempt 2 (aws2 /srv/lanes/RESUBMIT-CODE-core-admin-w2b/attempt-2/out.jsonl:
the fix line "Option must match: deferred", test_313 and the commit message appear in claude-fable-5-2 messages
from 2026-12-14T15:58Z to 16:28Z). Gemini 4 Neon messages in attempt 1 (15:10-15:31Z) also carry the fix line;
the hold of 14 Dec covered that span and attempt 2 wrote the code again (lane SUMMARY.md). The held reason
(a proof README line from the Gemini span) doesn't touch the code; this lane writes a new proof README.
It is what I would write: one check in the only function that splits the argument of both methods, with
self.enforce() as vm_shutdown uses for its options, and one test beside the other CheckWithTemplate tests.

## What this lane changed
- Split into the fix commit 787840e7 (tree cd7bf28a) and "tests: check the CheckWithTemplate option suffix"
  7088c12a (tree f2dd29ee, the same tree as the held rework). The test fails without the fix, so it comes second.
- Kind: [sec:low] instead of [bug:low] (plan round 1, critic GPT 6.3 Astra): the live run shows a qube reading a
  feature that a dom0 policy rule denies it; the custom-policy precondition and main-only scope lower the
  priority, not the kind (D4.1a). Title: "Reject unknown CheckWithTemplate options [sec:low]".
- New proof page proof-for-publish/QubesOS__qubes-core-admin__1017-r2 (README by Claude Opus 5.5 from the 14 Dec raw logs
  and this lane's unit and CI runs). The live run still holds: the installed admin.py (sha256 4042e0e4) is the
  fix commit's file.

## Size
git diff --shortstat against the base: PR +35 -2 (2 files); revision +25 -2 (2 files). Duplication:
untrusted_options == "deferred" 1 place on base, 1 on head.

## Checks
Unit arms (16 Dec): base 1 failed, fix 300 passed, reverted 1 failed, merged into main fb2b66d8 300 passed.
CI on base 54618967 and both commits: black, pylint 10.00/10, mypy pass; the full suite fails in the same 50
storage tests on all three. Merge into fb2b66d8 clean; no main commit since 54618967 touches the files.
style-check: commit messages 0/0, shape 0/0.

## Follow-ups for the orchestrator (not done here)
- QubesOS/qubes-issues#11374 (ours) carries [bug:low] and says Qubes OS 4.3 is affected. It needs [sec:low],
  security grounds in its Brief summary (D4.9) and the 4.3 correction (release4.3 has no option parser).
