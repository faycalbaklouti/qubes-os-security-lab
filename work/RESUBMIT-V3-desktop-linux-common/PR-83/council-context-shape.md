# Context for the patch round, QubesOS/qubes-desktop-linux-common#83 revision

Revision of an open, unreviewed PR (no maintainer comment). Old head 9428ee94: a helper is_auto_cleanup_dispvm() called
from five handlers, 19 non-test lines, 97 test lines with an event-delivery harness, test and fix in one commit.
The revision puts the check once in AppmenusExtension.update_appmenus(), the only function that asks the GUI qube to
update a qube's menus (it already returns early for "no GUI VM" and queues for "GUI VM not running"). The condition is
the one qvm-appmenus uses in appmenus_create() and appicons_create() (qubesappmenus/__init__.py:307, :543); the
extension runs in qubesd on qubes.vm objects, qvm-appmenus in the GUI qube on qubesadmin objects, so they can't share
a helper. remove_appmenus() is unchanged on purpose: removal also deletes what qvm-sync-appmenus stored for the qube.

Commits: 1) fix (3 lines), 2) test (18 lines) in TC_00_Appmenus with the TestVM stand-in. The test uses its own event
loop because the module is also loaded into core-admin's test run (qubes.tests.extra), where asyncio.run() would unset
the thread's loop.

CI job (qubesos-ci image, Python 3.15.2, pylint qubesappmenus + coverage unittest):
| arm | pylint | unittest |
|---|---|---|
| main 992d022c | 10.00/10 | 22 OK |
| commit 1 (fix only) | 10.00/10 | 22 OK |
| commit 2 (final, tree 5b0d4294) | 10.00/10 | 23 OK |
| final with the fix reverted | 10.00/10 | FAILED: test_000_appmenus_ext_auto_cleanup_dispvm_not_updated, "Expected 'mock' to not have been called. Called 1 times." |

End to end, bare-metal Qubes OS 4.3.2 (KSM off, dom0 as GUI qube), RPMs of main and of this exact tree built with the
package spec, arms main / revision / main again: unnamed disposable 2 updates + 1 removal -> 0 + 1; used preloaded
disposable 3 + 2 -> 0 + 2; named disposable 2 + 1 in every arm, its 5 menu files created and removed; app qube and
TemplateVM label changes re-tint icons in every arm; 0 "Failed to update/remove appmenus" lines and 0 qubesd tracebacks
in each arm's check window. Known difference: a disposable whose template has default-menu-items but no menu-items no
longer gets menu-items set from them (the skipped qvm-appmenus run did that); nothing reads that feature on an
auto-cleanup disposable. Start-up time with dom0 as GUI qube: no measurable difference (medians 7.85 s vs 7.89 s).
git merge-tree with the open PR #81: clean (the old head conflicted in create_on_disk()).

## Since the patch round
Patch round 1 (GPT 6.3 Astra) was clean. Applied: commit messages reworded, and the test's positive assertion is now
assert_awaited_once_with. Final head 5737f71e, tree cb8f6bb3a72852aee5e192f30ff43453622a47f1. CI on the new commits:
main 22 OK, fix commit 22 OK, final 23 OK, fix reverted FAILED (same assertion). The end-to-end run used tree 5b0d4294,
which differs from this tree only in that one assertion in qubesappmenus/tests.py; qubesappmenusext/__init__.py is
byte-identical.
