# Global Config: device assignment rules get merged into one row

In Global Config, under Device Assignments, an "attach automatically" rule and an "ask to attach" rule for the same device are shown as one "will attach automatically" row. Editing that row and saving rewrites the ask rule as attach automatically. Rules for devices that have the same port and device id in two backend qubes are merged the same way. Five smaller problems on the same page are listed below.

No user has reported this, so it stays in this tracker and was not sent upstream. No security impact was demonstrated: every case needs the dom0 user to edit and save a rule in Global Config.

## Before and after

Stock is `qubes-desktop-linux-manager-4.3.26-1.fc41`. "With the fix" is a test build of the same version that contains the five commits in `patches/`. The devices are loop devices in a test qube (`e2e-u14-back`), the rules were created with `qvm-device block assign`, and the result was read back from qubesd after each run.

| Case | Stock 4.3.26 | With the fix |
|---|---|---|
| One device, attach automatically for `e2e-u14-a` and ask for `e2e-u14-b`. Add `e2e-u14-c` to the row and save. | One row for both qubes. After saving, `e2e-u14-b` is `auto-attach`. | Two rows. `e2e-u14-b` stays `ask-to-attach`. |
| `loop0` of two backend qubes, one rule each. Add a qube to the row and save. | One row. After saving, the rule of `e2e-u14-b` points at the `loop0` of the other backend qube. | Two rows. The other rule is untouched. |
| Untick "Read-only" on a rule and save. | `read-only=True` stays set. | The option is removed. |
| A rule made with `qvm-device block assign --ro` (stored as `read-only=yes`), opened for editing. | "Read-only" is shown unticked. | Shown ticked, and the rule is still read-only after an edit. |
| Two devices with the same device id. | Only one is in the device list. Editing the rule of the other fails: OK does nothing and an `AttributeError` is printed. | Both are listed and the edit is saved. |
| Double-click a rule for dom0, whose Edit button is disabled. | The edit dialog opens. | Nothing opens. |
| Remove a rule, add a new one for the same device and qube, save. | "Could not save changes", device "already assigned to e2e-u14-a". | Saved. |

The first case on stock (`logs/before-4.3.26.log`):

```
$ asg.py show    # before the GUI run
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=ask-to-attach  options=-
      row: '(e2e-u14-back:loop0) Block_Storage: hosted by e2e-u14-back /tmp/d1.img will attach automatically to e2e-u14-a, e2e-u14-b'
$ asg.py show    # after the GUI run
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-c      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
```

The same steps with the fix (`logs/after-fix.log`):

```
      row: '(e2e-u14-back:loop0) Block_Storage: hosted by e2e-u14-back /tmp/d1.img will attach automatically to e2e-u14-a'
      row: '(e2e-u14-back:loop0) Block_Storage: hosted by e2e-u14-back /tmp/d1.img will ask to be attached to e2e-u14-b'
$ asg.py show    # after the GUI run
  e2e-u14-a      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
  e2e-u14-b      block e2e-u14-back:loop0::0  mode=ask-to-attach  options=-
  e2e-u14-c      block e2e-u14-back:loop0::0  mode=auto-attach  options=-
```

Stock, the page as loaded and after saving:

![Stock: one row lists both qubes as attach automatically](shots/before-mode-1-loaded.png)

![Stock after saving: all three qubes are attach automatically](shots/before-mode-3-saved.png)

With the fix, as loaded and after saving:

![With the fix: two rows, one per kind of rule](shots/after-mode-1-loaded.png)

![With the fix after saving: the ask rule is unchanged](shots/after-mode-3-saved.png)

The device list of the "new rule" dialog when two backend qubes each have a `loop0`. Stock lists three block devices (`/tmp/d1.img` of `e2e-u14-back` is missing), the fix build lists all four:

![Stock: one of the two loop0 devices is missing from the list](shots/before-dupid-1-device-dropdown.png)

![With the fix: both loop0 devices are listed](shots/after-dupid-1-device-dropdown.png)

## The commits

Each commit in `patches/` fixes one row of the table. They are made on upstream `main` (`364dc8a9`) and apply unchanged to `v4.3.26` and to the `release4.3` branch.

1. `0001` adds the backend qube and the mode to the key that groups assignments into rows.
2. `0002` removes `read-only` before the ticked options are set again, and reads the three boolean options the way qubesd does (`true`, `yes`, `1`, `on`). Without the second part the first one is harmful: a rule made with `--ro` is shown unticked, so any edit would drop the option and make the device writable. `logs/earlier-patch-read-only.log` shows exactly that with an earlier version of this change.
3. `0003` keeps every device in the list when two share a device id.
4. `0004` makes row activation follow the same rule as the Edit button.
5. `0005` removes deleted rules before saving the others.

## Checks

Adding, editing and removing a rule gives the same result before and after (the last scenario in both logs).

The upstream unit tests pass with and without the commits: 355 on `main`, 301 on the `release4.3` branch (`logs/unit-tests.log`). On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container; the branch head has the test updates for them. `black` 24.4.2 and `pylint` with the repository's settings report nothing on the changed files. Upstream formats with black 26.5.1, which was not run. The unit tests ran on trees that contain all eleven commits. The five regression tests written for these cases during the audit (`scripts/test_device_rules.py`) fail on `main` and pass with the commits.

The fix prepared for [qubes-issues#10896](https://github.com/QubesOS/qubes-issues/issues/10896) ([record](../QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/README.md)) touches the same file. It applies before or after these commits without conflicts, and the 37 device-assignment tests pass on the combined tree.

## How it was tested

Qubes OS 4.3.2 in a nested lab (QEMU/KVM, KSM on at the outer host): Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. Stock is the official signed `qubes-desktop-linux-manager-4.3.26-1.fc41` package. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none. The fix build is `qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41`: tag `v4.3.26` (`04cf4265`) plus eleven commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/install.log`). The eleven are the ones in `patches/` here and those of two other records for this package, [devices widget](../QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md) and [memory and update settings](../QubesOS__qubes-desktop-linux-manager__global-config-memory-update-values/README.md). They change different functions. The official packages were put back afterwards and `rpm -V` reports no differences.

Global Config ran in a real XFCE session on dom0's display against the real qubesd. A script (`scripts/t01.py`) created the tool's own application object in that session and pressed its buttons through GTK, so there was no pointer or keyboard input. Error and question dialogs were written to the log and answered by the script. The screenshots are full-screen captures of the lab display, taken from the host.

## Not covered

USB devices and the microphone: the lab has no USB controller, and rules for block, mic and USB devices go through the same code. Mouse and keyboard input. `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53).

## Files

- `logs/before-4.3.26.log`, `logs/after-fix.log`: all eight scenarios on stock and with the fix
- `logs/earlier-patch-read-only.log`: the `--ro` rule losing its option with an earlier version of the read-only change
- `logs/install.log`, `logs/unit-tests.log`
- `patches/`: the five commits
- `scripts/`: the driver, its wrapper and the helper that lists assignments
- `shots/`: the six screenshots above
