# harden-network-interfaces doesn't set its two IPv6 header limits

Enabling `harden-network-interfaces` in a net qube should set both IPv6 extension header limits to 0. Both keep the kernel default, 2147483647, so the net qube accepts IPv6 packets with Hop-by-Hop or Destination Options headers addressed to itself.

No security impact was shown. The service is off by default, and the only effect seen is on packets addressed to the net qube itself. This remains a `bug:low` finding in the tracker only. A later bare-metal audit found the same values, but there was no separate verification.

## Cause

Both limits are in an optional sysctl file of qubes-core-agent-linux, `network/81-qubes.conf.optional`. On 16 December, `main` (`573c5c05`) still had both problems:

1. `vif-route-qubes` [applies the file][vif] only to per-interface IPv4 and IPv6 entries (`conf` and `neigh`) matching its prefix filters. Both limits sit directly under `net/ipv6`, so `systemd-sysctl` skips them without a message.
2. The [file][conf] spells the first key `net.ipv6.max_hbh_opts_length`. The kernel calls it [`max_hbh_length`][kdoc].

Commit 42560df (January 2022) added the two lines, applied to the whole system. Commit cae4590 (October 2022) moved them into the optional file behind the prefix filter. The misspelling dates from the first commit, so `max_hbh_length` was never set.

## Result

| Run | Where | `max_hbh_length` | `max_dst_opts_length` |
|---|---|---|---|
| Shipped file and filters, applied in a network namespace of `sys-firewall` (12 Dec) | Fedora 44, in KVM | 2147483647, unchanged | 2147483647, unchanged |
| The same with the patch (12 Dec) | Fedora 44, in KVM | 0 | 0 |
| Service on for a firewall qube (14 Dec) | Debian 13, bare metal | 2147483647 | 2147483647 |

The later Debian template audit's [`net-run.log`][debian-log] (lines 1250 to 1261) shows the service in `/run/qubes-service` and both limits at the default:

```text
+ qvm-service test-fwd harden-network-interfaces on
...
net.ipv6.max_hbh_length = 2147483647
net.ipv6.max_dst_opts_length = 2147483647
net.ipv6.max_dst_opts_number = 8
net.ipv6.max_hbh_opts_number = 8
harden-network-interfaces qubes-firewall qubes-network qubes-update-check software-rendering
```

The 12 December Fedora runs used [`scripts/`](scripts/). Their logs weren't kept, but the finder's [report][work] quotes the `sys-firewall` run:

```text
-- PRE-FIX: shipped /etc/sysctl.d/81-qubes.conf.optional, shipped prefixes
before: max_hbh_length=2147483647 max_dst_opts_length=2147483647
systemd-sysctl exit=0
after:  max_hbh_length=2147483647 max_dst_opts_length=2147483647
-- POST-FIX: patched file + two added prefixes
after:  max_hbh_length=0 max_dst_opts_length=0
```

The report also describes a container test with two virtual network interfaces. Before the patch, the net qube side received plain, Destination Options and Hop-by-Hop datagrams. With it, only the plain one arrived.

## How to check a qube

In a net qube with the service on, run:

```bash
ls /run/qubes-service
sysctl net.ipv6.max_hbh_length net.ipv6.max_dst_opts_length
```

The first command lists `harden-network-interfaces` when the service is on. A value of 2147483647 means the limit wasn't applied.

## Setup

On 12 December the finder used Qubes OS 4.3.2 in KVM, with KSM on at the host. The test ran in a throwaway network namespace (`unshare -n`) in `sys-firewall`. The container checks used Fedora 44 with the same `systemd` build.

| Part of `sys-firewall` | Version |
|---|---|
| Template | Fedora 44 |
| `qubes-core-agent-networking` | 4.3.48-1.fc44 |
| `systemd` | 259.10-1.fc44 |
| Kernel | 6.18.66-2.qubes |

The 14 December audit used Qubes OS 4.3.2 on bare metal with KSM off and a Debian 13 firewall qube. Its [record][debian] lists the versions. No result here depends on timing or memory accounting.

## The patch

[`qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch`](qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch) fixes the key name and passes both keys as prefix arguments (three lines). It still applies to `main`. It was tested only in the network namespace above, not built into a package. If a system-wide setting is no longer wanted, deleting the two lines would also stop the file from promising them.

## Not tested

- The patch built into a package, in a net qube with the service on.
- Forwarded traffic. Every check sent packets to the net qube itself.
- Multicast listener reports from downstream qubes. They carry a Hop-by-Hop header, so with the patch a hardened net qube drops the ones addressed to itself. The finder expected that to be harmless, since a net qube does no multicast routing, but a maintainer should confirm it.

## Files

- [`scripts/run-sysctl-poc.sh`](scripts/run-sysctl-poc.sh): runs the sysctl command of the network script on a given file, in a privileged Fedora 44 container.
- [`scripts/run-from-script.sh`](scripts/run-from-script.sh): takes the hardening block from a given copy of the network script and runs it for a dummy interface.
- [`scripts/exthdr-check.sh`](scripts/exthdr-check.sh): sends the three kinds of datagram to the net qube side and lists which arrive.

[vif]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/vif-route-qubes#L182-L196
[conf]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/81-qubes.conf.optional#L1-L3
[kdoc]: https://docs.kernel.org/networking/ip-sysctl.html
[debian-log]: ../QubesOS__templates__debian13-reruns/logs/net/net-run.log#L1250-L1261
[debian]: ../QubesOS__templates__debian13-reruns/README.md#two-ipv6-limits
[work]: ../../work/README.md

Models used: the network qube audit of 12 December ran in seven sessions on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro. The patch dates from its last session, run by Claude Opus 5.5. The later template audit, whose record lists its models, made the Debian rerun. Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
