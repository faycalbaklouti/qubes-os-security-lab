# qubes-manager: crash when a thread finishes during a message box (QubesOS/qubes-issues#10996)

Qube Manager crashes when a second qube operation finishes while the first error dialog is open. It aborts with `ValueError: list.remove(x): x not in list`. This folder records the end-to-end test of commit `63ea5bd2bb8a142f1cb80309f6cc760f3bb25dfd`, "Fix crash when a thread finishes during a message box". It is on top of `main` of `QubesOS/qubes-manager` at `55a87fe`.

The fix went out as [QubesOS/qubes-manager#485](https://github.com/QubesOS/qubes-manager/pull/485), with separate fix and test commits whose combined tree matches the tested commit ([record](../QubesOS__qubes-manager__485-v3/README.md)). #485 was merged on 16 December 2026, and marmarek closed [QubesOS/qubes-issues#10996](https://github.com/QubesOS/qubes-issues/issues/10996) as completed at the same time.

## Result

Two qubes, A and B, are selected, and Start/Resume is clicked once. Both starts fail, and each error reads `Not enough memory to start domain '<name>'`.

| Step | 4.3.25-1 (stock) | 4.3.25 + this change |
|---|---|---|
| Error dialog on top | the error for qube A | the error for qube B |
| Dialog left after the first OK | qube A again; the error for qube B is never shown | the error for qube A |
| After the second OK | Qube Manager is gone: exit status 134, SIGABRT core dump | Qube Manager keeps running, stderr empty, no new core dump |

With the stock package, the terminal shows `ValueError: list.remove(x): x not in list` before the exit.

The stock package after the second OK (`shots/10996-before-05-crashed.png`):

![qubes-manager 4.3.25-1 stock after the second OK: Qube Manager is gone, and the terminal shows ValueError: list.remove(x): x not in list and exit status 134](shots/10996-before-05-crashed.png)

With the change, after both dialogs (`shots/10996-after-04-manager-still-running.png`):

![qubes-manager 4.3.25 with the change: Qube Manager is still running with both qubes selected](shots/10996-after-04-manager-still-running.png)

Regression checks with the change all passed:

- A single failing start shows one dialog, and Qube Manager continues.
- A working qube starts and shuts down from Qube Manager without dialogs.
- Renaming a qube in Qube Settings succeeds and closes the window, as before. This runs the `settings.py` copy of `clear_threads()`.

## Environment

- Qubes OS 4.3.2 installed in a QEMU/KVM virtual machine. KSM was on in the host, with `mem-merge=on`, and the result doesn't depend on timing or memory (see Not covered). dom0 boot_id `d9411514-f9fe-493d-b191-a52096c150c8`.
- Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36, qubes-manager 4.3.25-1.fc41. The official RPM: `rpm -V` was clean before the test and after the restore.
- A real XFCE session on dom0's `:0`, with lightdm autologin enabled for the test machine, at 1280x800. Every screenshot is a full-screen QMP `screendump` of that display.
- Pointer and keyboard input sent with `xdotool` inside the session. Each event is in [`logs/events.log`](logs/events.log) with its UTC time.

## How it was run

1. Two throwaway AppVMs, A and B, got `memory` 40000 MiB, so that every start fails at once with `Not enough memory to start domain` ([`logs/setup-10996.log`](logs/setup-10996.log)). This stands in for the libxl start failures in the report: the crash only needs a second thread to finish while a message box is open.
2. Qube Manager was started from a terminal, so its stderr stays on screen. Both qubes were selected, Start/Resume was clicked once, then OK on each dialog ([`logs/run-10996-before.log`](logs/run-10996-before.log), `shots/10996-before-*.png`).
3. The same steps ran after installing `qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm` (sha256 `97321804d45346f947b483ebfa95fb67c26303fe296528263397d60065c1841b`). It was built with the repo's `rpm_spec/qmgr.spec.in` from `release4.3` (= v4.3.25-1) plus this commit. The changed code is identical on `main` and `release4.3`, and the commit cherry-picks cleanly ([`logs/run-10996-after.log`](logs/run-10996-after.log), `shots/10996-after-*.png`).
4. Regression checks with the same package ([`logs/regress-10996.log`](logs/regress-10996.log), `shots/10996-regress-*.png`).
5. The official stock RPM was reinstalled: signature OK, `rpm -V` clean, file hashes equal to the starting ones ([`logs/restore.log`](logs/restore.log)).

The qubes appear by role here and by names starting with e2e-if3 in the logs and screenshots.

## Unit tests

Fedora 41 container set up like the repo's CI job (Python 3.13.9, PyQt6 6.8.1, Qt 6.8.3, pytest 8.3.4, qubes-core-admin-client `9bd168a`):

| Run | Result |
|---|---|
| `main` 55a87fe, full suite | 422 passed, 1 skipped (`logs/baseline-main.log`) |
| `main` + only the two new tests | both fail with `ValueError: list.remove(x): x not in list` (`logs/A-tests-only-on-main.log`) |
| this change, full suite | 424 passed, 1 skipped (`logs/A-full-suite.log`) |

pylint 4.2.0 rates the three touched modules 10.00/10 before and after (`logs/lint.log`). black 24.4.2 reports the same 75 pre-existing lines on `main` and on the branch (`logs/black-compare.log`). The full-suite run used the first version of the commit (`f2bb5a4`). The final commit `63ea5bd` only rewords the subject and has the same tree (0-line diff).

## Not covered

- Real hardware. This is an ordering bug, so timing does not change the result once both threads end before the first OK.
- The libxl failure from the report (restarting sys-net, sys-firewall and sys-usb together) was not reproduced. The start failures were induced through the memory setting.
- The re-entrant case in Qube Settings is covered by the unit test only. Live, the normal rename path through the same method was checked.

## Files

- `shots/10996-before-01..05`: Qube Manager open, both qubes selected, the first error dialog, the second dialog repeating qube A, and the crash (window gone, traceback in the terminal).
- `shots/10996-after-01..04`: both qubes selected, the dialog for qube B, the dialog for qube A, and Qube Manager still running.
- `shots/10996-regress-01..09`: a single failure, with the dialog open and closed. A normal start: clicked, running with the shutdown confirmation, and shut down. A Qube Settings rename: settings open, the rename dialog, the new name typed, and renamed and closed.
- [`logs/`](logs/): dom0 run logs, terminal output, input events, unit-test, lint and RPM build logs, the restore log.
- [`patch/qubes-manager-10996-clear-threads.patch`](patch/qubes-manager-10996-clear-threads.patch): the commit as `git format-patch` output.
- [`scripts/`](scripts/): the scripts used for the container tests, the RPM build, the screenshots and the test machine.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and the test paragraph as posted in the pull request.

Written with AI assistance: AI agents ran this test, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
