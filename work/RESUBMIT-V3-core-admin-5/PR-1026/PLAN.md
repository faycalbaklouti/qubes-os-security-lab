# PLAN: QubesOS/qubes-core-admin#1026 under the 15 Dec standards

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-5), 16 Dec 2026.

## Problem

A paranoid mode restore exits 1 and restores nothing when a qube's template is missing from both the backup
and the system, even with `--ignore-missing` or `--skip-broken` (QubesOS/qubes-issues#8481, user report, P:
major). The restore disposable reads the global `default_template` (or `default_dispvm`) before it looks at
those options, and `85-admin-backup-restore.policy` refuses that read.

The PR head (`08850ae9`, 1 commit, +7) adds those two reads plus `admin.vm.Create.DispVM`,
`admin.vm.CreateInPool.DispVM`, `admin.vm.notes.Set` and `admin.vm.tag.Get`, none of which the reported failure
needs, and carries a `Co-authored-by` trailer for a tool.

## Options for the code

A. Reuse the revision of lane RESUBMIT-CODE-core-admin-w2d (written by Claude Fable 5.2, transcript on aws2 at
   /srv/lanes/RESUBMIT-CODE-core-admin-w2d/attempt-*/out.jsonl): commit `e0c455bb` adds only the two reads (+3:
   one `##` comment and two rule lines), commit `40d5aff1` "tests: paranoid mode restore with a missing
   template" adds one integration test (+26) in `qubes/tests/integ/backupdispvm.py`. Base `a9419362`; main is
   `fb2b66d8` (one unrelated commit in `qubes/tests/integ/misc.py`), merge clean. Tree `5adf7411`.
   Layout already meets the 15 Dec rule: fix first, then the test that only passes with it, each commit
   passes CI's lint and unit tests on its own (checks logs on the proof page). Earlier council: plan, two
   patch rounds and a clean shape round (COUNCIL/RESUBMIT-w2d-1026).
B. Keep the PR head. Rejected: four changes in one commit, three not in the report (C1.6, C0.2), tool trailer.
C. Rewrite again in this lane. No reason: the reused code is a Claude model's, its transcript exists, and the
   two rule lines have only one form in this file.

Preferred: A. Evidence: marmarek's own commits for this file add one call family each (`86c3b760`,
`1b1e456b`), and he wrote this feature's policy and test as two commits (`e7332053`, `117724a7` "tests:
paranoid backup restore"). The guide: "80 of 500 are `tests:` commits" beside a fix.

No rebase onto `fb2b66d8`: the shape-reviewed trees stay, and GitHub shows the merge as clean. A new shape
round in this lane runs on tree `5adf7411` (the code is unchanged, the round is the last review of what ships).
No new end-to-end run: tree unchanged since the live runs on the proof page.

## Options for the text

The body is written by prose_writer.py from FACTS.md, the final diff and three maintainer PR bodies.

T1. Visible: what breaks (the restore exits and restores nothing when a template is missing, with either
    option); cause and change in one or two sentences (the restore reads the default before it looks at the
    options; allow these two reads to dom0); one limitation clause that changes the merge decision (a named
    disposable with a missing disposable template is still skipped: creating disposables isn't allowed, and
    this change doesn't add it). Then the bold Testing and verification fold (3-5 sentences: Qubes OS 4.3.2
    nested, stock / rebuilt / stock, normal restore and full-template restore unchanged, other reads still
    refused, proof link), one plain fold with the decisive lines (stock exit 1 error, rebuilt exit 0), then
    `Fixes QubesOS/qubes-issues#8481` and the disclosure sentence.
T2. The same without the limitation clause. Rejected: a maintainer who knows the issue lists four rules would
    ask where the other ones went.

Preferred: T1. Title becomes the fix commit's subject plus the tag: "Allow reading default templates in
paranoid mode restore [bug:mid]" (description skill D2.1: the PR title is the commit subject; the guide's
commits are unprefixed capitalized sentences in 84%).

Tag: stays `[bug:mid]` as the orchestrator set it; no security claim. The issue carries `P: major`; the queue
item notes this for the judge.

## What is not done

No other rule, no client change; the dropped rules stay a tracker note (w2d
`tracker-note-paranoid-restore-gaps.md`). No reply file: no maintainer asked for this change.

## Decision after round 1

Option A and T1, with: per-run folds; coverage stated as lint plus four unit modules on each commit; no rebase
(one-line change in a file neither commit touches, merge clean, merge commits keep the base out of history); tag
`[bug:high]` to match P: major on the issue, title "Allow reading default templates in paranoid mode restore
[bug:high]"; the stale #8481 comment is an owed correction recorded in SUMMARY.md. Next round: shape on tree
`5adf741151a9fb1be858a96f92f698c48936e01a`.
