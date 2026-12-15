# QubesOS/qubes-issues#11365: two running qubes with one manually set IP share one firewall entry

This is the record of one run of the steps in [QubesOS/qubes-issues#11365](https://github.com/QubesOS/qubes-issues/issues/11365) on Qubes OS 4.3.2 with the stock `qubes-core-dom0` 4.3.53-1, on 14 Dec 2026.

## Result

A qube with the manually set IP 10.137.0.233 and a single `drop` rule was running behind `sys-firewall`. Its clone kept the same IP and got the default `accept` rule. Both qubes ran at the same time. After the clone started, `sys-firewall` held the accept rule for the address, while `qvm-firewall` still listed the drop rule for the first qube.

| Check | Before the clone started | After the clone started |
|---|---|---|
| `qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000` | `action=drop` | `action=accept` |
| `qvm-firewall ip-orig list` | `0 drop` | `0 drop` |
| State of `ip-orig` and `ip-clone` | `ip-orig` running | both running with 10.137.0.233 |

## What ran

`steps.sh` holds the commands and `run.log` their complete output, written by the script itself. `ip-orig` is the first qube and `ip-clone` its clone. Both were created for this run and removed at its end.

The test system runs Qubes OS in a virtual machine. Qubes need five settings to start there: no GUI qube, less memory, a longer qrexec timeout and two kernel options. The script sets them on `ip-orig` right after creating it, and the clone inherits them. They are marked in the log and are not part of the steps.

## Workaround check

`workaround-steps.sh` and `workaround.log` are a second, shorter run on the same system. The clone of a qube with the manually set IP 10.137.0.233 had the same address. After `qvm-prefs --default ip-clone ip`, the clone had an automatic address (10.137.0.24), and the first qube still had 10.137.0.233. The qubes weren't started in this check, and both were removed at its end.

## Environment

- Qubes OS 4.3.2 (R4.3), `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, Xen 4.19.6, dom0 kernel 6.18.66-2.
- Net qube `sys-firewall` with `qubes-core-agent-networking` 4.3.48-1 (Fedora 44).
- Before the run, `rpm -V qubes-core-dom0` reported one difference, the mode of `/var/run/qubes`.
- KSM (kernel samepage merging of memory) was off in dom0 and on in the host that runs the virtual machine. This result doesn't depend on memory sharing or timing.

## Not covered

- What the changed entry does to traffic. The test of the proposed fix, [QubesOS/qubes-core-admin#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011), shows pings from the first qube leaving the net qube while both qubes run.
- IPv6 and a change of the net qube while the qubes run.

Models used: testing by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.
