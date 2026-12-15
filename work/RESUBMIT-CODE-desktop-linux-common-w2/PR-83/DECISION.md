# PR #83 decision: rewrite

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83, "appmenus: skip menu updates for auto-cleanup
disposables [perf:mid]". Head `9428ee94454517e6479777f2d3780efd2c2e42fa` (tree `e4594bf774915049004db9cbb58ab561eef7184b`),
base `main` `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` (still the tip of `main` on 15 Dec). No review or human
comment on the PR (only Codecov), so nobody asked for this revision and no reply is owed.

Decided by: anthropic/claude-opus-5-5 (this lane's model; Fable 5.2 was unavailable at lane start, see NOTES.md).

## What the problem needs

qvm-appmenus makes no menu entries or icons for a disposable with `auto_cleanup` set (`appmenus_create()` and
`appicons_create()` return early for it), but the qubesd extension still asks the GUI qube for a menu update when such
a disposable is created (qubesd awaits that call before the disposable starts), when it gets the `menu-items` feature
of its disposable template, and when a preloaded one is used. The fix needs one decision: do not ask for a menu
update of a qube that cannot have menus.

## Owner of that decision

`AppmenusExtension.update_appmenus(vm)` is the only function that asks the GUI qube to update a qube's menus. Every
handler the PR guards (`domain-create-on-disk`, `domain-feature-set:menu-items`, `domain-feature-delete:internal`,
`property-set:label`, `property-set:guivm`) ends in a call to it, and so do the ones it does not guard (queued updates
processed at GUI qube start, the `appmenus-dispvm` and `template_for_dispvms` handlers, and the new pending-update
handler of fepitre's open #81). `update_appmenus()` already holds the other per-qube "don't ask" decisions: no GUI
qube, GUI qube not running. Whether a qube can have menus depends on the qube, not on the event, so the check belongs
there, once.

## Why the current head does not meet the 14 Dec rules

- One idea in six places: a new helper `is_auto_cleanup_dispvm()` plus the same guard in five handlers
  (`style-check --kind shape`: three `same-stmt` warnings for `if is_auto_cleanup_dispvm(vm):`), 19 changed non-test
  lines where 3 do the job (C1.2, C3.1, C3.7; guide: "New helper functions next to an existing one" is in Avoid).
- Tests: it rewrites the test stub of `qubes.ext.handler()` (4 existing test lines removed, `old-tests` warning) to
  build an event-delivery harness with four event tables, 97 added test lines (`test-ratio` 5.7). With the check in
  the owner, one test that calls `update_appmenus()` with the existing `TestVM` stand-in covers the behaviour (C4.3).
- The commit carries `Co-authored-by: sisyphus-dev-ai`, which the user dropped on 14 Dec (C5.3).

## The rewrite

- `update_appmenus()` returns before anything else for `vm.klass == 'DispVM' and vm.auto_cleanup`, the same condition
  qvm-appmenus uses. Count: `vm.klass == 'DispVM' and vm.auto_cleanup`: 2 places on base (`qubesappmenus`
  `appmenus_create()`, `appicons_create()`), 3 on head (+ `qubesappmenusext` `update_appmenus()`). Reason for the third:
  the extension runs inside qubesd on `qubes.vm` objects, qvm-appmenus in the GUI qube on `qubesadmin` objects, so the
  two packages cannot share a helper.
- Nothing else in the extension changes: removals stay as they are (they also delete what `qvm-sync-appmenus` stored).
- One test in `TC_00_Appmenus` (the guide's fixtures), `TestVM` stand-ins, its own event loop (the module is also loaded
  into core-admin's test run through `qubes.tests.extra`, so it must not touch the thread's loop).
- Same commit subject; message rewritten from the final diff; no co-author trailer; one commit.

Behaviour versus the current head: the same for every case the PR states. One more path is covered without new code:
while the GUI qube is off, such disposables are no longer added to its `menu-update-pending-for` list (the queued
update would have been a no-op run of qvm-appmenus). Side effect: the conflict with #81 in `create_on_disk()` goes
away, because `create_on_disk()` is no longer touched (checked with `git merge-tree` after the rewrite).

## Not decided here (for the orchestrator)

C0.2 and the user's stop on non-security submissions (14 Dec): this is a performance change found by code analysis,
with no user report, so it would not be opened today. It is already open, unreviewed, and this lane was asked to
bring its code in line; whether to keep it open or withdraw it is the orchestrator's or the user's call.

## Out of scope, noted for the tracker

On `main` the `property-set:provides_network` handler is never registered: the `property-set:guivm` handler reuses the
method name `provides_network_setter`, so the second definition replaces the first in the class (a menu refresh on a
`provides_network` change never happens). Not touched here; tracker note only.
