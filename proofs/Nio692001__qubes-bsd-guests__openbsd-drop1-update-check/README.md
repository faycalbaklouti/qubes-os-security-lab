# OpenBSD template, tester drop 1: the update check does not start with dom0's default settings

The update check of an OpenBSD qube does not start with the default settings of dom0, so dom0 gets no notice that the template has updates pending. The template starts the check only when a Qubes service key is `1`, and by default dom0 sets no such key. A Linux app qube treats the missing key as "on".

This is a functional gap, tagged `[bug:mid]`, and no security claim of its own. It matters here because drop 1 ships [without OpenBSD's patches](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md), and dom0 stays silent about them.

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.1-1`, with the Qubes agent 0.1.6.14 inside |
| First run | Qubes OS 4.3.2 in a KVM virtual machine. dom0 has `qubes-core-dom0-4.3.53` and `qubes-core-admin-client-4.3.36`. `check_updates_vm` is `True`. |
| Second run | Bare-metal Qubes OS 4.3.2 with the same packages. `check_updates_vm` is `True`. |

KSM was on at the KVM host in the first run, so its boot times are not representative. KSM was off on bare metal, where an OpenBSD qube booted in 26 seconds.

## How to reproduce

Make one Linux qube and one OpenBSD qube, start both, and wait a few minutes. In dom0:

```sh
qubes-prefs check_updates_vm
qubesdb-read -d linux-test /qubes-service/qubes-update-check
qubesdb-read -d obsd-test /qubes-service/qubes-update-check
qvm-run -p linux-test 'systemctl is-active qubes-update-check.timer'
qvm-run -p -u root obsd-test 'grep -h update_check /var/log/qubes/qubes-late.log | tail -1; pgrep -lf qubes-update-check-loop'
qvm-features openbsd-8 updates-available
```

## Observation

With dom0's defaults, an excerpt from [first-run-18-services-on.log](logs/first-run-18-services-on.log). It leaves out two commands that list the qube's services, the timer table, and the return-code lines except the last:

```text
$ qubes-prefs check_updates_vm
True
$ qubesdb-read -d obsd-test /qubes-service/qubes-update-check
Failed to read /qubes-service/qubes-update-check
$ qubesdb-read -d linux-test /qubes-service/qubes-update-check
Failed to read /qubes-service/qubes-update-check
$ qvm-run -p linux-test systemctl is-active qubes-update-check.timer; systemctl list-timers qubes-update-check.timer --no-pager | sed -n 1,3p
active
$ qvm-run -p -u root obsd-test grep -h update_check /var/log/qubes/qubes-late.log | tail -1; pgrep -lf qubes-update-check-loop; echo "update check loop running: rc=$?"
Mon Dec 14 11:54:41 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
update check loop running: rc=1
$ qvm-features openbsd-8 updates-available
[rc=1]
```

Neither qube has the key. The timer of the Linux qube is active, and the check in the OpenBSD qube is not started. The bare-metal run shows the same lines for the template and for an app qube.

The test then switched the service on by hand with `qvm-service obsd-test qubes-update-check on` and restarted the qube. The same step switched on a second service, for the file copy test. The same log then has these lines:

```text
Mon Dec 14 12:10:02 UTC 2026 start qubes_update_check (qubesdb after 2 s)
qubes_update_check(ok)
58143 /bin/sh /usr/local/libexec/qubes/qubes-update-check-loop
Dec 14 12:20:52 openbsd-8 qubes-update-check: told dom0: updates-available=1
```

The check ran about eleven minutes after the restart and reported pending updates. A net qube in front of the OpenBSD qube counted the IPv4 packets that the qube sent from its start until then. They were DNS queries, 90 packets to the address that `cdn.openbsd.org` resolved to, and 2 packets to one more HTTPS address that the log does not identify.

dom0 did not set the template's flag from that report. The template was being started for another test at that moment, as [the log of that attempt](logs/first-run-16a-update-attempt-aborted.log) shows. `qubesd` ignores an app qube's report while its template runs, so this is probably the reason. That rule was read in the `qubes-core-admin` source and not tested. Run in the template itself, the same notify script sets the flag, as the [update log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/first-run-16-update.log) shows.

## Cause

The template tests the key for equality with `1` in two scripts: its [rc script](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14) and its [late-start script](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start#L23). A comment in the rc script says "dom0 turns it on by default". That assumption does not hold.

By default dom0 writes no key. `qubes-core-admin` sets the feature to false for a new qube when the global `check_updates_vm` is off, and sets nothing otherwise. A per-qube setting with `qvm-service` writes the key in either direction. The Linux agent lists `qubes-update-check` among the services that are on when the key is absent, for templates, app qubes and net qubes (`vm-systemd/qubes-sysinit.sh`).

## Proposed change

Both scripts would treat a missing key as "on" in templates, app qubes and net qubes, as the Linux agent does. In a disposable a missing key would leave the check off, as on Linux, and a key of `1` would turn it on. No change was written, built or tested.

Until then a tester can switch the service on in dom0, here for a qube named `obsd-test`:

```sh
qvm-service obsd-test qubes-update-check on
```

That was tested on app qubes in both runs.

## Tester drop 2

Drop 2 tests the key the same way. Its two scripts changed in one comment line each ([source comparison](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/static-source-and-parity.log), lines 22 to 71). Both live drop 2 runs used dom0's defaults, with `check_updates_vm` set to `True`. The key was absent, the check didn't start, and dom0 showed no `updates-available` feature for the template. From [drop2-template-checks.log](../Nio692001__qubes-bsd-guests__openbsd-base-errata/logs/drop2-template-checks.log), lines 64 to 68:

```text
== update check: qubesdb key and process
Failed to read /qubes-service/qubes-update-check
qdb_rc=2
pgrep_rc=1
Tue Dec 15 06:11:37 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
```

The other run shows the same for the template and for an app qube (lines 119 to 130 and 184 to 185 of [template.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/template.log), and line 169 of [app-qube.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/app-qube.log)).

## What was not tested

- The proposed change, which exists only as the description above.
- The service switched on for the template. In the template only the notify script was run by hand.
- A disposable.

## Files

- [logs/first-run-18-services-on.log](logs/first-run-18-services-on.log): the default state, both services switched on, the check after it ran, and the traffic counters.
- [scripts/first-run-services-on.sh](scripts/first-run-services-on.sh) and [scripts/first-run-after-update-check.sh](scripts/first-run-after-update-check.sh): the dom0 scripts behind that log.
- [logs/first-run-16a-update-attempt-aborted.log](logs/first-run-16a-update-attempt-aborted.log): a first attempt of the update test, which started the template at 12:18 and was stopped because the host was overloaded.
- [second-run-04-bare-metal-complete.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/second-run-04-bare-metal-complete.log), sections "update check comparison" and "Enable qubes-user-doas and qubes-update-check": the same check on bare metal.

The scripts are kept as they ran on a throwaway test system. Don't run them on a system you use: they start, stop and reconfigure qubes with fixed names.

Qube names in the logs are role names. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, drop 2 live runs by Gemini 4 Neon and Claude Opus 5.5, drop 2 live text by Claude Opus 5.5 with review by GPT 6.3 Astra.

Written with AI assistance.
