# PR #83 decision: rewrite (pr-revision), written again on 16 Dec after the pre-judge hold

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83, "appmenus: skip menu updates for auto-cleanup
disposables [perf:mid]". PR head `9428ee94454517e6479777f2d3780efd2c2e42fa` (one commit), base `main`
`992d022cd39bc4523d67d62d52f2f4374b6ff0e1` (`git fetch` 16 Dec 04:5x UTC, unchanged). No review, no human comment, so
no reply is owed.

Decided and written by: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5), this lane, RESUBMIT-V3-desktop-linux-common,
session of 16 Dec from 04:49 UTC (transcript /srv/lanes/RESUBMIT-V3-desktop-linux-common/out.jsonl on aws2).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council
2026-12-16T04:50Z. guide read: qubes-desktop-linux-common 2026-12-16T04:50Z.

## Why the code was written again

The pre-judge held the item: the plan council's round 2 (COUNCIL/RESUBMIT-CODE-dlc-w2-83, run by a lanes4 lane
without a readable transcript) had no RESPONSES.md, and two critics noted that the test used only disposable
stand-ins. The orchestrator asked for every submitted line to be written in a session with a transcript. So this
session wrote both commits again on a fresh branch from main, with the earlier branch and records only as a
description of the behaviour.

## Why the current PR head does not meet the rules

- One decision in six places: a helper `is_auto_cleanup_dispvm()` and the same guard in five handlers (C1.2, C3.7).
- 97 added test lines that turn the `qubes.ext.handler()` stub into an event-delivery harness (C4.3).
- Test and fix in one commit (C4.7), and a `Co-authored-by: sisyphus-dev-ai` trailer (C5.3).

## Owner note (C1.2)

1. Owner: `AppmenusExtension.update_appmenus(vm)` in `qubesappmenusext/__init__.py`, the only function that asks the
   GUI qube for a menu update or queues one in the GUI qube's `menu-update-pending-for` feature. Every handler the PR
   head guards ends in it, and it already holds the other per-qube "don't ask" checks.
2. Existing logic reused: the condition qvm-appmenus uses, `vm.klass == 'DispVM' and vm.auto_cleanup`
   (`qubesappmenus/__init__.py:307`, `:543`). Test fixture: the `TestVM` stand-in in `TC_00_Appmenus`.
3. Sibling entry point: `remove_appmenus()` stays as is (it also deletes what `qvm-sync-appmenus` stored).
4. Places this patch will change: `update_appmenus()`; one test in `TC_00_Appmenus`.

Duplication (C3.7): `vm.klass == 'DispVM' and vm.auto_cleanup`: 2 places on base (qubesappmenus), 3 on the branch
(+ `update_appmenus()`). The extension runs in qubesd on `qubes.vm` objects, qvm-appmenus in the GUI qube on
`qubesadmin` objects, in different packages, so they can't share a helper.

## What changed against the held branch (tree cb8f6bb3)

- Fix commit 37488048: same 3 lines, same tree 3718339e. The commit message now says the early return comes "before an update
  is requested or queued".
- Test commit c562cfca (tree 7a92541d): answers the round-2 test points. The GUI qube stand-in is stopped, and the test checks its
  `menu-update-pending-for` queue for a disposable with auto_cleanup, a named disposable and an app qube without an
  `auto_cleanup` attribute. Three mutants of the guard now fail (no klass check, no auto_cleanup check, guard below
  the queue branch); the held test let the first and the last pass. It needs no mock, and keeps a private event loop
  because the module also runs in core-admin's test process (RESPONSES.md, Neon 1). 15 test lines instead of 18.
- `git diff --shortstat origin/main`: PR head 2 files, +114 -6; held branch +21; this branch +18.

## Commits (C4.7)

The test fails on the base, so the fix goes first and the test second. Each commit runs the CI job on its own.

## Out of scope

The `property-set:provides_network` handler is shadowed by the `property-set:guivm` handler of the same method name on
`main` (pylint E0102 on main and on the branch); a tracker note exists (w2 TRACKER-NOTE-provides-network-handler.md).

## Records of this rewrite

- Plan: PLAN.md (option B, unchanged). The round-2 plan points are answered in COUNCIL/RESUBMIT-CODE-dlc-w2-83/round-2/RESPONSES.md
  (copy: PR-83/w2-round-2-RESPONSES.md).
- Council COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-v4: round 1 patch (clean, 5 non-blocking points answered),
  round 2 shape "ship" on tree 7a92541d (TREE), round 3 prose cut-only (clean).
- End-to-end re-run on this exact tree, 16 Dec 05:04-05:33 UTC, bare metal, KSM off: same counts as on 15 Dec, normal
  use unchanged. Two qubesd error kinds that also occur on main are on the proof page, and one of them has its own
  tracker note (TRACKER-NOTE-appicons-makedirs-race.md).

## Title tag (pre-judge hold, automatic round 2, answered 16 Dec)

The hold: the title kept [perf:mid] although no start-up gain was measured. The skeptical priority judge
(PRIORITY-qubes-desktop-linux-common-83/VERDICT.md, claude-opus-5-5) rated it [perf:low], and the orchestrator decided
to add a title_file with that tag and change nothing else (ORCHESTRATOR-DECISIONS.md, 10:16Z).

- Plan: PLAN-title.md (option A: same wording, new tag). Council COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-title
  round 1 plan (GPT 6.3 Astra, clean, 2 non-blocking points answered in its RESPONSES.md), round 2 prose cut-only on
  the title (GPT 6.3 Astra, clean). The cut removed "menu"; I took the cut text, because the `appmenus:` prefix
  already says which updates are meant.
- New title (title.txt): `appmenus: skip updates for auto-cleanup disposables [perf:low]`. style-check --kind pr-body
  with that title on body.md: 0 FAIL, the same 3 WARN as before (answered in SUMMARY.md).
- Unchanged: code, commits, tree 7a92541d, bundle rv4, body.md (sha256 259a8eb0...), proof. The body carries no tag.
  So no new shape round, end-to-end run or body rewrite was needed. push.md now also replaces the title.
