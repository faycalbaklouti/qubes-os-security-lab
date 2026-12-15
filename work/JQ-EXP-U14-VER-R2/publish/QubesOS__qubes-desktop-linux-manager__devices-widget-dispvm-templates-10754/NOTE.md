# Devices widget: qubes-issues#10754 is already fixed in 4.3.25, and two small event-handling bugs remain

The devices widget's "Attach to new disposable qube" list keeps working for new disposable templates in the current package (4.3.26). The user report [qubes-issues#10754](https://github.com/QubesOS/qubes-issues/issues/10754) (4.3.24) describes two symptoms that do happen with 4.3.24: a new template drops out of the list once it has been started and shut down, and a removed template stays listed. Both were fixed by commit `d1d371d` ("Attach to new disposable: omit template on deletion, not shutdown", QubesOS/qubes-desktop-linux-manager#293, first released in 4.3.25). A template that never shows up could not be reproduced on either version.

Two smaller bugs are still in 4.3.26 and on `main`. They were found by reading the code and no user has reported them, so they stay in this tracker, as marmarek asked on qubes-devel for problems that only code analysis found. Neither has a security impact.

## The two remaining bugs

1. When `qvm-remove` of a disposable template is refused (for example because another qube uses it as `default_dispvm`), the widget drops the template from "Attach to new disposable qube" anyway, until the widget is restarted. The widget listens for `domain-pre-delete`, which qubesd sends before it checks whether the qube may be removed.
2. The handler for the `internal` feature has its test the wrong way round: setting `internal` on a running qube leaves it offered as an attach target, and removing the feature from a qube that was internal when the widget started doesn't make it a target, because the delete event carries no value and the handler returns early. In normal use this has little effect: preloaded disposables are the main users of `internal`, and a used preloaded disposable is offered anyway, because the widget also reacts to the qube being unpaused.

## How to see it

On Qubes OS 4.3.2 with `qubes-desktop-linux-manager-4.3.26-1`, for the first bug:

```
qvm-create --class AppVM --template fedora-44-xfce --label red dvm-test
qvm-prefs dvm-test template_for_dispvms True
qvm-prefs work default_dispvm dvm-test
qvm-remove -f dvm-test        # refused: "Domain is in use"
```

Open the devices widget, hover a device: `dvm-test` is no longer offered under "Attach to new disposable qube", although it still exists. Reset `work`'s `default_dispvm` and remove `dvm-test` afterwards.

## Still in current code

`QubesOS/qubes-desktop-linux-manager` `main` at `364dc8a94d3d` (14 Dec 2026), the same in 4.3.26:

| Problem | Where |
|---|---|
| The widget forgets a qube on `domain-pre-delete` | `qui/devices/device_widget.py:155` |
| Inverted test and early return in the `internal` handler | `device_widget.py:554-572` (`update_internal_feature()`, lines 557 and 560) |

## Fix

Two commits on `main`, in the proof folder's `patches/`: listen for `domain-delete` instead of `domain-pre-delete` (the handler only needs the name), and hide the qube when `internal` is set, show it again when the feature is cleared or removed.

## Test results

Three runs in a nested Qubes OS 4.3.2 lab, in this order: the official `qubes-desktop-linux-manager-4.3.26-1`, a build of the same version with the commits, and the official package again (KSM was on at the outer host; nothing here depends on it). The widget's own class ran in the real XFCE session with a live events connection to qubesd, and for the screenshots the real panel widget was restarted on the installed package and its menu opened with real pointer input.

| Case | Official 4.3.26-1 | With the commits | Official again |
|---|---|---|---|
| refused `qvm-remove` of a disposable template | template no longer offered | still offered | as in the first run |
| `qvm-features <running qube> internal 1` | still offered as a target | hidden | as in the first run |
| qube internal at widget start; `qvm-features --unset <qube> internal` | still hidden | offered | as in the first run |

Creating, cloning and removing disposable templates, and using a preloaded disposable, give the same results with the commits as on the official package. Unit tests: 355 passed on `main`, 356 with the whole series of eleven commits (one test belongs to another record).

The report's steps for #10754 on the official 4.3.24 and 4.3.26 packages:

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, tick "Disposable template" in its Qube Settings, OK | listed | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |

The report's steps were run twice, on 13 and 14 Dec 2026 in two different nested labs, with the same results; the widget received `property-set:template_for_dispvms` from qubesd every time and listed the template at once.

## Claims checked and not confirmed

Recorded so they aren't reported again: "the widget needs a `domain-add` handler" (it doesn't; qubesd sends `property-set:template_for_dispvms` for created and cloned templates, and they are listed); "`qubes-device-agent` must return `@dispvm:<name>`" (it must not; qubesd sends plain qube names as targets, and the proposed change would make a running disposable impossible to choose); "two devices with the same description compare equal" (true, but the widget keeps devices in a dictionary keyed by their full id, so nothing goes wrong).

Full record with logs, screenshots, scripts and patches: [README.md](README.md)
