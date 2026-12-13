# qubes-manager: clone dialog refuses edits when the qube name has a dot (QubesOS/qubes-issues#10433)

When the source qube's name contains a dot, the Clone qube dialog suggests a name such as `e2e-if3.dot-clone-1` that its own validator does not accept, so any edit that keeps the dot is refused. The Qube Manager search box drops a typed dot for the same reason. This folder is the end-to-end record for commit `22379863f46e4d954833424d42fe3b57f62bd2d0` ("Accept dots in the clone name and search fields", on top of `QubesOS/qubes-manager` `main` at `55a87fe`).

## Result

| Step | qubes-manager 4.3.25-1 (stock) | 4.3.25 + this change |
|---|---|---|
| Clone `e2e-if3.dot`, click at the end of the suggested name, Backspace x7, type `copy` | name stays `e2e-if3.dot-clone-1` | name becomes `e2e-if3.dot-copy` |
| Click OK | (not tried) | `The qube was cloned successfully.`; `qvm-ls`: `e2e-if3.dot-copy`, AppVM, fedora-44-xfce, green |
| Type `e2e-if3.` in the search box | box shows `e2e-if3`, three qubes listed | box shows `e2e-if3.`, the two dotted qubes listed |

Regression checks with the change passed: typing over the preselected suggestion still works (`e2e-if3-new`), appending ` x/y+z` gives `e2e-if3-newxyz` (space, `/` and `+` are still refused), and Cancel creates no qube.

Why it happens: `QLineEdit` only rolls back an edit that makes the text invalid when the text was valid before it. `CloneVMDlg` fills in the suggested name before it installs the validator, so the field starts out counted as valid and every keystroke that leaves the dot in place is undone. Typing straight over the preselected text replaces it with a valid name, which is why the dialog seemed to work for the reporter some of the time.

## Environment

- Nested Qubes OS 4.3.2 lab under QEMU/KVM on an AWS host, KSM on at L0 (`mem-merge=on`). dom0 boot_id `d9411514-f9fe-493d-b191-a52096c150c8`.
- Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36, qubes-manager 4.3.25-1.fc41 (official RPM; `rpm -V` clean before the test and after the restore).
- A real XFCE session on dom0's `:0`, 1280x800. Every screenshot is a full-screen QMP `screendump` of that display.
- Pointer and keyboard input sent with `xdotool` inside the session; each event is in `logs/events.log` with its UTC time.

## How it was run

1. A throwaway AppVM named `e2e-if3.dot` was created. Qube Manager was started from a terminal, the qube was cloned from its context menu, and the suggested name was edited with real key presses; then `e2e-if3.` was typed into the search box (`logs/run-10433-before.log`, `shots/10433-before-*.png`).
2. The same steps ran after installing `qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm` (sha256 `88041fcda36d5fa5891b1909fcb011043cb8e1eeab1ea8bb9efd39984003fc94`), built with the repo's `rpm_spec/qmgr.spec.in` from `release4.3` (= v4.3.25-1) plus this commit only; this time the clone was completed with OK (`logs/run-10433-after.log`, `shots/10433-after-*.png`).
3. Regression checks with the same package (`logs/regress-10433.log`, `shots/10433-regress-*.png`).
4. The official stock RPM was reinstalled: signature OK, `rpm -V` clean, file hashes equal to the starting ones (`logs/restore.log`).

## Unit tests

Fedora 41 container set up like the repo's CI job (Python 3.13.9, PyQt6 6.8.1, Qt 6.8.3, pytest 8.3.4, qubes-core-admin-client `9bd168a`):

| Run | Result |
|---|---|
| `main` 55a87fe, full suite | 422 passed, 1 skipped (`logs/baseline-main.log`) |
| `main` + only the two new tests | `test_08_edit_name_with_dot` fails (`'test.dot-clone-1' == 'test.dot-clone-10'`), `test_237_searchbox_dot` fails (`'sys' == 'sys.'`) (`logs/B-tests-only-on-main.log`) |
| this change, full suite | 424 passed, 1 skipped (`logs/B-full-suite.log`) |

pylint 4.2.0 rates the touched modules 10.00/10 before and after (`logs/lint.log`).

## Not covered

- Real hardware. Only the nested lab was used.
- Qube Settings uses the same pattern for its name field, but that field is always disabled (renaming goes through a separate dialog without a validator), so it was left unchanged.

## Files

- `shots/10433-before-01..05`: Qube Manager open; context menu; clone dialog with `e2e-if3.dot-clone-1`; the same name after Backspace x7 and `copy`; the search box showing `e2e-if3` after typing `e2e-if3.`.
- `shots/10433-after-01..04`: clone dialog; the edited name `e2e-if3.dot-copy`; the success message with the new qube in the list; the search box showing `e2e-if3.`.
- `shots/10433-regress-01..04`: context menu of `e2e-if3-a`; a name typed over the selection; invalid characters refused; after Cancel.
- `logs/`, `patch/qubes-manager-10433-name-dot.patch`, `scripts/`: as for the other proofs.
