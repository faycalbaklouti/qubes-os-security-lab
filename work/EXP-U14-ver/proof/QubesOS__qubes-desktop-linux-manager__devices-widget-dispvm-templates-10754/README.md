# Devices widget: a check of qubes-issues#10754 and two small bugs in its event handling

[qubes-issues#10754](https://github.com/QubesOS/qubes-issues/issues/10754) says that a newly created disposable template doesn't show up in the devices widget under "Attach to new disposable qube". With the current package (4.3.26) that doesn't happen: the template is listed as soon as it becomes a disposable template. With 4.3.24, the version named in the report, two of the described symptoms do happen. Both are gone since commit `d1d371d` ("Attach to new disposable: omit template on deletion, not shutdown"), first tagged in 4.3.25.

Two smaller bugs are still in 4.3.26 and are shown below with a fix. No user has reported them, so they stay in this tracker and were not sent upstream. Neither has a security impact.

## The report, on 4.3.24 and 4.3.26

Both columns use the official packages.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| `qvm-create` a qube, then `qvm-prefs <qube> template_for_dispvms True` | listed | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |
| `qvm-clone default-dvm <new>` | not run | listed |

The second row is [qubes-issues#10618](https://github.com/QubesOS/qubes-issues/issues/10618). A template that never shows up could not be reproduced on either version.

The first three rows in the real tray menu, opened with real pointer input. Two templates were created, `e2e-u14-dvm3` and `e2e-u14-dvm4`. Then `e2e-u14-dvm3` was started and shut down, and `e2e-u14-dvm4` was removed (`logs/tray10754-4.3.24.log`, `logs/tray10754-4.3.26.log`).

4.3.24 afterwards: the removed `e2e-u14-dvm4` is still offered, and `e2e-u14-dvm3`, which exists, is not.

![4.3.24: the removed template is listed, the existing one is missing](shots/tray10754-4.3.24-2-after-start-shutdown-and-removal.png)

4.3.26 afterwards: `e2e-u14-dvm3` is offered and `e2e-u14-dvm4` is gone.

![4.3.26: the existing template is listed, the removed one is gone](shots/tray10754-4.3.26-2-after-start-shutdown-and-removal.png)

Before those two steps both versions list both templates (`shots/tray10754-4.3.24-1-two-new-templates.png`, `shots/tray10754-4.3.26-1-two-new-templates.png`).

The rows were also checked without the menu. The widget's class was started in the user's session the same way `qui-devices` starts it, with a live events connection to qubesd, and the lists that the menu is built from were printed after each command.

4.3.24 (`logs/official-4.3.24.log`):

```
  $ qvm-shutdown --wait e2e-u14-dvm3    [exit 0]
  widget state after starting it once and shutting it down:
      e2e-u14-dvm3: in templates=False in targets=False
  $ qvm-remove -f e2e-u14-dvm4    [exit 0]
  widget state after removing the second template:
      e2e-u14-dvm4: in templates=True in targets=False
```

4.3.26 (`logs/before-4.3.26.log`):

```
  widget state after starting it once and shutting it down:
      e2e-u14-dvm3: in templates=True in targets=False
  widget state after removing the second template:
      e2e-u14-dvm4: in templates=False in targets=False
```

## Two bugs that are still in 4.3.26

"With the fix" is a test build of 4.3.26 that contains the two commits in `patches/`.

| Case | Stock 4.3.26 | With the fix |
|---|---|---|
| `qvm-remove` of a disposable template is refused because another qube uses it as `default_dispvm`. | The template is no longer offered, until the widget is restarted. | It is still offered. |
| `qvm-features <running qube> internal 1` | The qube is still offered as a target. | It is hidden. |
| The qube was internal when the widget started; `qvm-features --unset <qube> internal` | Still hidden. | Offered. |

The first case in the real tray menu, again with real pointer input. Stock, before the removal attempt and after it was refused:

![Stock, before: default-dvm and e2e-u14-dvm1 are offered](shots/tray-before-1-before-removal.png)

![Stock, after the refused removal: e2e-u14-dvm1 is missing although it still exists](shots/tray-before-2-after-refused-removal.png)

With the fix, after the refused removal (`e2e-u14-dvm2` is a second test template that existed during that run):

![With the fix: e2e-u14-dvm1 is still offered](shots/tray-after-2-after-refused-removal.png)

Stock (`logs/before-4.3.26.log`):

```
  $ qvm-remove -f e2e-u14-dvm1    [exit 1]
      qvm-remove: error: Domain is in use: 'e2e-u14-dvm1';  see 'journalctl -u qubesd -e' in dom0 for details
  widget state after the refused removal:
      e2e-u14-dvm1: in templates=False in targets=False
```

With the fix (`logs/after-fix.log`):

```
  widget state after the refused removal:
      e2e-u14-dvm1: in templates=True in targets=False
```

The cause of the first bug: the widget drops a qube on `domain-pre-delete`, which qubesd sends before it checks whether the qube may be removed. `0001` listens for `domain-delete` instead. The cause of the second: the handler for the `internal` feature has its test the wrong way round, and it returns early when the feature is removed, because that event carries no value. `0002` fixes both. The commits are made on upstream `main` (`364dc8a9`) and apply unchanged to `v4.3.26` and to the `release4.3` branch.

The second bug has little effect in normal use. Preloaded disposables are the main users of the `internal` feature. A preloaded disposable that gets used is offered as a target on stock too, because the widget also reacts to the qube being unpaused (`preload` scenario in both logs).

## Claims that were checked and not confirmed

These came up during the audit and are recorded here so they aren't reported again.

"The widget needs a `domain-add` handler, otherwise created or cloned templates never appear." They appear (tables above). qubesd sends `property-set:template_for_dispvms` for both.

"`qubes-device-agent` must return `@dispvm:<name>` for a disposable." It must not. qubesd sends plain qube names as the possible targets and uses `@dispvm:` only as a key for the icon. With the change that was proposed, a running disposable can no longer be chosen in the prompt. This was checked with the installed module and a request shaped like the one qubesd sends (`logs/device-agent-check.log`), not with a live prompt.

"Two devices with the same description compare equal." True, but no wrong behaviour follows from it: the widget keeps devices in a dictionary keyed by their full id.

An earlier patch for the `internal` feature only turned the test around and kept the early return. With it, removing the feature is still ignored (`logs/earlier-patch.log`).

## Checks

Creating, cloning and removing disposable templates, and using a preloaded disposable, give the same results with the fix as on stock.

The upstream unit tests pass with and without the commits: 355 on `main`, 301 on the `release4.3` branch (`logs/unit-tests.log`). On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container; the branch head has the test updates for them. `black` 24.4.2 and `pylint` with the repository's settings report nothing on the changed files. Upstream formats with black 26.5.1, which was not run. The unit tests ran on trees that contain all eleven commits.

## How it was tested

Qubes OS 4.3.2 in a nested lab (QEMU/KVM, KSM on at the outer host): Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. Stock is the official signed `qubes-desktop-linux-manager-4.3.26-1.fc41` package. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none. The fix build is `qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41`: tag `v4.3.26` (`04cf4265`) plus eleven commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/install.log`). The eleven are the ones in `patches/` here and those of two other records for this package, [device assignment rules](../QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged/README.md) and [memory and update settings](../QubesOS__qubes-desktop-linux-manager__global-config-memory-update-values/README.md). They change different functions. The official packages were put back afterwards and `rpm -V` reports no differences. The 4.3.24 column uses the official signed `qubes-desktop-linux-manager-4.3.24-1.fc41` package.

For the tables, a script (`scripts/t03.py`) created the widget's own class in a real XFCE session on dom0's display, with a live events connection to qubesd and under its own application id. It then ran the commands shown and printed the widget's lists. For the screenshots, the real widget in the panel was restarted so that it ran the installed package, and its menu was opened with real pointer input (`xdotool`, every event is in `logs/tray-events.log` and `logs/tray10754-events.log`). The screenshots are full-screen captures of the lab display, taken from the host. The tray menu run for the report's steps used a second lab of the same kind (`logs/tray10754-setup.log`).

## Not covered

Creating the disposable template through the Qube Settings window, as in the report. The CLI commands set the same property through the same Admin API call. Version 4.3.25 itself, which is no longer in the package repository. The application menu symptom mentioned in the report. USB devices: the lab has no USB controller, block devices from a test qube were used. `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53).

## Files

- `logs/tray10754-4.3.24.log`, `logs/tray10754-4.3.26.log`, `logs/tray10754-events.log`, `logs/tray10754-setup.log`: the report's steps in the real tray menu
- `logs/official-4.3.24.log`: the report's steps on the official 4.3.24 package, widget class
- `logs/before-4.3.26.log`, `logs/after-fix.log`: all scenarios on stock 4.3.26 and with the fix
- `logs/tray-before.log`, `logs/tray-after.log`, `logs/tray-events.log`: the tray menu runs
- `logs/device-agent-check.log`, `logs/earlier-patch.log`: the claims that were not confirmed
- `logs/install.log`, `logs/unit-tests.log`
- `patches/`: the two commits
- `scripts/`: the drivers and wrappers
- `shots/`: eight tray menu screenshots (four for the report's steps, four for the refused removal)
