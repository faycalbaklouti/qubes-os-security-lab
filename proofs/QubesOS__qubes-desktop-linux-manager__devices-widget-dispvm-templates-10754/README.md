# Devices widget: a check of qubes-issues#10754 and two small bugs in its event handling

[qubes-issues#10754](https://github.com/QubesOS/qubes-issues/issues/10754) says that a newly created disposable template doesn't show up in the devices widget under "Attach to new disposable qube". With the current package (4.3.26) that doesn't happen: the template is listed as soon as it becomes a disposable template, also when that is done in the Qube Settings window as the report describes. With 4.3.24, the version named in the report, two of the described symptoms do happen. Both are gone since commit `d1d371d` ("Attach to new disposable: omit template on deletion, not shutdown"), first tagged in 4.3.25.

Two smaller bugs are still in 4.3.26 and are shown below with a fix. No user has reported them, so they stay in this tracker and were not sent upstream. Neither has a security impact.

The result of this check was posted on the issue as [a comment](https://github.com/QubesOS/qubes-issues/issues/10754#issuecomment-7690929767) on 14 December 2026. The issue was open on 18 December 2026. The throwaway qubes of the check appear in the logs and screenshots under lab names that end in `dvm1` to `dvm5`, and this page calls them by those endings.

## The report, on 4.3.24 and 4.3.26

Both columns use the official packages.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, then tick "Disposable template" in its Qube Settings and press OK | listed | listed |
| Create a qube, then make it a disposable template with `qvm-prefs` | listed | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |
| `qvm-clone default-dvm <new>` | not run | listed |

The `qvm-prefs` row ran `qvm-prefs <qube> template_for_dispvms True`. The third row is [qubes-issues#10618](https://github.com/QubesOS/qubes-issues/issues/10618). A template that never shows up could not be reproduced on either version.

The first row in the real tray menu of 4.3.26, opened with real pointer input. `dvm5` was created and is not yet a disposable template:

![4.3.26, before: the new qube is not offered](shots/settings-window-4.3.26-before.png)

After "Disposable template" was ticked in its Qube Settings window and OK was pressed (`logs/tray-menu-settings-window-4.3.26.log`):

![4.3.26, after the Settings step: dvm5 is offered](shots/settings-window-4.3.26-after.png)

The same step on 4.3.24 also lists the new template (`shots/settings-window-4.3.24-after.png`, `logs/tray-menu-settings-window-4.3.24.log`).

Rows three and four in the real tray menu. Two templates were created, `dvm3` and `dvm4`. Then `dvm3` was started and shut down, and `dvm4` was removed (`logs/tray-menu-4.3.24.log`, `logs/tray-menu-4.3.26.log`).

4.3.24 afterwards: the removed `dvm4` is still offered, and `dvm3`, which exists, is not.

![4.3.24: the removed template is listed, the existing one is missing](shots/report-4.3.24-2-after-start-shutdown-and-removal.png)

4.3.26 afterwards: `dvm3` is offered and `dvm4` is gone.

![4.3.26: the existing template is listed, the removed one is gone](shots/report-4.3.26-2-after-start-shutdown-and-removal.png)

Before those two steps both versions list both templates (`shots/report-4.3.24-1-two-new-templates.png`, `shots/report-4.3.26-1-two-new-templates.png`).

The check without the menu started the widget class as `qui-devices` does, in the user session with a live events connection to qubesd. The widget's menu lists were printed after each command.

4.3.24 (`logs/report-steps-4.3.24.log`):

```text
  widget state after 'Disposable template' was ticked in Qube Settings and OK pressed:
      e2e-u14-dvm5: in templates=True in targets=False
  $ qvm-shutdown --wait e2e-u14-dvm3    [exit 0]
  widget state after starting it once and shutting it down:
      e2e-u14-dvm3: in templates=False in targets=False
  $ qvm-remove -f e2e-u14-dvm4    [exit 0]
  widget state after removing the second template:
      e2e-u14-dvm4: in templates=True in targets=False
```

4.3.26 (`logs/report-steps-4.3.26.log`):

```text
  widget state after 'Disposable template' was ticked in Qube Settings and OK pressed:
      e2e-u14-dvm5: in templates=True in targets=False
  widget state after starting it once and shutting it down:
      e2e-u14-dvm3: in templates=True in targets=False
  widget state after removing the second template:
      e2e-u14-dvm4: in templates=False in targets=False
```

qubesd sends the event the widget listens for in both ways of making the template:

```text
      qubesd events received since last check: ["property-set:template_for_dispvms subject=e2e-u14-dvm5 {'name': 'template_for_dispvms', 'newvalue': 'True', 'oldvalue': 'False'}"]
```

## Rerun on 14 Dec 2026

Repeating the report's steps on 14 Dec 2026 gave the same results on another Qubes OS 4.3.2 system nested under KVM from the same image. It used the official packages, and `rpm -V` was clean before and after. KSM was on at the outer host, and nothing here is a timing or memory figure.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, tick "Disposable template" in its Qube Settings, OK | listed | listed |
| `qvm-clone default-dvm <new>` | not run | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |

![4.3.24, 14 Dec: the removed dvm4 is still offered and dvm3 is missing](shots/rerun-4.3.24-after-start-shutdown-and-removal.png)

![4.3.26, 14 Dec: dvm3 is offered and dvm4 is gone](shots/rerun-4.3.26-after-start-shutdown-and-removal.png)

`dvm1` and `dvm2` in these menus are disposable templates made by earlier steps of the same run. The menu after the Settings-window step is in `shots/rerun-4.3.24-after-settings-window.png` and `shots/rerun-4.3.26-after-settings-window.png`. Logs: `logs/rerun-2026-12-14/` (the widget's lists after each step, the tray menu runs with every pointer event, and the package state with the swap lines).

## Two bugs that are still in 4.3.26

"With the commits" is a test build of 4.3.26 that contains the two commits in `patches/`. A second run of the official package after the test builds matched the first (`logs/3-official-again.log`).

| Case | Official 4.3.26-1 | With the commits |
|---|---|---|
| `qvm-remove` of a disposable template is refused, because another qube still uses it. | The template is no longer offered, until the widget is restarted. | It is still offered. |
| `qvm-features <running qube> internal 1` | The qube is still offered as a target. | It is hidden. |
| The qube was internal when the widget started; `qvm-features --unset <qube> internal` | Still hidden. | Offered. |

In the first case, the other qube uses the template as its `default_dispvm`. The first case in the real tray menu, again with real pointer input. Official package, before the removal attempt and after it was refused:

![Official, before: default-dvm and dvm1 are offered](shots/refused-removal-official-1-before.png)

![Official, after the refused removal: dvm1 is missing although it still exists](shots/refused-removal-official-2-after.png)

With the commits, after the refused removal:

![With the commits: dvm1 is still offered](shots/refused-removal-commits-2-after.png)

Official package (`logs/1-official.log`):

```text
  $ qvm-remove -f e2e-u14-dvm1    [exit 1]
      qvm-remove: error: Domain is in use: 'e2e-u14-dvm1';  see 'journalctl -u qubesd -e' in dom0 for details
  widget state after the refused removal:
      e2e-u14-dvm1: in templates=False in targets=False
```

With the commits (`logs/2-with-the-commits.log`):

```text
  widget state after the refused removal:
      e2e-u14-dvm1: in templates=True in targets=False
```

The cause of the first bug: the widget drops a qube on `domain-pre-delete`, which qubesd sends before it checks whether the qube may be removed. `0001` listens for `domain-delete` instead. The cause of the second: the handler for the `internal` feature has its test the wrong way round, and it returns early when the feature is removed, because that event carries no value. `0002` fixes both. The commits are made on upstream `main` (364dc8a9) and the same changes are in the test build on `v4.3.26`.

The second bug has little effect in normal use. Preloaded disposables are the main users of the `internal` feature. A preloaded disposable that gets used is offered as a target on the official package too, because the widget also reacts to the qube being unpaused (`preload` scenario in the logs).

## Claims that were checked and not confirmed

These came up during the audit and are recorded here so they aren't reported again.

"The widget needs a `domain-add` handler, otherwise created or cloned templates never appear." They appear (tables above). qubesd sends `property-set:template_for_dispvms` for both.

"`qubes-device-agent` must return `@dispvm:<name>` for a disposable." It must not. qubesd sends plain qube names as the possible targets and uses `@dispvm:` only as a key for the icon. With the change that was proposed, a running disposable can no longer be chosen in the prompt. This was checked with the installed module and a request shaped like the one qubesd sends (`logs/device-agent-check.log`), not with a live prompt:

```text
  entry 'Disposable VM: e2e-u14-disp': returns '@dispvm:e2e-u14-disp'; accepted by the window: False; accepted by qubesd (name in targets): False
```

"Two devices with the same description compare equal." True, but no wrong behaviour follows from it: the widget keeps devices in a dictionary keyed by their full id.

An earlier patch for the `internal` feature only turned the test around and kept the early return. With it, removing the feature is still ignored (`logs/earlier-patch.log`).

## Checks

Creating, cloning and removing disposable templates, and using a preloaded disposable, give the same results with the commits as on the official package.

The upstream unit tests pass: 355 on `main` and 356 with the whole series, which adds one test for another record (`logs/unit-tests.log`). On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container. The `release4.3` branch head has the test updates for them. `black` 26.5.1 and `pylint` with the repository's settings report nothing on the changed files. The unit tests ran on trees that contain all eleven commits of this check.

## How it was tested

- Qubes OS 4.3.2 running nested under QEMU/KVM: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. KSM is on at the outer host, and nothing here depends on timing or memory accounting.
- The official packages are the signed `qubes-desktop-linux-manager-4.3.26-1.fc41` and `qubes-desktop-linux-manager-4.3.24-1.fc41`. On 13 Dec 2026, 4.3.26-1 is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none.
- The test build is `qubes-desktop-linux-manager-4.3.26-1.0.u14all.fc41`: tag `v4.3.26` (04cf4265) plus eleven commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/packages.log`). The eleven are the two in `patches/` here and those of three other records for this package: [device assignment rules](../QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged/README.md), [values after Apply](../QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md) and [memory key, update proxy, close](../QubesOS__qubes-desktop-linux-manager__global-config-qmemman-proxy-close/README.md). They change different functions.
- The official packages were restored, and `rpm -V` reports no differences.

For the tables, a script (`scripts/t03.py`) created the widget's own class in a real XFCE session on dom0's display, with a live events connection to qubesd and under its own application id. It then ran the commands shown and printed the widget's lists. The Qube Settings step was done by a second script (`scripts/t05.py`) that opened the installed settings window in the same session, ticked "Disposable template" and pressed OK through Qt. For the screenshots, the real widget in the panel was restarted so that it ran the installed package, and its menu was opened with real pointer input (`xdotool`, every event is in `logs/tray-events.log`). The screenshots are full-screen captures of the lab display, taken from the host.

## Not covered

- Creating the qube itself through the "Create new qube" window. `qvm-create` makes the same Admin API call.
- Version 4.3.25 itself, which is no longer in the package repository.
- The application menu symptom mentioned in the report.
- USB devices. The lab has no USB controller, so block devices from a test qube were used.
- `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53 from `current`).
- `main` was not run live.

## Files

- `logs/report-steps-4.3.24.log`, `logs/report-steps-4.3.26.log`: the report's steps on both official packages, widget class
- `logs/tray-menu-4.3.24.log`, `logs/tray-menu-4.3.26.log`, `logs/tray-menu-settings-window-4.3.24.log`, `logs/tray-menu-settings-window-4.3.26.log`, `logs/tray-events.log`: the report's steps in the real tray menu
- `logs/1-official.log`, `logs/2-with-the-commits.log`, `logs/3-official-again.log`: all scenarios on the official 4.3.26, with the commits, and the four that matter on the official package again
- `logs/tray-refused-removal-*.log`: the tray menu runs for the refused removal
- `logs/device-agent-check.log`, `logs/earlier-patch.log`: the claims that were not confirmed
- `logs/packages.log`, `logs/unit-tests.log`
- `patches/`: the two commits
- `scripts/`: the drivers and wrappers
- `logs/rerun-2026-12-14/`: the report's steps run again on 14 Dec 2026, on 4.3.24 and 4.3.26
- `shots/`: fourteen tray menu screenshots, four of them (`rerun-*`) from the 14 Dec rerun

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
