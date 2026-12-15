# qubes-desktop-linux-manager#363: infinite progress in the update GUI, tested on Qubes OS 4.3.2

When a template reports an infinite progress value, the official 4.3.26 update GUI stops reading that update's results. The row of that template stays at its last value, 10%, with no result icon. With the change, the GUI skips the value and both rows finish.

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363, revision `5d114996` (one commit). It changes one line: the handler that skips lines it can't parse now catches `OverflowError` as well as `ValueError`. It was tested as a backport onto `v4.3.26`, because a dom0 package built from `main` doesn't install on 4.3.

| `qubes-update-gui --targets test-template-inf,test-template-ok --force-update` | official `4.3.26-1` | `4.3.26` + this change |
|---|---|---|
| GUI log | `Exception in thread Thread-2 (read_stderrs)` and `OverflowError: cannot convert float infinity to integer` | no traceback |
| row of `test-template-inf`, which reports 10, inf, 50, 100 | stays at 10%, no result icon | result icon |
| row of `test-template-ok`, which reports 25, 50, 75, 100 | result icon | result icon |
| `test-template-ok` alone | result icon, no traceback | result icon, no traceback |

![official 4.3.26: the row of the template that reports inf stays at 10%](363-official-again-mixed.png)

![4.3.26 with the change: both rows have a result icon](363-patched-mixed.png)

The first screenshot is from the official package installed again after the patched one. The first run with the official package looks the same (`363-official-mixed.png`). On 4.3 the dialog still reaches "Update finished" with Next enabled. On `main` the page instead stays at "Update in progress..." with Next disabled, as a container test shows (`unit-and-ci.txt`).

The screen was shared with other test sessions. The taskbar shows a window of another session. Four of the six screenshots show an xfce "Log out user" dialog that key input from another session opened and closed during the run. Neither covers the two rows, and this test didn't interact with them.

## How the test was run

- `test-template-inf` and `test-template-ok` are throwaway templates, clones of fedora-44-xfce without network. In each, a Python start-up hook prints the values in `/etc/progress-script` on stderr when the update agent starts, and then exits with 100 ("no updates"). This stands in for a broken template. dom0's `qubes-vm-update` from `qubes-core-dom0-linux-4.3.26-1`, qrexec and the GUI are the shipped ones.
- For each package the test ran the GUI on dom0's screen as the desktop user, waited until the templates had started and halted again, and captured the whole screen. A mixed run used both templates, and a normal-only run used `test-template-ok`.
- This dom0's host name isn't `dom0`, and qubesadmin falls back to the host name to find dom0. So the GUI ran in its own UTS namespace with the host name `dom0`, as on a default install. Nothing else changed on the host.
- The RPMs come from `rpm_spec/qubes-desktop-linux-manager.spec.in`, built in a Fedora 41 container (`rpms.txt`). The run ends with the official RPM installed again, with the same SHA-256 header as before and `rpm -V` clean. Both templates are removed.

## Environment

Bare-metal Qubes OS 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66, `qubes-core-dom0-linux-4.3.26-1`, `qubes-core-dom0-4.3.53`. KSM affects memory accounting and timing, not this result, and it is off in this dom0.

## Unit test and CI

The new test feeds `read_stderrs()` a valid value and then `inf` for one row, and the result for a second row. It fails on `main` with `OverflowError`, passes with the change and fails again with the change reverted. On the revision, CI as the repository runs it passes: 447 tests passed and 1 skipped, against 446 on `main`. Pylint gives 10.00/10, mypy and black are clean, and the screenshot job passes. A container test runs the real progress page against a fake `qubes-vm-update` that prints 10, inf, 50 and the result. On `main` the page stays at "Update in progress..." with Next disabled. With the change it reaches "Update finished" with Next enabled (`unit-and-ci.txt`).

## Not covered

A real update with network access. Finite values outside 0-100 aren't part of this change. They don't stop the reader.

## Files

The run log is `run.log`, and the GUI's own logs are the six `363-*-gui.log` files. The six screenshots are full dom0 screens. The test script is `t363.sh` with its helpers and the start-up hook. `rpms.txt` and `unit-and-ci.txt` hold the build and test records.

Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
