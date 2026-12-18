# Upstream traffic can enter the tunnel of a user-created VPN qube (qubes-issues#11320)

A compromised upstream net qube may be able to send its own packets through the tunnel of a VPN qube or another proxy qube that you set up yourself. The packets then look like traffic from the VPN qube. In an isolated lab, `sys-net` sent three packets through `sys-firewall` into a dummy tunnel, and a temporary rule stopped them.

The test used neither a real VPN nor a guide's kill switch. It does not show that an app qube behind the VPN qube leaked its packets, that a real WireGuard or OpenVPN server received them, or that stock Qubes OS ships an affected `sys-vpn`. This report is not a Qubes Security Bulletin for default installations and not proof of an IP or DNS leak to the public internet. No end-to-end security impact beyond the observed test forwarding has been demonstrated.

| At a glance | Details |
|---|---|
| Rating in this repository | MEDIUM, for user-created VPN and proxy qubes only. |
| Upstream status, checked 18 December 2026 | [qubes-issues#11320][issue] is open. HW42 [answered][hw42]: "The described behavior (forwarding allowed to non vif interfaces) is correct, but the reasoning is wrong." The pull request [`qubes-core-agent-linux#705`][pr705] is open and was revised on 16 December 2026. |
| Fix | The upstream pull request, and a narrower two-line patch in this repository. Both are described below. |
| Workaround | No tested rule fits every setup. See "What to do". |

## What to do

There is no tested, universal rule that works without a rebuild for every Qubes VPN, physical network card, local resolver, container and hotspot configuration. Do not paste the old broad manual rule, flush `custom-forward`, or overwrite a firewall script of your own. The [workarounds page](../WORKAROUNDS.md) no longer offers the unsafe script.

For a solution on your own system, isolate a test VPN qube. Capture two things there: zero unwanted upstream packets, and working traffic for the downstream qubes, containers and virtual DNS that you do want.

### Am I affected?

Run this read-only check inside a VPN or proxy qube you created. They show the current forwarding chain and the group that the Xen uplink really has. They can't diagnose a real VPN leak.

```bash
rpm -q qubes-core-agent-networking
sudo nft list chain ip qubes forward
sudo nft list chain ip6 qubes forward
ip -d link show eth0
```

The narrow patch applies only to an ingress interface that the Qubes `setup-ip` script put into group 1. Normally that is a Xen uplink with an IPv4 address. Some interfaces stay in group 0 and are not covered:

- physical network cards in `sys-net`
- bridges of containers and hotspots
- IPv6-only uplinks that `setup-ip` skips
- an uplink that NetworkManager brought up early

Replies that match `ct state related,established` are accepted ahead of the new drop. Verify these distinctions in your own qube, because interface names and user policies vary.

## What was observed

[Trace 13](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) is the live run. It records these steps:

1. The upstream qube `sys-net` has a route to `10.200.0.2`. The route goes through `sys-firewall`.
2. `sys-firewall` has a dummy egress interface named `wg_test0`.
3. Three ICMP packets pass, masqueraded by NAT. The counter shows `packets 3 bytes 252`.
4. A rule is added by hand: `iifgroup != 2 ct state new drop`.
5. The counter then shows `packets 0 bytes 0`.

That temporary broad rule was never the linked source patch. The test did not cover normal containers or hotspots. The rule can break their forwarding, so don't use it in production.

## Why a broad rule is not the fix

The Qubes rule files `qubes-ipv4.nft` and `qubes-ipv6.nft` permit forwarding from local interfaces on purpose. This applies to every interface that is not a `vif*` interface, and it includes containers and hotspots in group 0. Their `oifgroup 2` rule blocks direct forwarding from upstream to a downstream qube. The DROP rule that the `dnat-dns` script adds when there is no resolver is broad on purpose, too. Neither policy can safely be replaced with a blanket `policy drop` or with an `iifgroup != 2` check.

## The fix proposed upstream

[`qubes-core-agent-linux#705`][pr705] has been open since 5 December 2026. It switches the forward chain to a drop policy. New forwarding is then accepted from downstream qubes, from NetworkManager hotspots and from local bridges in group 0. An explicit `custom-forward` rule can allow more. Replies to existing connections stay allowed.

The pull request was tested on bare-metal Qubes OS 4.3.2 with packages built from it. Unsolicited pings from an uplink to a VPN-like inner interface got 4 of 4 replies before the change and none after it. The proof counts replies, because the capture at the destination recorded nothing on that host. Downstream qubes, a hotspot and outgoing traffic from a container bridge still forwarded. Real Wi-Fi, Docker and VPN tunnels were emulated in that test, not used. IPv6 forwarding, which the pull request changes in the same way, was not tested with traffic. With the change, inbound `docker -p` port forwards from an uplink need a `custom-forward` rule, as the pull request states. That case was not run. The [proof folder](../../proofs/QubesOS__qubes-core-agent-linux__705/README.md) has the logs.

Since 16 December 2026 the pull request is one revised commit, with head `f63ea85cb44b`. A NetworkManager hook now puts an interface into group 3 while NetworkManager shares it, and back into group 0 when sharing stops. The forward chain accepts new connections from groups 2 and 3 and from bridges in group 0. The [record of the revision][proof705v3] repeated the test on bare-metal Qubes OS 4.3.2, with packages built from the commit:

| Path, ping replies out of 4 | Official 4.3.48 | With the commit |
|---|---|---|
| From the uplink to an inner interface, a second network card or a bridge | 4 | 0 |
| From a downstream qube, the bridge or a shared connection to the uplink | 4 | 4 |
| From the uplink to the inner interface, with a `custom-forward` rule | 4 | 4 |

That record didn't run Debian templates, a real Docker daemon, a real Wi-Fi hotspot or IPv6 traffic. The IPv6 rules loaded but carried no traffic. On 17 December 2026 the revised pull request was part of an openQA test run of the Qubes project, together with other pull requests.

## The narrow patch in this repository

The [two-line candidate](../../verification/maintainer-triage/candidates/11320/README.md) adds `iifgroup 1 counter drop` to each forward chain. It does not change DNS or group-0 forwarding. Its page also holds the complete packet tests on a host kernel. The candidate is for review only.

| Test of the candidate | Result |
|---|---|
| Network namespaces on the lab host, with the real source files loaded | Upstream IPv4, IPv6 and DNS to a non-local resolver reached the dummy tunnel before the patch and not after it. Allowed client traffic, container traffic and DNS were checked. These archived logs used the lab host's kernel. |
| Userspace check | `nft -c` passed on Fedora 41 and Fedora 44. |
| Live on Qubes OS 4.3.2, 3 December 2026 | [Trace 28][trace28] shows the IPv4 `iifgroup 1` drop rule of the same patch loaded in the forward chain of a test net qube, with its counter at 0. The trace has no traffic test of that rule. |

The packet results of the candidate come from the namespace tests. Those tests used a dummy tunnel, and no long-running test used a real WireGuard or OpenVPN tunnel. Interfaces that stay in group 0, such as some IPv6-only uplinks, are not covered, as described above.

The patches exist for `main` and for `release4.3`. They are standalone and verified, and they keep the rules for containers and hotspots in group 0 and the virtual-DNS rules:

- [`11320-qubes-core-agent-linux-nft-uplink-forward-main.patch`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch)
- [`11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch)

The [patch index](../../patches/verified/core-python/README.md) has the logs of the namespace runs. The original combined [patch 05 is withdrawn](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch), and the file under that name is now a placeholder without a diff. Do not apply the original.

The patch for systems with IPv6 turned off matters for VPN kill switches too. [Advisory 49, section 3](../02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups) describes it. It preserves the `ip6 qubes custom-forward` chain that community kill-switch scripts use.

### What is still open for the narrow patch

The review of the patch is limited. An earlier hostile review rejected the broad first version, which also changed DNS and forwarding. A later review accepted the two-line candidate only at its stated scope. One direct adversarial review is still incomplete, and the model line at the end of this page names it. That limited review makes the two-line candidate neither an official Qubes Security Bulletin nor a ready-to-merge pull request. The pull request [`qubes-core-agent-linux#705`][pr705] above is a different change, with its own test.

Tests still needed:

1. Build the narrowly scoped networking package.
2. Test it on a throwaway proxy qube with a real VPN interface, with upstream and client traffic.
3. Cover the boundaries of physical and group-0 interfaces, local and remote resolvers, a repeated run of the DNS helper, and NetworkManager hotplug.
4. Capture all packets before and after.

One precondition was checked. On 2 December 2026 the live `sys-net` had the package `qubes-core-agent-networking-4.3.48-1.fc44`. That matched `r4.3/current` plus `security-testing`. SSH access to the lab host stopped working after that check.

## Code execution: what was checked

The analysis covers bugs in the firewall, in `conntrack` handling, in IPv6 RDNSS and in VPN kill switches. Unpatched, they can let unwanted network packets through. The analysis found that they don't execute attacker code or control the instruction pointer. It classifies them as Class A2, where `PC_CONTROLLED = 0` holds by construction before and after a fix. The class covers memory-safe Python 3, scripts with fixed arguments and the declarative virtual registers of `nf_tables` in the kernel.

<details>
<summary>How the code-execution checks were run</summary>

`py_ast_boundary_check.py --assert-clean` ran on `qubesagent/firewall.py` and on `qubes-setup-dnat-to-ns`. It confirms `0` uses of `ctypes`, `eval` or `exec` and `0` calls with `shell=True`. `nft` receives its rules strictly over `stdin` with `shell=False`. `conntrack` receives discrete argument arrays.

The emitted rules were also checked in an isolated network namespace with `nft --debug=netlink -c`, against `nft_do_chain()` of Linux 6.18. All of them write only to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`. Their verdicts are bounded to `NF_ACCEPT`, `NF_DROP` and `NFT_JUMP`.

`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
```

[issue]: https://github.com/QubesOS/qubes-issues/issues/11320
[hw42]: https://github.com/QubesOS/qubes-issues/issues/11320#issuecomment-7369112054
[pr705]: https://github.com/QubesOS/qubes-core-agent-linux/pull/705
[trace28]: ../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[proof705v3]: ../../proofs/QubesOS__qubes-core-agent-linux__705-v3/README.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. A later adversarial review by Claude Fable 5.2 is still incomplete. Text by Claude Fable 5.2, with edits by Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
