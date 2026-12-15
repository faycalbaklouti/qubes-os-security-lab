# qubes-manager: crash when a thread finishes during a message box (QubesOS/qubes-issues#10996)

Qube Manager aborts with `ValueError: list.remove(x): x not in list` when a second qube operation finishes while the error message of a first one is open. This folder is the end-to-end record for the fix in commit `63ea5bd2bb8a142f1cb80309f6cc760f3bb25dfd` ("Fix crash when a thread finishes during a message box", on top of `QubesOS/qubes-manager` `main` at `55a87fe`).

## Result

| Two qubes selected, Start/Resume, both starts fail | qubes-manager 4.3.25-1 (stock) | 4.3.25 + this change |
|---|---|---|
| Error dialog on top | `Not enough memory to start domain 'e2e-if3-a'` | `Not enough memory to start domain 'e2e-if3-b'` |
| Dialog left after the first OK | `e2e-if3-a` again; the `e2e-if3-b` error is never shown | `e2e-if3-a` |
| After the second OK | Qube Manager is gone: `ValueError: list.remove(x): x not in list`, exit status 134, SIGABRT core dump | Qube Manager keeps running, stderr empty, no new core dump |

Regression checks with the change all passed: a single failing start shows one dialog and Qube Manager continues; a working qube starts and shuts down from Qube Manager without dialogs; renaming a qube from Qube Settings (the `settings.py` copy of `clear_threads()`) renames it and closes the window as before.

## Environment

- Nested Qubes OS 4.3.2 lab under QEMU/KVM on an AWS host, KSM on at L0 (`mem-merge=on`). dom0 boot_id `d9411514-f9fe-493d-b191-a52096c150c8`.
- Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36, qubes-manager 4.3.25-1.fc41 (official RPM; `rpm -V` clean before the test and after the restore).
- A real XFCE session on dom0's `:0` (lightdm autologin enabled for the lab), 1280x800. Every screenshot is a full-screen QMP `screendump` of that display.
- Pointer and keyboard input sent with `xdotool` inside the session; each event is in `logs/events.log` with its UTC time.

## How it was run

1. Two throwaway AppVMs, `e2e-if3-a` and `e2e-if3-b`, got `memory` 40000 MiB so that every start fails at once with `Not enough memory to start domain` (`logs/setup-10996.log`). This stands in for the libxl start failures in the report: the crash only needs a second thread to finish while a message box is open.
2. Qube Manager was started from a terminal (so its stderr stays on screen), both qubes were selected, Start/Resume was clicked once, then OK on each dialog (`logs/run-10996-before.log`, `shots/10996-before-*.png`).
3. The same steps ran after installing `qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm` (sha256 `97321804d45346f947b483ebfa95fb67c26303fe296528263397d60065c1841b`), built with the repo's `rpm_spec/qmgr.spec.in` from `release4.3` (= v4.3.25-1) plus this commit. The changed code is identical on `main` and `release4.3`, and the commit cherry-picks cleanly (`logs/run-10996-after.log`, `shots/10996-after-*.png`).
4. Regression checks with the same package (`logs/regress-10996.log`, `shots/10996-regress-*.png`).
5. The official stock RPM was reinstalled: signature OK, `rpm -V` clean, file hashes equal to the starting ones (`logs/restore.log`).

## Unit tests

Fedora 41 container set up like the repo's CI job (Python 3.13.9, PyQt6 6.8.1, Qt 6.8.3, pytest 8.3.4, qubes-core-admin-client `9bd168a`):

| Run | Result |
|---|---|
| `main` 55a87fe, full suite | 422 passed, 1 skipped (`logs/baseline-main.log`) |
| `main` + only the two new tests | both fail with `ValueError: list.remove(x): x not in list` (`logs/A-tests-only-on-main.log`) |
| this change, full suite | 424 passed, 1 skipped (`logs/A-full-suite.log`) |

pylint 4.2.0 rates the three touched modules 10.00/10 before and after (`logs/lint.log`); black 24.4.2 reports the same 75 pre-existing lines on `main` and on the branch (`logs/black-compare.log`). The full-suite run used the first version of the commit (`f2bb5a4`); the final commit `63ea5bd` only rewords the subject and has the same tree (0-line diff).

## Not covered

- Real hardware. Only the nested lab was used; this is an ordering bug, so timing does not change the result once both threads end before the first OK.
- The libxl failure from the report (restarting sys-net, sys-firewall and sys-usb together) was not reproduced; the start failures were induced through the memory setting.
- The re-entrant case in Qube Settings is covered by the unit test only. Live, the normal rename path through the same method was checked.

## Files

- `shots/10996-before-01..05`: Qube Manager open; both qubes selected; first error dialog; the second dialog repeating `e2e-if3-a`; the crash (window gone, traceback in the terminal).
- `shots/10996-after-01..04`: both qubes selected; dialog for `e2e-if3-b`; dialog for `e2e-if3-a`; Qube Manager still running.
- `shots/10996-regress-01..09`: single failure (dialog, closed); normal start (clicked, running with the shutdown confirmation, shut down); Qube Settings rename (settings open, rename dialog, new name typed, renamed and closed).
- `logs/`: dom0 run logs, terminal output, input events, unit-test, lint and RPM build logs, restore log.
- `patch/qubes-manager-10996-clear-threads.patch`: the commit as `git format-patch` output.
- `scripts/`: the scripts used for the container tests, the RPM build, the screenshots and the lab steps.
