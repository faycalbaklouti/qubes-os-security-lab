# Plan: revision of QubesOS/qubes-core-admin#1025

Author: Claude Fable 5.2. Base: `main` `54618967`. The PR today: 2 commits, 6 files, +62 -3 (`pr-1025.diff`).

## Problem

qubesd can't create a disposable from a disposable template whose creator qube was removed. A template restored
with `qvm-backup-restore --paranoid-mode` is such a case: it keeps the tag `created-by-disp-backup-restore`.
`admin.vm.tag.Set` fails the same way for a `created-by-*` tag that names a removed qube. Both raise `KeyError`
(QubesOS/qubes-issues#8618, #9963, #9256) and reproduce on `main` `54618967` (`baseline-repro-main-54618967.log`).

Where the wrong assumption lives: `AdminExtension.on_tag_add()` (`qubes/ext/admin.py:231`) and
`GUI.set_guivm_on_created_by()` (`qubes/ext/gui.py:216`), the only two handlers that look the creator up by name.

## Options for the code

A. Both handlers return when the creator doesn't exist (`try` / `except KeyError`, as `qubes/ext/utils.py:132` and
   `qubes/ext/pci.py:128` do), with one comment line each. Code +10 -2. Nothing changes while the creator exists.
B. `DispVM.__init__()` skips `created-by-*` when it copies the template's tags (`qubes/vm/dispvm.py:451`).
   Code +5 -1. Fixes disposables only. A `@tag:created-by-X` policy rule then no longer matches disposables of a
   template X created, unless X also creates the disposable, and a surviving creator's features stop applying.
C. Both, in two commits. This is the PR today.

## Options for the tests

T1. Call the handlers with `MagicMock` qubes: one test in `ext_admin.py`, and a new class with its own `setUp` in
    `ext_gui.py` (two tests, one of them passes on `main`). 34 lines. This is the PR today.
T2. Two tests in `qubes/tests/api_admin.py`, beside their neighbours: `test_563` (`admin.vm.tag.Set` with a tag
    naming no qube) and `test_644` (`admin.vm.CreateDisposable` on a template whose creator was removed). 22 lines.
T3. Only the disposable test of T2.

## Trade-offs

- A keeps today's tag copy and policy matching. It writes the same guard in two handlers; the lookup was already
  written twice on `main`, in two extensions with no shared helper, and a helper for one line is new machinery.
- B changes what policies match and leaves `admin.vm.tag.Set` failing. C mixes a fix with that change.
- The second lookup in the gui handler (`vm.app.domains[created_guivm]`) stays as it is: a creator that names a
  missing GUI qube is a configuration error, and returning there would silently give the new qube dom0's GUI.
- T2 runs both reported operations through the real event path and needs no new class. T1 needs one, plus a test
  that passes on `main`. Nothing tests `tag-created-vm-with` or `set-created-guivm` today.

## What the maintainers would prefer, with evidence

- A fix without an unrelated change: ben-grande, "unrelated change, if valid, should be a separate commit"
  (https://github.com/QubesOS/qubes-core-admin/pull/905). The tag copy is marmarek's design since `691a6f4d`
  (2017); the starter of a disposable gets its own tags (`971c7d4a`, `b3a7d7de`); `@tag:created-by-*` rules are in
  use (`qubes/tests/integ/dom0_update.py:783-801`). The reporter's own diagnosis in
  https://github.com/QubesOS/qubes-issues/issues/9963 names the handlers' assumption.
- B has a precedent on the client side (`68ed06a2` for clones, `5856be34fb` for restore, which skips four
  prefixes), but neither says what qubesd should do. It goes into a tracker note.
- Tests beside their neighbours and failing first: https://github.com/QubesOS/qubes-core-admin/pull/907,
  https://github.com/QubesOS/qubes-core-admin/pull/859. An `ext/admin.py` change tested in `api_admin.py`:
  https://github.com/QubesOS/qubes-core-admin/pull/915.

## Verification

Unit: the two tests against main's code, the commit, and each guard removed alone. CI's commands on `main` and on
the commit. Live: Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53 rebuilt with the revision; stock, rebuilt, stock again;
the four failing cases and the must-keep list of DECISION.md. `git cherry-pick` onto `release4.3`.

## Choice (after council round 1: all three critics chose it)

A with T2, in one commit that replaces the PR's two (force-push, no fixup). Subject "Tolerate created-by-* tags
naming removed qubes"; `Fixes` for #8618, #9963 and #9256; no `Co-authored-by`. +32 -2 instead of +62 -3.

After round 2 (patch): the code stays; the commit body is rewritten; the commit is rebased onto `main`
`a9419362` (head `1f1c867b`, tree `cc3aa2ee`). One critic asked for a shared lookup helper instead of the guard
in both handlers. Rejected with `evidence-inline-guards.txt`: the lookup is already written in both handlers on
`main`, the repository guards six such lookups inline and has no helper for it, and marmarek wrote the same guard
twice inline in `6dbce825`.

After round 3 (patch, clean, no blocking point): `test_644` also asserts that the new disposable carries the
copied `created-by-*` tag, which two critics asked for. Head `0d9fbc20`, tree `5faa4510`, +34 -2. The stronger
precedent for two inline guards, from one critic and checked: the lookup was added to `qubes/ext/admin.py` by
marmarek (`6f87f310`) and written again inline in `qubes/ext/gui.py` by fepitre (`9639ca59`).

## For the critics

Read-only checkouts on this host: `/srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-repo` (qubes-core-admin, `main`
`a9419362` checked out; the PR head is branch `pr-1025`, the revision is branch `rev-1025`, `release4.3` is a
branch) and `/srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-client` (qubes-core-admin-client `main` `9bd168a0`, tag
`v4.3.36`). Please don't change them.
