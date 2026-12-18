# Global Config: device assignment rules get merged into one row

In Global Config, under Device Assignments, an "attach automatically" rule and an "ask to attach" rule for the same device are shown as one "will attach automatically" row. Editing that row and saving rewrites the ask rule as attach automatically. Rules for devices that have the same port and device id in two backend qubes are merged the same way. Five smaller problems on the same page are listed below.

No user has reported this, so it stays in this tracker and was not sent upstream. No security impact was demonstrated: every case needs the dom0 user to edit and save a rule in Global Config.

## Before and after

"Official" is `qubes-desktop-linux-manager-4.3.26-1.fc41`. "With the commits" is a test build of the same version that contains the five commits in `patches/`. The devices are loop devices in two backend qubes, 1 and 2. The rules were created with `qvm-device block assign`, and the result was read back from qubesd after each run. The qubes that get the devices are A, B and C. In the logs, the lab names of all five qubes end in `-a`, `-b`, `-c`, `-back` and `-back2`. A second run of the official package after the test build matched the first (`logs/3-official-again.log`).

| Case | Official 4.3.26-1 | With the commits |
|---|---|---|
| One device: A attaches it at once, and B asks first. Add C to the row and save. | One row for both qubes. After saving, B also attaches at once. | Two rows. B still asks first. |
| `loop0` of two backend qubes, one rule each. Add a qube to the row and save. | One row. After saving, the rule of B points at the `loop0` of the other backend qube. | Two rows. The other rule is untouched. |
| Untick "Read-only" on a rule and save. | The option stays set. | The option is removed. |
| A rule made with `--ro`, opened for editing. | "Read-only" is shown unticked. | Shown ticked, and the rule is still read-only after an edit. |
| Two devices with the same device id. | Only one is in the device list. Editing the rule of the other fails: OK does nothing and an error is printed. | Both are listed and the edit is saved. |
| Double-click a rule for dom0, whose Edit button is disabled. | The edit dialog opens. | Nothing opens. |
| Remove a rule, add a new one for the same device and qube, save. | "Could not save changes": the device is "already assigned to" A. | Saved. |

"Attaches at once" is the mode `auto-attach`, and "asks first" is `ask-to-attach`. In the read-only rows, the option that stays set on the official package is `read-only=True`. The `--ro` rule was made with `qvm-device block assign --ro` and is stored as `read-only=yes`. On the official package, editing the rule of the second device prints an `AttributeError`.

The first case on the official package (`logs/1-official.log`):

```text
$ asg.py show    # before the GUI run
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=ask-to-attach  options=-
      row: '(e2e-u14-back:loop0) Block_Storage: hosted by e2e-u14-back /tmp/d1.img will attach automatically to e2e-u14-a, e2e-u14-b'
$ asg.py show    # after the GUI run
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-c      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
```

The same steps with the commits (`logs/2-with-the-commits.log`):

```text
      row: '(e2e-u14-back:loop0) Block_Storage: hosted by e2e-u14-back /tmp/d1.img will attach automatically to e2e-u14-a'
      row: '(e2e-u14-back:loop0) Block_Storage: hosted by e2e-u14-back /tmp/d1.img will ask to be attached to e2e-u14-b'
$ asg.py show    # after the GUI run
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=ask-to-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=ask-to-attach  options=-
  e2e-u14-c      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
```

Official package, the page as loaded and after saving:

![Official: one row lists both qubes as attach automatically](shots/1-official-mode-loaded.png)

![Official after saving: all three qubes are attach automatically](shots/1-official-mode-saved.png)

With the commits, after saving:

![With the commits after saving: two rows, and the ask rule is unchanged](shots/2-commits-mode-saved.png)

The device list of the "new rule" dialog when two backend qubes each have a `loop0`. The official package lists three block devices (`/tmp/d1.img` of backend qube 1 is missing), and the test build lists all four:

![Official: one of the two loop0 devices is missing from the list](shots/1-official-device-list.png)

![With the commits: both loop0 devices are listed](shots/2-commits-device-list.png)

## The commits

The commits in `patches/` fix the cases above. They are made on upstream `main` (364dc8a9) and the same changes are in the test build on `v4.3.26`.

1. `0001` adds the backend qube and the mode to the key that groups assignments into rows.
2. `0002` removes `read-only` before the ticked options are set again, and reads the three boolean options the way qubesd does (`true`, `yes`, `1`, `on`). Without the second part, a `--ro` rule appears unticked, so any edit would drop the option and make the device writable. `logs/earlier-patch-read-only.log` shows this with the earlier audit patch. With `0002` the stored value changes from `yes` to `True` on the first edit. Both mean read-only.
3. `0003` keeps every device in the list when two share a device id.
4. `0004` makes row activation follow the same rule as the Edit button.
5. `0005` removes deleted rules before saving the others.

## Checks

Adding, editing and removing a rule gives the same result before and after (the last scenario in the logs).

The upstream unit tests pass: 355 on `main` and 356 with the whole series, which adds one test for another record (`logs/unit-tests.log`). On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container. The `release4.3` branch head has the test updates for them. `black` 26.5.1 and `pylint` with the repository's settings report nothing on the changed files. The unit tests ran on trees that contain all eleven commits of this check. The five regression tests written for these cases during the audit (`scripts/test_device_rules.py`) fail on `main` and pass with the commits.

The fix prepared for [qubes-issues#10896](https://github.com/QubesOS/qubes-issues/issues/10896) ([record](../QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/README.md)) touches the same file. It applies before or after these commits without conflicts, both orders give the same tree, and the 37 device-assignment tests pass on it (`logs/unit-tests.log`).

## How it was tested

- Qubes OS 4.3.2 running nested under QEMU/KVM: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. KSM is on at the outer host, and nothing here depends on timing or memory accounting.
- The official package is the signed `qubes-desktop-linux-manager-4.3.26-1.fc41`. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none.
- The test build is `qubes-desktop-linux-manager-4.3.26-1.0.u14all.fc41`: tag `v4.3.26` (04cf4265) plus eleven commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/packages.log`). The eleven are the five in `patches/` here and those of three other records for this package: [devices widget](../QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md), [values after Apply](../QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md) and [memory key, update proxy, close](../QubesOS__qubes-desktop-linux-manager__global-config-qmemman-proxy-close/README.md). They change different functions.
- The official packages were restored, and `rpm -V` reports no differences.

Global Config ran in a real XFCE session on dom0's display against the real qubesd. A script (`scripts/t01.py`) created the tool's own application object in that session and pressed its buttons through GTK, so there was no pointer or keyboard input. Error and question dialogs were written to the log and answered by the script. The screenshots are full-screen captures of the lab display, taken from the host.

## Not covered

- USB devices and the microphone. The lab has no USB controller, and rules for block, mic and USB devices go through the same code.
- Pointer and keyboard input.
- `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53 from `current`).
- `main` was not run live.

## Files

- `logs/1-official.log`, `logs/2-with-the-commits.log`, `logs/3-official-again.log`: all eight scenarios on the official package, with the commits, and on the official package again
- `logs/earlier-patch-read-only.log`: the `--ro` rule losing its option with the earlier patch
- `logs/packages.log`, `logs/unit-tests.log`
- `patches/`: the five commits
- `scripts/`: the driver, its wrapper and the helper that lists assignments
- `shots/`: the five screenshots above

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
