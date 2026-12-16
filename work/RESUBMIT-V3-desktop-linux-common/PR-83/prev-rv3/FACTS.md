# FACTS: QubesOS/qubes-desktop-linux-common#83 (revision)

Title (unchanged): appmenus: skip menu updates for auto-cleanup disposables [perf:mid]
Kind: performance, not a security change. No issue number (found by code reading). Base: main 992d022c.
Terms: say "GUI qube" (or "interface qube") for the GuiVM; say "disposable" and "named disposable".

## Symptom

When an unnamed disposable (DispVM with auto_cleanup=True, the kind `qvm-run --dispvm` and @dispvm qrexec calls
create) is created, the qubesd appmenus extension asks the GUI qube to update that disposable's menus: one
`qubes.UpdateAppMenusFor+<name>` call, which runs `qvm-appmenus --update` there. qubesd awaits this call in the
`domain-create-on-disk` handler, so the disposable starts only after it returns. A second update follows when the
disposable gets the `menu-items` feature copied from its disposable template, and a preloaded disposable gets more
when it is used (its `internal` feature is removed).

These updates do nothing useful: qvm-appmenus creates no menu entries or icons for such a disposable
(`appmenus_create()` and `appicons_create()` return early for `vm.klass == 'DispVM' and vm.auto_cleanup`).

Who: every user who starts unnamed disposables. The cost of each skipped call is one qrexec call into the GUI qube
plus one qvm-appmenus run there; with dom0 as the GUI qube it is a local service call.

## The change

Commit 1 (3 lines): `update_appmenus()` returns at once for a DispVM with auto_cleanup set, with the same condition
qvm-appmenus uses. `update_appmenus()` is the only function that asks the GUI qube for an update, and it already
returns early when there is no GUI qube and queues the update when the GUI qube isn't running. So every handler that
ends in it stops asking for such disposables, and while the GUI qube is off they are no longer added to its
`menu-update-pending-for` list.

Removing menus is unchanged on purpose: `remove_appmenus()` also deletes what a user's `qvm-sync-appmenus` stored for
the disposable. Named disposables (auto_cleanup=False) and all other qubes are handled as before.

Commit 2 (18 lines): one unit test in TC_00_Appmenus with the existing TestVM stand-in: `update_appmenus()` makes no
service call for an auto-cleanup disposable and still awaits `qubes.UpdateAppMenusFor+test-named-dispvm` for a named one.
The test uses its own event loop because this module is also loaded into core-admin's test run.

Why this design: one check in the function that owns the decision, instead of the previous head's helper plus the same
guard in five handlers (the previous head had 19 changed code lines and 97 test lines; this one has 3 and 18).

One side effect of skipping the run: qvm-appmenus `--update` also set a disposable's `menu-items` from its template's
`default-menu-items` when the disposable had none. That case needs a disposable template with `default-menu-items`
and no `menu-items`; the disposable now keeps an empty `menu-items`. qvm-appmenus makes no menus or icons for such a
disposable either way, and the app menu lists it under its template with the template's entries. `qvm-appmenus
--get-whitelist <disposable>` reads the feature and would show the empty value (not checked live).

## Verification

Final branch: fix commit 41cf98f6 (tree 3718339e), test commit 1eccab29 (tree cb8f6bb3); hashes change when signed.
The end-to-end run used tree 5b0d4294, which differs only in the test assertion (assert_called_once_with ->
assert_awaited_once_with); qubesappmenusext/__init__.py is identical.

Unit tests, the repository's CI job (`pylint qubesappmenus`, `coverage run -m unittest -v qubesappmenus.tests`) in
the qubesos-ci image, Python 3.15.2:
- main: 22 tests OK. Commit 1 alone: 22 tests OK. Commit 2: 23 tests OK. pylint 10.00/10 on each.
- Commit 2 with the fix reverted: `FAILED (failures=1)`, `test_000_appmenus_ext_auto_cleanup_dispvm_not_updated`,
  `AssertionError: Expected 'mock' to not have been called. Called 1 times.`

End to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, KSM off in dom0, dom0 as the GUI qube, stock
qubes-core-dom0 4.3.53), with qubes-desktop-linux-common and qubes-menus RPMs built with the package spec from main
992d022c and from this exact tree (5b0d4294), installed in turn with a qubesd restart, arms main, this PR, main again.
Counts are the qubesd journal lines `Updating appmenus for '<name>'` and `Removing appmenus for '<name>'`.

| case | main | this PR | main again |
|---|---|---|---|
| unnamed disposable, `qvm-run -p --dispvm=<dvm> -- hostname` | 2 updates + 1 removal | 0 + 1 | 2 + 1 |
| preloaded disposable, used by `qvm-run --dispvm` | 3 + 2 | 0 + 2 | 3 + 2 |
| named disposable: create, start, stop, remove | 2 + 1 | 2 + 1 | 2 + 1 |

Decisive log lines (one timed run per arm):

    [main] timed run 1: disp6810: output after 7.74 s, command done after 8.82 s; updates=2 removals=1
    [pr83] timed run 1: disp2812: output after 7.83 s, command done after 9.03 s; updates=0 removals=1
    [reverted] timed run 1: disp5140: output after 7.95 s, command done after 9.15 s; updates=2 removals=1

Normal use, the same in every arm: the named disposable gets its 5 menu files, which are removed with it; a label change
on an app qube and on a TemplateVM clone re-colours their icons (1 update each); the TemplateVM clone gets 3 menu files;
the disposable template's 5 menu files stay; a folder made by `qvm-sync-appmenus` for a running unnamed disposable is
removed with the disposable; 0 "Failed to update/remove appmenus" lines and 0 qubesd tracebacks in each arm's checks.
The signed 4.3.1 packages were reinstalled afterwards, `rpm -V` clean, test qubes removed.

Time: no difference measurable with dom0 as the GUI qube. Time until `qvm-run -p --dispvm` printed its output, 8 runs
each in interleaved blocks: median 7.85 s on main, 7.89 s with this PR; the ranges overlap. Not measured: a separate
GUI qube (sys-gui), where each skipped update is a qrexec call into another qube.

Proof page with commands, full logs and CI logs: PROOF_URL

## Limits and other notes

- 4.3 is affected too; the two commits merge cleanly onto release4.3 (`git merge-tree`), not built or tested there.
- `git merge-tree` with the open #81 is clean (the previous head conflicted with it in `create_on_disk()`).
- Not touched: on main the `property-set:provides_network` handler is shadowed by the `property-set:guivm` handler,
  which reuses its method name. Separate problem, kept out of this PR.

## References

- qvm-appmenus checks: `qubesappmenus/__init__.py` lines 307 and 543 on main 992d022c.
- Extension: `qubesappmenusext/__init__.py`, `update_appmenus()` and `create_on_disk()`.
