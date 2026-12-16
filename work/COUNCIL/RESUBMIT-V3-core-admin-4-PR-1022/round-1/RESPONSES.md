# Responses, RESUBMIT-V3-core-admin-4-PR-1022 round 1 (plan)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Diff before and after this round: 2 files changed, 13 insertions(+), 1 deletion(-) (unchanged; tree 6b71803c).

## BLOCKING

1. New live run on current main. Rejected for a new live run, with evidence, and covered with a cheaper check. The lane brief: "A commit split alone needs no new end-to-end run: the tree is unchanged." The production change is one line in `QubesMgmtEventsDispatcher.vm_handler`; `git diff --stat d6f47cb4 origin/main -- qubes/api` is empty (56b3b941 only adds tests to `qubes/tests/api_admin.py`), so the code around that line is the same on current main as on the base, and the 12 Dec live run installed the same line on v4.3.53 (stock: the listener and `qvm-start-daemon` die; with the filter: both keep running, qubesd's own features-request handler still logs, and a qube started afterwards gets "Starting GUI"). Added: the regression test runs on the branch merged into current main fb2b66d8 (`ci/1022-merge-main`), and the three arms (1 failed, 1 passed, 1 failed) and CI on main and on both commits are on the new proof page.
2. Fold layout. Accepted: bold `Testing and verification` fold with where it ran, before and after, the regression check, the limits of that run (no monitor in that dom0, the daemon ran against Xvnc, `qui-*` widgets not run) and the proof links; then plain folds with the decisive lines.

## NON-BLOCKING

1. "Any qube" / "until the user logs in again". Accepted: "A qube can stop qvm-start-daemon in dom0. Qubes started afterwards get no GUI daemon." The recovery claim is dropped (not shown).
2. Cause sentence. Accepted: "admin.Events sends the requested features as one field, which can exceed the 64 KiB limit of the event listener in qubesadmin." Sizes stay in the commit message and the proof.
3. Why, not the diff. Accepted: "The event is for qubesd extensions, so keep it out of admin.Events."
4. "nobody consumes". Accepted: dropped from the text; it was a plan note on an option.
5. Test kept. Accepted.
6. Commits. Accepted as planned. The tree stays 6b71803c: the branch is not rebased because it merges cleanly and the tested file would change.
7. Priority and title. `[bug:mid]` kept: a qube stopping a dom0 service that every later GUI start needs is the kind of qube-harms-dom0 availability bug P: default covers; it isn't high (no data loss, no security boundary crossed). Title changes to the fix subject: `api/admin: do not send features-request on admin.Events [bug:mid]`.
8. release4.3. Checked: the fix commit cherry-picks onto release4.3 d092db8b without a conflict; the text says 4.3 is affected and leaves the backport to the maintainer.
