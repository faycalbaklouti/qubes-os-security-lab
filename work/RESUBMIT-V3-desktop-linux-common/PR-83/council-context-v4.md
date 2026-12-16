# Context: QubesOS/qubes-desktop-linux-common#83, branch rewritten in lane RESUBMIT-V3-desktop-linux-common (16 Dec)

Open PR, no maintainer review or comment. Base main 992d022c. The PR's current head 9428ee94 has a helper
is_auto_cleanup_dispvm() called from five handlers (19 non-test lines) and a 97-line event-delivery test harness in
the fix commit. This branch replaces it with two commits:

1. fix 37488048 (tree 3718339e): early return at the top of AppmenusExtension.update_appmenus() for
   `vm.klass == 'DispVM' and vm.auto_cleanup`. update_appmenus() is the only function that asks the GUI qube to update
   a qube's menus, or queues the request in the GUI qube's `menu-update-pending-for` feature when it is stopped. The
   condition is the one qvm-appmenus uses in appmenus_create() and appicons_create() (qubesappmenus/__init__.py:307,
   :543), which create nothing for such a disposable. The extension runs in qubesd on qubes.vm objects and qvm-appmenus
   in the GUI qube on qubesadmin objects, so they can't share a helper. remove_appmenus() is unchanged on purpose:
   removal also deletes what qvm-sync-appmenus stored for the disposable.
2. test c562cfca (tree 7a92541d): one test in TC_00_Appmenus with the TestVM stand-in. The GUI qube stand-in is
   stopped, so update_appmenus() queues instead of calling; the test checks that the queue lists the named disposable
   and the app qube and not the disposable with auto_cleanup. TestVM sets no auto_cleanup by default, so the app qube
   stand-in has none, like a real AppVM. The test uses a private event loop instead of asyncio.run(): setup.py lists
   qubesappmenus.tests:list_tests under qubes.tests.extra, so it also runs in core-admin's test process, where
   QubesTestCase.setUp() keeps one thread loop for the libvirt event implementation and asyncio.run() would clear it.

Plan council: COUNCIL/RESUBMIT-CODE-dlc-w2-83 rounds 1-2 (option B chosen by all critics); round-2 points answered in
that folder's round-2/RESPONSES.md. This branch's test answers the round-2 test points (non-DispVM stand-in, queue path).

CI job (qubesos-ci image, Python 3.15.2: pylint qubesappmenus, coverage run -m unittest -v qubesappmenus.tests):

| arm | pylint | unittest |
|---|---|---|
| main | 10.00/10 | 22 OK |
| fix commit | 10.00/10 | 22 OK |
| both commits | 10.00/10 | 23 OK |
| both, fix reverted | 10.00/10 | FAILED: queue 'disp1234 test-named-dispvm test-vm' != 'test-named-dispvm test-vm' |
| mutant: `if vm.auto_cleanup:` | 10.00/10 | ERROR: AttributeError: 'TestVM' object has no attribute 'auto_cleanup' |
| mutant: `if vm.klass == 'DispVM':` | 10.00/10 | FAILED: 'test-vm' != 'test-named-dispvm test-vm' |
| mutant: guard moved below the queue branch | 10.00/10 | FAILED: 'disp1234 test-named-dispvm test-vm' != ... |

pylint E,W on qubesappmenusext (not in CI): same messages on main and the branch.

End to end (bare-metal Qubes OS 4.3.2, dom0 as GUI qube, RPMs of main and this tree, arms main / revision / main
again): the run of 15 Dec on a tree with the same runtime file showed unnamed disposable 2 updates + 1 removal ->
0 + 1, used preloaded disposable 3 + 2 -> 0 + 2, named disposable 2 + 1 in every arm; a re-run on this exact tree is
in progress. `git diff --shortstat origin/main`: 2 files changed, 18 insertions (PR head: +114 -6).
