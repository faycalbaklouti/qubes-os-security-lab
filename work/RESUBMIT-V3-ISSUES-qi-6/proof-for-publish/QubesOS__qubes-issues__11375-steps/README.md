# qubes-issues#11375: the steps of the issue, run as written

Qubes with IPv6 off load the firewall rules meant for IPv6 on. This folder holds one run of the steps from [QubesOS/qubes-issues#11375](https://github.com/QubesOS/qubes-issues/issues/11375) on stock Qubes OS 4.3.2, made on 15 Dec 2026.

## Result

| Step | Output |
|---|---|
| `qvm-features` for `ipv6` on `sys-firewall` and `sys-net` | no output and exit status 1 for both: IPv6 is off, the default |
| IPv6 tables and base chains in `sys-firewall` | tables `qubes` and `qubes-firewall`, no `qbs-filter` table; the forward chain of `qubes` accepts by default |

The checks after the steps show the package `qubes-core-agent-networking` 4.3.48-1.fc44 in `sys-firewall`. Its QubesDB has no `/qubes-ip6` entry, and both rule files are in `/etc/qubes/`.

## What ran

The commands are the ones in the issue, run as the dom0 user in the order of `steps.txt`. `runsteps.sh` prints each command and then runs it.

The log marks the lines that are not part of the steps. One setup line makes sure that `sys-firewall` answers qrexec calls before step 1. Two checks after step 2 show the package version, the QubesDB entry, the rule files and some settings of `sys-firewall`.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only by these tests. Memory merging (KSM) is on in the host. Nothing here depends on memory or fine timing.
- dom0: `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6.
- `sys-firewall` as installed: a disposable based on `default-dvm`, which provides network.

## Not covered

- Traffic: the run lists the loaded rules and sends no IPv6 packets.
- The fix, [QubesOS/qubes-core-agent-linux#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710). The issue links its live test.

## Files

- `steps.txt`: the commands as in the issue, plus the setup and check lines, which start with `#!`.
- `runsteps.sh`: the runner.
- `run.log`: the commands and their output.

Models used: finding by unknown, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
