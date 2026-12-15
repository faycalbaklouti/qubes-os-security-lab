# Plan: revision of QubesOS/qubes-core-admin#1026

Author: Claude Fable 5.2. Base: `main` `54618967` when this was written, `a9419362` since the rebase of 17:19 UTC.
The PR today: 1 commit, 1 file, +7 (`pr-1026.diff`).

## Problem

`qvm-backup-restore --paranoid-mode` exits 1 and restores nothing when a qube in the backup has a template that
is in neither the backup nor the system. The client reads the global `default_template` (`default_dispvm` for a
disposable) before it looks at `--ignore-missing` or `--skip-broken`
(`qubesadmin/backup/restore.py:1716-1720`), and `qubes-rpc-policy/85-admin-backup-restore.policy` refuses that
call. The reporter of QubesOS/qubes-issues#8481 hit `default_template`; disposables use `default_dispvm` in the
same check. Still so on Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53 and client 4.3.36.

Owner of the state: that policy file. It is the allow-list for the restore disposable and already lists the
reads the same client function makes on other qubes (`+provides_network`, `+template_for_dispvms`).

## Options for the code

A. Keep the PR's seven lines: `Create.DispVM`, `CreateInPool.DispVM`, the two `admin.property.Get` rules,
   `notes.Set`, `tag.Get`, and one comment.
B. Only the two `admin.property.Get` rules with one comment line (+3). B grants two reads. A also permits
   disposable creation, notes writes and tag reads. Dropped from the PR:
   - DispVM creation: not in the issue, and whether the restore disposable may tie a restored qube to an existing
     disposable template is open with the maintainers (marmarek,
     https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602: "I'd say currently it works as
     intended", asking HW42; ben-grande in https://github.com/QubesOS/qubes-core-admin/pull/1033: "wait for
     Marek's input"). Our #1033 text promised to limit this rule before #1026 merges.
   - `notes.Set`: found by our own test, no user report.
   - `tag.Get`: reported in 2023; the client calls it only after a failed `tag.Set`, and since 4.3.36
     (`c619222`) it no longer sets the protected tags that used to fail.
C. B plus `notes.Set` (+4).

## Options for the tests

T0. No test in the repository; the live run is the proof.
T1. One integration test in `TC_00_RestoreInDispVM` (`qubes/tests/integ/backupdispvm.py`), using the existing
    fixture: back up the fixture's "custom" qube without its template, remove everything, restore with
    `ignore_missing`, check the template and the private volume.

## Trade-offs

- A mixes four call families and an open design question into a fix for one reported failure. C adds an item
  nobody reported.
- T1 costs one more paranoid restore per template on openQA and buys a regression test for a failure that aborts
  the whole restore. Nothing in `qubes/tests/` covers a missing template today.
- One commit or two: the test needs the option forwarding that #959 added to the test's `restore_backup()`, which
  `release4.3` lacks, so only a separate policy commit cherry-picks there (checked: no conflict).

## What the maintainers would prefer, with evidence

- B: each earlier change to this file covers one call family: marmarek's `86c3b760` ("Adjust policy for restoring
  a backup using DispVM", one rule) and `1b1e456b`, which he merged in
  https://github.com/QubesOS/qubes-core-admin/pull/959 (three `CreateInPool.*` rules). User-reported problems
  first: http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html.
- T1: "write such test first, to see the failure and only then fix it" (marmarek,
  https://github.com/QubesOS/qubes-core-admin/pull/859); #959 came with its integration test; marmarek wrote
  the policy (`e7332053`) and its test (`117724a7`) as separate commits.

## Verification

Live on Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53 rebuilt with the policy commit; stock, rebuilt, stock again:
a probe qube tagged like the restore disposable (the two calls, and five calls that must stay as they are);
an app qube with a missing template with `--ignore-missing` and `--skip-broken`; a named disposable with a missing
disposable template next to an ordinary qube with both options; a paranoid restore with every template present; a
normal restore; the policy daemon's journal. The integration test in a private lab dom0 in the same three states.

## Choice (after council round 1: all three critics chose B and T1)

B with T1, two commits: "Allow reading default templates in paranoid mode restore" (`Fixes
QubesOS/qubes-issues#8481`) and "tests: paranoid mode restore with a missing template". The policy change shrinks
from +7 to +3.

After patch round 2 (one blocking point: the test was a third copy of its neighbours' directory steps), the test
sends the backup to `dd of=/var/tmp/backup-test` and restores from `dd if=/var/tmp/backup-test`, as
`test_110_send_to_vm_command` in the sibling module does. It adds +26 instead of +34. On `a9419362`: `e0c455bb`
(policy, tree `956c7c5b`) and `40d5aff1` (test), tree `5adf741151a9fb1be858a96f92f698c48936e01a`.

## Update of 15 Dec 2026 (Claude Opus 5.5)

The disposable-template question that option B cited is closed: after marmarek's comment on #11414 ("I'd say
currently it works as intended") we closed #11414 and #1033 on 14 Dec at 19:27 and 19:28 UTC. B stands on its
other ground: the reported failure doesn't need disposable creation, and the reporter's list of rules (issue
comment of 9 Sep 2023) doesn't have it. Patch round 3 asks the critics whether that still holds.

## For the critics

Read-only checkouts on this host: `/srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-repo` (qubes-core-admin, `main`
`a9419362` checked out; the PR head is branch `pr-1026`, the revision is branch `rev-1026` at `40d5aff1`,
`release4.3` is a branch) and `/srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-client` (qubes-core-admin-client `main` `9bd168a0`, tag
`v4.3.36`). Please don't change them.
