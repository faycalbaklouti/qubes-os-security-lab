# PR #83 decision: rewrite (pr-revision)

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83, "appmenus: skip menu updates for auto-cleanup
disposables [perf:mid]". Head read 2026-12-16 02:4x UTC: `9428ee94454517e6479777f2d3780efd2c2e42fa` (one commit),
base `main` `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` (unchanged since 2026-08-08, `git ls-remote`). No review and
no human comment (only Codecov), so no reply is owed.

Decided and written by: anthropic/claude-opus-5-5 (this lane, RESUBMIT-V3-desktop-linux-common; Fable 5.2 access is
constrained, and the writer gate started this lane on Opus 5.5).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council
2026-12-16T02:33Z. guide read: qubes-desktop-linux-common (references/repos/qubes-desktop-linux-common.md)
2026-12-16T02:33Z.

## Why the current head does not meet the rules

- One decision in six places: a helper `is_auto_cleanup_dispvm()` and the same guard in five handlers (C1.2, C3.7;
  the guide lists "New helper functions next to an existing one" under Avoid). 19 changed non-test lines.
- 97 added test lines that rewrite the `qubes.ext.handler()` stub into an event-delivery harness (C4.3, test ratio 5.7).
- Tests and fix in one commit (15 Dec rule C4.7), and a `Co-authored-by: sisyphus-dev-ai` trailer (dropped 14 Dec, C5.3).

## Owner note (C1.2)

1. Owner: `AppmenusExtension.update_appmenus(vm)` in `qubesappmenusext/__init__.py`, the only function that asks the
   GUI qube for a menu update. Every handler the PR guards ends in it; it already holds the other per-qube "don't ask"
   checks (no GUI qube, GUI qube not running and the update is queued instead).
2. Existing logic reused: the condition qvm-appmenus uses, `vm.klass == 'DispVM' and vm.auto_cleanup`
   (`qubesappmenus/__init__.py:307`, `:543`). Test fixtures: `TestVM` stand-in in `TC_00_Appmenus`.
3. Sibling entry points: `remove_appmenus()` stays as is (it also deletes what `qvm-sync-appmenus` stored).
4. Places this patch will change: `update_appmenus()` only; one test in `TC_00_Appmenus`.

Duplication count (C3.7): `vm.klass == 'DispVM' and vm.auto_cleanup`: 2 places on base (qubesappmenus), 3 on head
(+ `update_appmenus()`). The extension runs in qubesd on `qubes.vm` objects and qvm-appmenus in the GUI qube on
`qubesadmin` objects, in different packages, so they can't share a helper.

## Earlier rework reused, and what was not

Lane RESUBMIT-CODE-desktop-linux-common-w2 (15 Dec, NOTES.md says Opus 5.5) reached the same design, ran two plan
council rounds (round 2 clean) and two bare-metal end-to-end runs on its tree `5b0d4294`. Its transcript is not on
aws2 (/srv/lanes has no lane dir for it, no omo session store), so per the brief its code is not reused: this lane
wrote the change and the test from the code above. The result is the same tree, `5b0d42945789148d7500caa5cc4458e8b6f18fda`
(checked with `git rev-parse HEAD^{tree}`), so w2's end-to-end runs (perf3bm, run 2, arms main / revision / main again)
tested exactly the tree that ships, and they are reused as the proof. w2's plan rounds are reused as the plan council
record (the plan is the same); patch and shape rounds run in this lane.

## Commits (C4.7)

The test fails on the base, so the fix goes first and the test second:
1. `appmenus: skip menu updates for auto-cleanup disposables` (extension, 3 lines).
2. `tests: check that auto-cleanup disposables get no menu update` (tests.py, 18 lines).
Each commit runs the CI job on its own.

## Out of scope

The `property-set:provides_network` handler is shadowed by the `property-set:guivm` handler of the same method name on
`main`; a tracker note already exists (w2 TRACKER-NOTE-provides-network-handler.md). Not touched.

## Submission status note

Non-security PR found by code analysis (C0.2). It is already open and unreviewed; the brief asks to bring it to the
current standard, with no pacing for such reworks (user, 16 Dec).
