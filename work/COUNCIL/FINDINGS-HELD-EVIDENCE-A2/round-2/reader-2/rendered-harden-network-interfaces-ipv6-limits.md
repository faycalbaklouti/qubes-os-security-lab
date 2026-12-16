# harden-network-interfaces doesn't set its two IPv6 header limits

Enabling `harden-network-interfaces` in a net qube leaves both IPv6 extension header limits at the kernel default of 2147483647 instead of 0. So the net qube accepts IPv6 packets with Hop-by-Hop or Destination Options headers addressed to itself.

No security impact was shown. The service is off by default, and the only effect seen is on packets addressed to the net qube itself. This remains a `bug:low` finding in the tracker only. No verifier reviewed the finding or its patch. 

## Cause

Both limits are in qubes-core-agent-linux's optional sysctl file `network/81-qubes.conf.optional`. On 16 December, `main` (`573c5c05`) still had both problems:

1. `vif-route-qubes` [filters the file][vif] by prefix, matching only per-interface IPv4 and IPv6 entries. Both limits sit directly under `net/ipv6`, so `systemd-sysctl` silently skips them.
2. The [file][conf] spells the first key `net.ipv6.max_hbh_opts_length`. The kernel calls it [`max_hbh_length`][kdoc].

42560df (January 2022) added both lines system-wide. cae4590 (October 2022) moved them behind the optional file's prefix filter. The misspelling dates from the first commit, so `max_hbh_length` was never set.

## Result

| Run | Where | `max_hbh_length` | `max_dst_opts_length` |
|---|---|---|---|
| Shipped file and filters, applied in a network namespace of `sys-firewall` (12 Dec) | Fedora 44, in KVM | 2147483647, unchanged | 2147483647, unchanged |
| The same with the patch (12 Dec) | Fedora 44, in KVM | 0 | 0 |
| Service on for a firewall qube (14 Dec) | Debian 13, bare metal | 2147483647 | 2147483647 |

The Debian audit's [`net-run.log`][debian-log] shows the service in `/run/qubes-service` and both limits at their defaults:

```text
+ qvm-service test-fwd harden-network-interfaces on
...
net.ipv6.max_hbh_length = 2147483647
net.ipv6.max_dst_opts_length = 2147483647
net.ipv6.max_dst_opts_number = 8
net.ipv6.max_hbh_opts_number = 8
harden-network-interfaces qubes-firewall qubes-network qubes-update-check software-rendering
```

The 12 December Fedora runs used [`scripts/`](scripts/). The logs weren't kept, but the finder's report in the [working data][work] quotes the `sys-firewall` run:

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

If enabled, `harden-network-interfaces` appears in the first command's output. A value of 2147483647 means the limit wasn't applied.

## Setup

The 12 December tests used Qubes OS 4.3.2 in KVM with host KSM on. The test ran in a throwaway network namespace (`unshare -n`) in `sys-firewall`. The container checks used Fedora 44 with the same `systemd` build.

| Part of `sys-firewall` | Version |
|---|---|
| Template | Fedora 44 |
| `qubes-core-agent-networking` | 4.3.48-1.fc44 |
| `systemd` | 259.10-1.fc44 |
| Kernel | 6.18.66-2.qubes |

The 14 December audit used Qubes OS 4.3.2 on bare metal with KSM off and a Debian 13 firewall qube. Its [record][debian] lists the versions. No result here depends on timing or memory accounting.

## The patch

[`qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch`](qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch) fixes the key name and passes both keys as prefix arguments (three lines). It still applies to `main`. It was tested only in the network namespace above. If these system-wide limits are no longer wanted, the file could drop both lines instead.

## Not tested

- The patch built into a package, in a net qube with the service on.
- Forwarded traffic. Every check sent packets to the net qube itself.
- Multicast listener reports from downstream qubes. They carry a Hop-by-Hop header, so with the patch a hardened net qube drops the ones addressed to itself. The finder expected no harm because net qubes don't route multicast, but a maintainer should confirm this.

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
