# DUP-999-ROOTCAUSE summary

Read-only investigation of the duplication Marek named in QubesOS/qubes-core-admin#999, 14 Dec 2026. Nothing was posted, pushed or mailed. Details: `REPORT.md` (answers 1-4), `INSTRUCTIONS.md` (answer 5), `data/` (scripts and measurements, described in `data/README.md`).

## What is duplicated

In the head Marek reviewed (10 Dec, `30326076`) the timer callback filtered expired rules with the same fragment twice inside one function, then called `save()`, which filters them again. The expiry test stood in six places where `main` has one, and the code looped over the rule list in six places. A line-based clone detector finds none of it.

In the current head (`cbb0d313`) two functions still compute the earliest expiry, the callback still redoes part of `save()`, one timer is cancelled from five places, and the 453 added test lines build the same QubesDB spy and patch stack three times instead of using the repository's fixtures. The PR is +589/-26 to close one gap in a feature the maintainer wrote in +44/-10. The rewrite lane's list of nine items with line numbers is in `data/REV-999-DEDUP-DUPLICATION.md`.

## Who wrote it

| Version | When (UTC) | Written by | Model |
|---|---|---|---|
| Pre-PR patches | 1, 2, 3 Dec | three subagents | Gemini 4 Neon xhigh, Opus 5.5, Gemini 4 Carbon high |
| v1, v2, v4 | 4 and 7 Dec | the root session that opened the PRs | Gemini 4 Carbon high |
| v3 | 4 Dec 22:11 | a review subagent's replacement diff, pushed unchanged by that root | Gemini 4 Carbon high |
| v5 | 10 Dec 13:58 | the comment-monitor root session | Gemini 4 Neon xhigh |
| v6, v7 (after Marek's review) | 11 Dec 19:30, 19:43 | the same monitor session | Gemini 4 Neon xhigh |
| Description edits | 12 and 14 Dec | two judges | Opus 5.5 |

Eight review sessions were started on the fix before Marek saw it. The two on Fable 5.2 died of provider errors and delivered nothing. The six that finished were all Gemini (Carbon four times, Neon twice): four were asked only to break the patch, one passed it as a row in a table of 80 patches, and one role-played Marek and HW42 and wrote the replacement that became v3. That replacement contained the pre-check Marek later called "excessive micro-optimization".

## Why, ranked

1. Every review hunted defects, and each finding was answered with a new branch and a test. "Minimal" was in every author brief and in no reviewer brief.
2. The fix was built symptom by symptom, and the briefs prescribed where to patch. Nobody wrote down which function owns the timer.
3. No head was reviewed before it was pushed: each review looked at the version before the rewrite it caused.
4. Tests were sized by coverage and by findings (331 test code lines for 87 lines of fix), in a new fixture.
5. After the real review the monitor session revised alone and pushed 14.5 and 6 minutes after Marek's two comments. The first revision grew the PR by 55 lines.
6. A simulated maintainer's guesses went in as requirements.
7. Orchestrator sessions wrote the code; the rule naming Opus 5.5 for patching applied to subagents only.

## The forgotten-instructions hypothesis

Confirmed for one step, in part. On 11 Dec a compaction at 19:00 dropped the maintainer-review skill; it was reloaded at 19:29:08, after the revision was written and 22 seconds before the commit. The rule against instant replies was in the system prompt but worded for "long human comments". On 4 Dec the session compacted too, but reloaded the skill in the same second, and the user's "focus on reviewability" was in the summary; it was read as lint and merge cleanliness.

No model switch, refusal or fallback happened in any step that wrote code. A related failure hit the reviews: both reviews routed to a second model family ended in provider errors and were never re-run, so the patch was only ever reviewed by the Gemini models that wrote it.

For the other steps no rule covered the problem. The rules on over-engineering, a separate reviewer and waiting a day were written on 12 Dec, and #999 was never re-checked against them.

## Scope

Our 15 largest open PRs against 15 size-matched merged maintainer PRs: we have less copy-paste (8.1% of added code lines against 25.0%), so that is not the pattern, and a clone detector would not have caught #999. What does run through our PRs: more test code (3,466 lines against 1,226; tests in 12 of 15 PRs against 7), sizes far above the repositories' norm (median 58 added lines against 4 to 24), descriptions over budget (15 of 15, median 441 visible words against 21), and revisions pushed within 30 minutes of a review (10 of 20 cases).

## Top instructions

1. Add a shape review that may only remove, with five written questions, and run it last on the exact tree that ships (tree hash checked by the judge). It comes from another model family than the author.
2. Root, monitor and judge sessions never edit a repository or write a reply; they queue the item for an implementation lane.
3. A review that ends in an error or a refusal is not done; a reviewer's own diff is new code.
4. Triage reviewer findings into four outcomes instead of appending fixes; a review round may not grow the diff without a reproduced failure.
5. Tests go into the module's existing fixtures, one per behaviour, at most 3 test lines per line of fix once they exceed 60 lines.
6. Replace "instant" and "minimal" with numbers: 24 hours after a review, 250 visible words, 3 to 1.
7. The judge runs `data/shape_check.py` at the end; it fails on the numbers, whatever the author remembers. #999 fails three of its checks today.
8. When a rule changes, re-check every open item within 48 hours.
