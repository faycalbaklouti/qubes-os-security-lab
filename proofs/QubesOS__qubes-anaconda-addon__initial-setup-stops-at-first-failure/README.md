# Initial setup stops when one system qube fails to start, and skips the steps after it

Initial setup stopped when the USB qube failed to start on the Qubes OS R4.4 development version. It never reached its last step, which sets the default disposable template. An earlier Qubes OS 4.3.2 install stopped the same way when its firewall qube failed to start.

This is not a security issue: no attacker is involved, and what goes missing is a default, not a restriction. We rate it `bug:low`. It stays in this tracker, because two searches of qubes-issues on 14 December found no user report of it ([the searches](user-report-search.txt)). Qubes OS 4.3.2 ships the same package version.

## What was seen

The R4.4 development version was installed with a USB qube and the Whonix qubes selected ([the choices](kickstart-addon-section.txt)). On first boot, initial setup stopped in its networking step with an error for the command that starts the USB qube.

The lab's settings log gives the reason as a qrexec timeout of the USB qube ([line 14](../QubesOS__r4.4-devel__install-from-weekly-iso/bringup/labfix.log#L14)). So the USB qube, an HVM, had not answered within the 60 s that qrexec waits by default ([default on `main`](source-checks.log#L73-L80)). The lab raised the limit to 600 s and rebooted, and after that the USB qube ran and answered qrexec ([settings](../QubesOS__r4.4-devel__install-from-weekly-iso/bringup/labfix.log), [bring-up](../QubesOS__r4.4-devel__install-from-weekly-iso/bringup/bringup.log)). Why it answered late was not isolated. The slow start is not the bug here. The bug is what setup does after a failure.

Before that reboot, the lab set the default disposable template by hand at 10:43 UTC, with the command that the last step of setup runs ([line 14](../QubesOS__r4.4-devel__install-from-weekly-iso/bringup/labfix.log#L14)). The log does not show the setting before that step. Its default on `main` is none ([source-checks.log](source-checks.log#L81-L87)), so where the step has not run, the setting is probably empty.

## Why it happens

[source-checks.log](source-checks.log) prints the lines from `qubes-anaconda-addon` at `d19b7de`. That commit is the head of `main`, and its subject is "version 4.3.4", the version installed on the system.

1. Initial setup queues its tasks in a fixed order. The network task comes before the task that sets the default disposable template ([order](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/qubes.py#L252-L260)).
2. The network task starts the firewall qube, then the USB qube, then the Whonix-Gateway qube `sys-whonix` ([task](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L321-L349)).
3. A command that fails raises an exception. Its message holds that command and its output, and nothing about later steps ([helper](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L36-L66)).

The source shows this order and the exception, not how the task queue handles the exception. Both runs on record stopped at the failing command: this one at the USB qube, and the 4.3.2 run below at the firewall qube. By the same order, a failed start of Whonix-Gateway would skip only the last task.

The order is deliberate. Commit `035998e`, "Set default disposable template at the end", moved that step to the end in August 2026. The gap is that a failure before the end leaves the step undone, and the error message says nothing about it.

## The same stop on Qubes OS 4.3.2

An earlier record in this tracker holds the first-boot journal of a 4.3.2 install where the same task failed for another reason: the firewall qube could not start. After the failing command, that journal has no further command line ([lines 94 to 107](../QubesOS__qubes-anaconda-addon__usb-keyboard/logs/30-stock-after-firstboot.txt#L94-L107)). That install had the same package version, 4.3.4.

## Am I affected?

After an initial setup that ended with an error, run this in dom0:

```sh
qubes-prefs default_dispvm
```

If it prints nothing, check that setup had already created the disposable template:

```sh
qvm-ls default-dvm
```

If that lists `default-dvm`, set it as the default, which is the command setup would have run:

```sh
qubes-prefs default_dispvm default-dvm
```

Then run the first command again. It should print `default-dvm`. If `default-dvm` is missing, this workaround doesn't apply.

## What was not tested

- What a user sees after closing the error message, and whether setup can be finished from there.
- Real hardware. A USB controller that cannot be passed through would be a likely trigger, but that was not run.
- A fix. None was written.

## Files

- [kickstart-addon-section.txt](kickstart-addon-section.txt): the setup choices the install used.
- [user-report-search.txt](user-report-search.txt): the two searches of qubes-issues and what they returned.
- [source-checks.log](source-checks.log) and [source-checks.sh](source-checks.sh): the source lines above, and the defaults of the qrexec timeout and of the default disposable template on `main`.
- The lab settings and the bring-up logs are in the [install record](../QubesOS__r4.4-devel__install-from-weekly-iso/README.md).

The system ran in a KVM virtual machine. KSM was on at the outer host, so this run does not establish timing or memory figures.

Models used: testing by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.
