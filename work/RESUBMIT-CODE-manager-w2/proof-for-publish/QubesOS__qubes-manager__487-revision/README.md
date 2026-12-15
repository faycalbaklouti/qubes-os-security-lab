# Qube Settings: show and clear the PCI "no strict reset" option (revision of qubes-manager#487)

Qube Settings never shows which PCI devices use the no strict reset option, and it can't turn the option off. The dialog behind "Configure strict reset for PCI devices" opens with all devices unselected, and Apply then leaves the option on. This is [qubes-issues#5554](https://github.com/QubesOS/qubes-issues/issues/5554), reported by marmarek for R4.0 and closed without a fix when R4.0 reached end of life. It still happens with qubes-manager 4.3.25-1 on Qubes OS 4.3.2.

This folder is the end-to-end record for commit `ee251b691b84c19c59c7898e1ba512226c352c61`, the revision of [qubes-manager#487](https://github.com/QubesOS/qubes-manager/pull/487) on `main` 55a87fe7. The PR's first commit keeps the choice by port. Then a device that takes the port of another one silently gets that device's choice. The revision keeps the choice with the device of each assignment instead, and the tests and the commit message are new. The proof for the first commit is [QubesOS__qubes-manager__settings-pci-strict-reset-5554](../QubesOS__qubes-manager__settings-pci-strict-reset-5554/README.md).

No security impact was demonstrated: the option only changes when the dom0 user sets it, or when a device takes over a choice made for another one, which this revision prevents.

## Result

There were four runs on one lab dom0 on 15 Dec 2026. In this order, they used the official package, a build with the PR's current head (for the replacement case only), a build with this commit, and the official package again. The device is the emulated SMBus controller `dom0:00_1f.3`, assigned with `qvm-device pci assign --required` to a halted HVM qube. That qube is called `rcmw2-hvm`: the lab is shared, so the throwaway qube has a name no other test uses. After each run the assignment was read back from qubesd.

| Case | Official 4.3.25-1 | With the commit | Official again |
|---|---|---|---|
| The device has `no-strict-reset=True`. Open the dialog. | not selected | selected | not selected |
| Unselect it, OK, Apply. | still `no-strict-reset=True` | the option is removed | still `no-strict-reset=True` |
| No option yet. Select, Apply, unselect, Apply, in one window. | set, and still set after the second Apply | set, then removed | set, and still set |
| Only a device that is gone has the option at that port. Replace it with the device now there, Apply. | no option | no option | no option |

With the PR's current head, the last case gives the new device `no-strict-reset=True`, and the dialog shows it as selected (`logs/2a-pr-head.log`). The official package gets it right only because it never matches a stored choice at all.

The first two rows with the official package (`logs/1-official.log`):

```
$ asg.py show    # before the GUI run
  rcmw2-hvm      pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', False)]
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
$ asg.py show    # after the GUI run
  rcmw2-hvm      pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=no-strict-reset=True
```

The same two rows with the commit (`logs/2-with-the-commit.log`):

```
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller', True)]
  in the dialog: deselect; selected now []; pressing OK
  pressing Apply
$ asg.py show    # after the GUI run
  rcmw2-hvm      pci   dom0:00_1f.3:0x8086:0x2930::p0c0500  mode=required  options=-
```

The replacement case starts from an assignment for a device id that isn't at that port, which stands for a device that was replaced at the same address. With the PR's current head (`logs/2a-pr-head.log`):

```
$ qvm-device pci assign --required -o no-strict-reset=True rcmw2-hvm dom0:00_1f.3:0x1111:0x2222::p0c0500
  devices always connected at start: ['00:1f.3 ?******: unknown vendor unknown pci device']
  selecting the device that is gone in 'always connected'; pressing the remove button
  selecting available device '00:1f.3 PCI_Serial_Bus: Intel Corporation 82801I (ICH9 Family) SMBus Controller'; pressing the add button
  pressing Apply
  assignments after the replacement (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
```

With the commit, the same steps end with `options=-`, and the dialog shows the new device as not selected (`logs/2-with-the-commit.log`). The official package again gives the same log as the first run, apart from the run's name and time (`logs/3-official-again.log`).

The dialog for the device that has the option set, with the official package and with the commit. All captures are full-screen captures of the lab's display:

![Official 4.3.25-1: the device with no-strict-reset set is not selected](shots/stock1-strict-off-strict-reset-dialog-1.png)

![With the commit: the device is selected](shots/rev-strict-off-strict-reset-dialog-1.png)

The dialog after the replacement, with the PR's current head and with the commit:

![PR's current head: the new device shows the choice made for the device that is gone](shots/head-replace-strict-reset-dialog-after-replacement.png)

![With the commit: the new device has no choice yet](shots/rev-replace-strict-reset-dialog-after-replacement.png)

## What must keep working

Each line was checked in the official, revision and official-again runs, with the same result.

| Behaviour | Check | Result |
|---|---|---|
| Turning the option on in the dialog | first Apply of the third row | `no-strict-reset=True` is stored |
| Adding a PCI device with "no strict reset" chosen, then removing it | `devices-normal` | stored with the option, then removed |
| Saving another setting in the same window | `prohibit` (Advanced tab, "Prohibit start", OK) | saved with the default rationale |

## Unit tests

The tests ran in a Fedora 44 container set up like the repository's GitLab CI. It has Python 3.14.10, PyQt6 6.11.0 with Qt 6.11.3, pytest 8.4.2, pylint 4.2.0 and qubes-core-admin-client e0746d6f (`logs/unit-tests.log`).

| Run | Result |
|---|---|
| The CI jobs on the commit | pylint 10.00/10; 425 passed, 1 skipped |
| `main` with only the new tests | `test_605` fails; `test_606` and `test_607` pass, because `main` never shows a stored choice |
| The commit | all three pass |
| The commit with the removal of the option, the saved selection or the line that sets the option again undone | `test_605` fails each time |
| The commit with the read rule undone | `test_606` fails |
| The commit with the choice kept by port, as in the PR's current head | `test_607` fails |
| A strict-reset dialog that lists nothing | `test_605` and `test_606` fail |

`scripts/mutate.py` makes each of these changes and refuses to run if a change doesn't apply exactly. The PR's first commit also had a test gap: its tests still passed with the line that sets the option again replaced by `pass` (`logs/pr-head-tests-mutant.log`). The screenshots job of the CI gives the same result on `main` and with the commit (`logs/screenshots-job.log`). The commit cherry-picks onto release4.3 without conflicts (`logs/cherry-pick-release4.3.txt`).

## Two assignments at one port

With the repository's own `test-pci-dev` fixture, which has two assignments at one port, the window now keeps a separate choice for each of them. Selecting the present device writes the option to that device only, and unselecting it removes the option from that device only. On `main` and with the PR's current head, the same steps write the option to both assignments. The experiments log shows this on `main`, on a commit with the same code as the PR's current head, and on the code of this revision (`logs/experiments-main-head-revision.log`). The scratch tests are in `scripts/experiments-test.py`.

## How it was tested

The lab runs Qubes OS 4.3.2 nested under QEMU/KVM. KSM is on at the outer host and off in the lab's dom0. Nothing here depends on timing or memory accounting. Versions: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin-4.3.36-1.fc41. The official package is qubes-manager-4.3.25-1.fc41, and `rpm -K` reports its digests and signatures as OK. On 15 Dec 2026 it is the newest build in the current and current-testing repositories of Qubes OS 4.3, and security-testing has none.

The two test builds are the tag v4.3.25-1 plus one commit each: qubes-manager-4.3.25-1.0.rcmw2.487c.fc41 with this commit, and qubes-manager-4.3.25-1.0.rcmw2.487head.fc41 with the PR's current head. They were built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/rpm-build.log`). The live run used the tag because the spec file on `main` requires qubes-desktop-linux-common 4.4.0 or later, which Qubes OS 4.3.2 doesn't have. Each commit has the same patch id on the tag as on `main` (`logs/patch-id-tag-vs-main.txt`). The install logs record the sha256 of `settings.py` and `device_list.py` after each swap. After the runs the official package was put back, and `rpm -V` reports no differences (`logs/restore.log`).

Qube Settings ran in the real XFCE session on dom0's display against the real qubesd. A script (`scripts/t02.py`) opened the installed settings window in that session and pressed its buttons through Qt, so there was no pointer input. Message boxes were written to the log. Other tests on this shared lab had left windows open: four tray-widget error dialogs and a qrexec "Operation execution" window. They were moved to the second workspace for the run so they wouldn't cover the dialog, and moved back afterwards. Display power saving was off during the run and was restored afterwards (`logs/teardown.log`). The screenshots are full-screen QMP captures of the lab's 1280x800 display, taken from the host.

## Not covered

Starting a qube with the device: the lab has no IOMMU, so a PCI device can't be passed through. The bug is in how the window reads and writes the assignment, which was read back from qubesd. A real hardware swap: the replacement case uses an assignment for a device id that isn't present. Also not covered: pointer input, and `main` itself on a live system.

## Files

- `logs/setup.log`: versions, signatures and the lab state before the runs
- `logs/1-official.log`: the run with the official package
- `logs/install-pr-head.log`, `logs/2a-pr-head.log`: the swap to the build with the PR's current head, and its replacement case
- `logs/install-test.log`, `logs/2-with-the-commit.log`: the swap to the build with this commit, and its run
- `logs/restore.log`, `logs/3-official-again.log`: the swap back and the run with the official package again
- `logs/teardown.log`: the removal of the test qube and the lab state after the runs
- `logs/unit-tests.log`: the CI jobs, the test arms and the experiments on this commit
- `logs/screenshots-job.log`: the screenshots job on `main` and with the commit
- `logs/experiments-main-head-revision.log`: the same-port and replacement experiments on `main`, with the code of the PR's current head and with the code of this revision
- `logs/pr-head-tests-mutant.log`: the tests of the first commit, with and without the line that sets the option again
- `logs/rpm-build.log`: the builds of the two test packages
- `logs/patch-id-tag-vs-main.txt`: the patch ids of both commits on the tag and on `main`
- `logs/cherry-pick-release4.3.txt`: the cherry-picks onto release4.3
- `patches/`: the commit as made on `main`
- `scripts/`: the live driver and its wrapper, the lab run, the screenshot service, the CI, unit test, screenshots job, RPM build, mutation and experiment scripts, and the two container files
- `shots/`: the strict-reset dialog in every case of the four runs
- `shots/index.txt`: the time of each capture

Models used: finding by Gemini 4 Carbon (the problem was also reported by a person in QubesOS/qubes-issues#5554), verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
