# qubes-manager: clone dialog refuses edits when the qube name has a dot (QubesOS/qubes-issues#10433)

For a qube with a dot in its name, the Clone qube dialog suggests a name its own validator rejects. So any edit that keeps the dot is refused. For the test qube `e2e-if3.dot` the suggestion was `e2e-if3.dot-clone-1`. The Qube Manager search box drops a typed dot for the same reason.

This folder is the end-to-end record for commit `22379863f46e4d954833424d42fe3b57f62bd2d0`, "Accept dots in the clone name and search fields". It is on top of `main` of `QubesOS/qubes-manager` at `55a87fe`.

The fix went out as [QubesOS/qubes-manager#486](https://github.com/QubesOS/qubes-manager/pull/486), with separate fix and test commits whose combined tree matches the tested commit ([record](../QubesOS__qubes-manager__486-v3/README.md)). #486 was merged on 16 December 2026, and marmarek closed [QubesOS/qubes-issues#10433](https://github.com/QubesOS/qubes-issues/issues/10433) as completed at the same time.

## Result

The steps clone `e2e-if3.dot` from its context menu, click at the end of the suggested name, press Backspace 7 times and type `copy`. Then they type `e2e-if3.` into the search box.

| Step | 4.3.25-1 (stock) | 4.3.25 + this change |
|---|---|---|
| Edit the suggested name | the name stays e2e-if3.dot-clone-1 | the name becomes e2e-if3.dot-copy |
| Click OK | (not tried) | `The qube was cloned successfully.` |
| Search for "e2e-if3." | the box shows "e2e-if3", three qubes listed | the box shows "e2e-if3.", the two dotted qubes listed |

After OK, `qvm-ls` showed the new qube: `e2e-if3.dot-copy`, AppVM, fedora-44-xfce, green.

The stock dialog after Backspace x7 and `copy` (`shots/10433-before-04-edit-refused.png`):

![qubes-manager 4.3.25-1 stock: the clone name field still shows e2e-if3.dot-clone-1 after the edit](shots/10433-before-04-edit-refused.png)

The same edit with the change (`shots/10433-after-02-name-edited.png`):

![qubes-manager 4.3.25 with the change: the clone name field shows e2e-if3.dot-copy](shots/10433-after-02-name-edited.png)

Regression checks with the change passed. Typing over the preselected suggestion still works and gives a new name without a dot. Appending ` x/y+z` to that name drops those characters: space, `/` and `+` are still refused. Cancel creates no qube.

## Why it happens

`QLineEdit` only rolls back an edit that makes the text invalid when the text was valid before it. `CloneVMDlg` fills in the suggested name before it installs the validator. So the field starts out counted as valid, and every keystroke that leaves the dot in place is undone. Typing straight over the preselected text replaces it with a valid name, which is why the dialog seemed to work for the reporter some of the time.

## Environment

- Qubes OS 4.3.2 installed in a QEMU/KVM virtual machine. KSM was on in the host (`mem-merge=on`), and nothing here depends on timing or memory. dom0 boot_id `d9411514-f9fe-493d-b191-a52096c150c8`.
- Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36, qubes-manager 4.3.25-1.fc41. The official RPM: `rpm -V` was clean before the test and after the restore.
- A real XFCE session on dom0's `:0`, 1280x800. Every screenshot is a full-screen QMP `screendump` of that display.
- Pointer and keyboard input sent with `xdotool` inside the session. Each event is in [`logs/events.log`](logs/events.log) with its UTC time.

## How it was run

1. A throwaway AppVM named `e2e-if3.dot` was created. Qube Manager was started from a terminal, the qube was cloned from its context menu, and the suggested name was edited with real key presses. Then `e2e-if3.` was typed into the search box ([`logs/run-10433-before.log`](logs/run-10433-before.log), `shots/10433-before-*.png`).
2. The same steps ran after installing `qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm` (sha256 `88041fcda36d5fa5891b1909fcb011043cb8e1eeab1ea8bb9efd39984003fc94`). It was built with the repo's `rpm_spec/qmgr.spec.in` from `release4.3` (= v4.3.25-1) plus this commit only. This time the clone was completed with OK ([`logs/run-10433-after.log`](logs/run-10433-after.log), `shots/10433-after-*.png`).
3. Regression checks with the same package ([`logs/regress-10433.log`](logs/regress-10433.log), `shots/10433-regress-*.png`).
4. The official stock RPM was reinstalled: signature OK, `rpm -V` clean, file hashes equal to the starting ones ([`logs/restore.log`](logs/restore.log)).

## Unit tests

Fedora 41 container set up like the repo's CI job (Python 3.13.9, PyQt6 6.8.1, Qt 6.8.3, pytest 8.3.4, qubes-core-admin-client `9bd168a`):

| Run | Result |
|---|---|
| `main` 55a87fe, full suite | 422 passed, 1 skipped (`logs/baseline-main.log`) |
| `main` + only the two new tests | both fail (`logs/B-tests-only-on-main.log`) |
| this change, full suite | 424 passed, 1 skipped (`logs/B-full-suite.log`) |

On `main`, `test_08_edit_name_with_dot` fails with `'test.dot-clone-1' == 'test.dot-clone-10'`, and `test_237_searchbox_dot` fails with `'sys' == 'sys.'`.

pylint 4.2.0 rates the touched modules 10.00/10 before and after (`logs/lint.log`).

## Not covered

- Real hardware.
- Qube Settings uses the same pattern for its name field, but that field is always disabled (renaming goes through a separate dialog without a validator), so it was left unchanged.

## Files

- `shots/10433-before-01..05`: Qube Manager open, the context menu, the clone dialog with `e2e-if3.dot-clone-1`, the same name after Backspace x7 and `copy`, and the search box showing `e2e-if3` after typing `e2e-if3.`.
- `shots/10433-after-01..04`: the clone dialog, the edited name `e2e-if3.dot-copy`, the success message with the new qube in the list, and the search box showing `e2e-if3.`.
- `shots/10433-regress-01..04`: the context menu of a second test qube, a name typed over the selection, invalid characters refused, and the list after Cancel.
- [`logs/`](logs/), [`patch/qubes-manager-10433-name-dot.patch`](patch/qubes-manager-10433-name-dot.patch), [`scripts/`](scripts/): the run logs, the commit and the scripts.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and the test paragraph as posted in the pull request.

Written with AI assistance: AI agents ran this test, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
