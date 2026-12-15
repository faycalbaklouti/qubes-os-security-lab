# Plan: revise QubesOS/qubes-core-admin#1032 as its code author

## Problem

A qube other than dom0 that may call `admin.vm.tag.Set` on itself, or on a qube being restored, can add the tag `backup-restore-mgmt` and so get the restore-only rights of `85-admin-backup-restore.policy` (create qubes, list all qubes, configure qubes tagged `backup-restore-in-progress`). Two setups allow the call: the DisposableVM of a paranoid backup restore, on the qubes it restores (QubesOS/qubes-issues#11358, ours), and a GUI domain limited with `admin-global-permissions: ro`, on itself. The PR has no review.

The current head (7b820853) adds the prefix `backup-restore-` to `PROTECTED_TAG_PREFIXES` and a 21-line test. The constant line was written by Opus 5.5; the verification lane, which ran on Gemini 4 Neon as a refusal fallback, moved the test and added four lines to it, and the commit carries a `Co-authored-by` trailer. Under the rules of 14 Dec, code a Gemini model wrote is rewritten before it is sent, and the trailer goes.

## Owner of the state

`PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py:53`, read by `AdminExtension.on_tag_set_or_remove()`, is the one list of tag prefixes only dom0 may change. fepitre added it in 1f590d4d (merged with https://github.com/QubesOS/qubes-core-admin/pull/904) for `guivm-`, `audiovm-` and `relayvm-`, with `test_001_derived_tags_permission`.

Places this patch will change: that constant, and one test in `TC_50_Admin`.

## Options

A. Keep the tree, only drop the trailer. The test loops over three tags and two events and also checks that the tag `backup` stays allowed.

B. The same constant line, and a smaller test written anew: one `backup-restore-` tag, Set and Remove, refused for a qube and allowed for dom0, in the form of the neighbouring `test_001_derived_tags_permission` (one tag per prefix). About 11 lines.
- For: sized to a one-prefix change; all three tag names match the same `startswith()`, so two more names test nothing new, and the `backup` check only restates the string.
- Against: the three names used by `qvm-backup-restore` no longer appear in the test.

C. No new test method: add `"backup-restore-mgmt"` to the tuple in `test_001_derived_tags_permission`.
- Against: edits a maintainer's test whose name says "derived tags", which these are not.

D. Fix it in policy instead: deny lines for the three tag names in `85-admin-backup-restore.policy`.
- For: `qvm-backup-restore --paranoid-mode` keeps working from any management qube.
- Against: covers only callers tagged `backup-restore-mgmt`; a qube that may tag itself under another policy (the limited GUI domain) is not covered, and the check for protected tags would live in two places.

A limit of A and B that the PR text must state: `qvm-backup-restore --paranoid-mode` sets and removes these tags through the Admin API, so it keeps working from dom0 (tested live) and is refused when started from another qube. Whether it works from a GUI domain today was not tested.

## What the maintainers would prefer: B

- The maintainers' own change for this state, 1f590d4d, protects a tag family by adding its prefix to this constant, and tests one tag per prefix with both events. B is that pattern.
- marmarek closed our QubesOS/qubes-issues#11323 as not applicable because the shipped GUI-domain pillar already gives full control; the PR text names only the `ro` setup, and this revision does not change that.
- No maintainer has said whether refusing a paranoid restore started outside dom0 is acceptable. That question goes into the PR text for them; this revision does not decide it.

## Commit

One commit that replaces the PR's single commit: the same subject and body, without the trailer.

## Decision

Recorded 14 Dec 2026 by the code author (anthropic/claude-fable-5-2) after council round 1 (plan); every point is answered in `COUNCIL/RESUBMIT-CODE-core-admin-1032/round-1/RESPONSES.md`.

Option B, as all three critics chose: `"backup-restore-"` in `PROTECTED_TAG_PREFIXES`, and one new test `test_002_backup_restore_tags_permission` (one tag, Set and Remove, refused for a qube, allowed for dom0), written again by me.

Corrections to the plan above:
- The commit message is not kept. It is written again: unprefixed subject, the right qube named as the one that gains the rights, and one sentence on the restriction.
- "This revision does not decide it" was wrong. The change refuses these tag calls to every caller that isn't dom0, so a paranoid restore started from another qube is refused. With the shipped policy such a restore fails already (no rule for `qubes.RegisterBackupLocation`; `qubes.VMShell` and `qubes.VMExec` to an existing qube are denied); a system with its own policy for those calls loses it. The commit body says so and the maintainers decide.
- QubesOS/qubes-core-admin#1010 as posted must not be merged unchanged together with this change (see RESPONSES.md); that PR belongs to another lane.
- Whether the last line is `Fixes QubesOS/qubes-issues#11358` or a bare reference is decided by the live run of that issue's scenario.
