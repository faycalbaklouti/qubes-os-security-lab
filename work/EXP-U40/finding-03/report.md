# finding-03: the "drop unsolicited IPv6 neighbor advertisements by default" setting reaches only Debian templates

Status: confirmed (live sysctl values and packaging). Kind and priority proposed for the judge: `[bug:low]`, tracker-only (found by comparing templates, no user report, no security impact demonstrated). Evidence tiers: live bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM off) for the values; source reading for the cause.

## What breaks

Commit 20d9a0bb (2017, "network: drop unsolicited IPv6 neighbor advertisements by default") added `net.ipv6.conf.*.drop_unsolicited_na = 1` to `network/80-qubes.conf`. That file is installed only by the Makefile's `install-deb` target (since 70bbc792, 2014, "install iptables/forwarding for debian"). The RPM build uses `make install-vm` and its spec has no `%files` entry for `/etc/sysctl.d/80-qubes.conf`, so Fedora templates never got the setting. In 2022 cae4590a moved the other lines of that file to `81-qubes.conf.optional` (installed on both, applied with the `harden-network-interfaces` service) and left this one in the Debian-only file.

Live, in two firewall qubes built the same way on the same host (`net/walk-diff.txt` from the EXP-U6 ruleset walk rerun):

| sysctl | Fedora 44 firewall qube | Debian 13 firewall qube |
|---|---|---|
| `net.ipv6.conf.all.drop_unsolicited_na` | 0 | 1 |
| `net.ipv6.conf.default.drop_unsolicited_na` | 0 | 1 |
| `net.ipv6.conf.eth0.drop_unsolicited_na` | 0 | 1 |
| `net.ipv6.conf.vifN.drop_unsolicited_na` | 0 | 1 |
| file setting it | none | `/etc/sysctl.d/80-qubes.conf` (`qubes-core-agent`) |

## Who is affected, and why it isn't a security issue

Every qube on a Fedora template keeps the kernel default (0): it lets an unsolicited Neighbor Advertisement update an existing neighbor entry. Under the Qubes threat model this opens nothing. Downstream qubes sit on point-to-point `vif` links, so a client can only advertise on its own link; routes to other qubes go through their own `vif`, and `accept_untracked_na` is 0 (no new entries from unsolicited NAs). On the uplink, the network sys-net faces is untrusted by design, and IPv4 ARP has no such protection on either distribution. So this is a parity bug against the stated intent of 20d9a0bb, not a vulnerability.

## Code path (core-agent-linux `release4.3`, 573c5c05)

- `network/80-qubes.conf`: one line, `net.ipv6.conf.*.drop_unsolicited_na = 1`.
- `Makefile`: `install-deb: ... install -m 644 network/80-qubes.conf $(DESTDIR)/etc/sysctl.d/` (only target that installs it); `debian/qubes-core-agent.install` line 69 lists it.
- `rpm_spec/core-agent.spec.in`: `make install-vm` (line 490); `%files` lists `20_tcp_timestamps.conf`, `20-qubes-core.conf`, `81-qubes.conf.optional`, `82-qubes-minimal-sys-net.conf.optional`, but not `80-qubes.conf`.

## Fix (proposed, not built)

Install `network/80-qubes.conf` from a target both builds use (for example `install-networking`, or move the line to `/usr/lib/sysctl.d/20-qubes-core.conf`, which the RPM already ships) and add it to the spec's `%files`. Whether Fedora should get it is the maintainer's call; the point is that the two template families should agree.

## Am I affected

In any qube: `sysctl net.ipv6.conf.all.drop_unsolicited_na` prints 0 on Fedora templates and 1 on Debian templates.

## Duplicate check (14 Dec 2026)

`repo:QubesOS/qubes-issues drop_unsolicited_na`: 0 results. Tracker `advisories/`, `proofs/`, `docs/`: no entry. EXP-U6 walked the Fedora rulesets only.
