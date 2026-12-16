# FACTS: QubesOS/qubes-desktop-linux-common#83 (revision)

Title (new, title.txt): appmenus: skip updates for auto-cleanup disposables [perf:low]
(was "appmenus: skip menu updates for auto-cleanup disposables [perf:mid]"; the priority judge rated it [perf:low],
PRIORITY-qubes-desktop-linux-common-83/VERDICT.md, because no start-up gain was measured)
Kind: performance, not a security change. No issue number (found by code reading). Base: main 992d022c.
Terms: say "GUI qube" for the GuiVM; say "disposable" and "named disposable".

## Symptom

When a disposable with auto_cleanup set is created (the kind `qvm-run --dispvm` and @dispvm qrexec calls create),
the qubesd appmenus extension asks the GUI qube to update that disposable's menus: one
`qubes.UpdateAppMenusFor+<name>` call, which runs `qvm-appmenus --update` there. qubesd awaits this call in the
`domain-create-on-disk` handler, so the disposable starts only after it returns. A second update follows when the
disposable gets the `menu-items` feature copied from its disposable template. A preloaded disposable gets updates too,
and more when it is used.

These updates do nothing useful: qvm-appmenus creates no menu entries or icons for such a disposable
(`appmenus_create()` and `appicons_create()` return early for `vm.klass == 'DispVM' and vm.auto_cleanup`).

Who: every user who starts disposables. Each skipped update is one call into the GUI qube plus one qvm-appmenus run
there; with dom0 as the GUI qube it is a local service call.

## The change

Commit 1 (3 lines): `update_appmenus()` returns at once for a DispVM with auto_cleanup set, with the same condition
qvm-appmenus uses. `update_appmenus()` is the only function that asks the GUI qube for an update, and it already
returns early when there is no GUI qube and queues the update when the GUI qube isn't running. So every handler that
ends in it stops asking for such disposables, and while the GUI qube is off they are no longer added to its
`menu-update-pending-for` list.

Removing menus is unchanged on purpose: `remove_appmenus()` also deletes what `qvm-sync-appmenus` stored for the
disposable. Named disposables (auto_cleanup=False) and all other qubes are handled as before.

Commit 2 (15 lines): one unit test in TC_00_Appmenus with the existing TestVM stand-in. With the GUI qube stand-in
stopped, it checks that the queue lists a named disposable and an app qube, but not a disposable with auto_cleanup.

Why this design: one check in the function that owns the decision, instead of the previous head's helper plus the same
guard in five handlers (the previous head changed 19 code lines and added 97 test lines; this one has 3 and 15).

One side effect of skipping the run: qvm-appmenus `--update` also set a disposable's `menu-items` from its template's
`default-menu-items` when the disposable had none. That case needs a disposable template with `default-menu-items`
and no `menu-items`; the disposable now keeps an empty `menu-items`. qvm-appmenus makes no menus or icons for such a
disposable either way.

## Verification

Final branch: fix commit (tree 3718339e), test commit (tree 7a92541d); hashes change when signed.

Unit tests, the repository's CI job (`pylint qubesappmenus`, `coverage run -m unittest -v qubesappmenus.tests`) in
the qubesos-ci image, Python 3.15.2:
- main: 22 tests OK. Fix commit alone: 22 tests OK. Both commits: 23 tests OK. pylint 10.00/10 on each.
- Both commits with the fix reverted: `FAILED (failures=1)`,
  `AssertionError: 'disp1234 test-named-dispvm test-vm' != 'test-named-dispvm test-vm'`.
- Three broken variants of the check (no klass test, no auto_cleanup test, check moved after the queueing) each fail
  the new test.

End to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, KSM off in dom0, dom0 as the GUI qube, stock
qubes-core-dom0 4.3.53), 16 Dec: qubes-desktop-linux-common and qubes-menus RPMs built with the package spec from
main and from this exact tree (7a92541d), installed in turn with a qubesd restart, arms main, this PR, main again.
Counts are the qubesd journal lines `Updating appmenus for '<name>'` and `Removing appmenus for '<name>'`.

| case | main | this PR | main again |
|---|---|---|---|
| disposable with auto_cleanup, `qvm-run -p --dispvm=<dvm> -- hostname` | 2 updates + 1 removal | 0 + 1 | 2 + 1 |
| preloaded disposable, used by `qvm-run --dispvm` | 2 + 2 | 0 + 2 | 2 + 2 |
| named disposable: create, start, stop, remove | 2 + 1 | 2 + 1 | 2 + 1 |

Decisive log lines (one timed run per arm):

    [main] timed run 1: disp4354: output after 7.92 s, command done after 9.31 s; updates=2 removals=1
    [pr83] timed run 1: disp7065: output after 7.68 s, command done after 8.99 s; updates=0 removals=1
    [reverted] timed run 1: disp3851: output after 7.79 s, command done after 9.21 s; updates=2 removals=1

Normal use, the same in every arm: the named disposable gets its 5 menu files, which are removed with it; a label
change on an app qube and on a template clone re-colours their icons; the template clone gets 3 menu files; the
disposable template's 5 menu files stay; `qvm-sync-appmenus` for a running disposable with auto_cleanup stores
nothing and its folder is removed with the disposable. The signed 4.3.1 packages were reinstalled afterwards,
`rpm -V` clean, test qubes removed.

qubesd errors seen in the run also happen on main and are not caused by this change: a `FileExistsError` race in
qvm-appmenus for the named disposable (main and this PR, once each) and failed preload startup checks on that machine
(every arm). Both are on the proof page.

Time: this PR claims no speed-up. With dom0 as the GUI qube the times were too close and the runs too few to show a
difference (4 runs per arm on 16 Dec; on 15 Dec, 8 interleaved runs per side gave medians of 7.85 s and 7.89 s). Not
measured: a separate GUI qube (sys-gui), where each skipped update is a call into another qube.

Proof page with commands, full logs and CI logs: PROOF_URL

## Limits and other notes

- 4.3 is affected too; the two commits merge cleanly onto release4.3 (`git merge-tree`), not built or tested there.
- `git merge-tree` with the open #81 is clean (the previous head conflicted with it in `create_on_disk()`).
- Not touched: on main the `property-set:provides_network` handler is shadowed by the `property-set:guivm` handler,
  which reuses its method name. Separate problem, kept out of this PR.

## References

- qvm-appmenus checks: `qubesappmenus/__init__.py` lines 307 and 543 on main 992d022c.
- Extension: `qubesappmenusext/__init__.py`, `update_appmenus()` and `create_on_disk()`.
