# Plan: the test of QubesOS/qubes-core-admin#1032 after shape round 1 ("shrink")

Written by Claude Opus 5.5, 16 Dec 2026, before the change. Item RESUBMIT-V3-core-admin-PR-1032-rework.

## Problem

The fix adds `backup-restore-` to `PROTECTED_TAG_PREFIXES`, so only dom0 may set or remove those tags. Its tests commit adds `test_002_backup_restore_tags_permission`, which copies the `AdminVM` mock, both events and both checks of the existing `test_001_derived_tags_permission` for one more tag. Shape round 1 (GPT 6.3 Astra) asked to put the tag into `test_001`'s tuple instead.

## Options

A. Keep `test_002` (11 lines). For: an existing test stays untouched, and the earlier shape rounds of 14 Dec said ship. Against: a second copy of `test_001`'s structure for one tag, which C3.7 and C4.3 ask to avoid when an existing test can host the case.

B. Add `"backup-restore-mgmt"` to the tuple of tags in `test_001` (black then puts the tuple on one line per item: +6 -1). For: fepitre's form for exactly this constant. Commit 1f590d4d (QubesOS/qubes-core-admin#904) protected three prefixes and tests them with one tag per prefix in that tuple, refused for a qube and allowed for dom0 (https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/tests/ext_admin.py#L71-L86). The test then covers the whole constant in one place, and the diff is smaller. Against: the test's name says "derived" tags, and the restore tags aren't derived from a property. An existing test changes, which C4.3 allows when the behaviour it tests is what the fix changes: this test checks the protected prefixes, and the fix extends that list.

C. Add the tag to `test_000_tags_permission`. Against: that test checks only the refusal, not that dom0 can still change the tag, and the fix's commit message promises both.

## Choice

B. It is the maintainers' own form for this constant, and it removes the copy. The non-test commit doesn't change, so the live proof (`proofs/QubesOS__qubes-core-admin__1032-r2`) still covers the shipped code. After the change: the three unit arms for `test_001` (base plus the test fails, the fix passes, the fix reverted fails), the repository's CI commands on the tests commit, then a patch round and the shape round on the final tree.
