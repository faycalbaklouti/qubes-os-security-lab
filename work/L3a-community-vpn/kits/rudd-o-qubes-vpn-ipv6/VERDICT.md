# Rudd-O/qubes-vpn: client IPv6 bypasses the VPN when IPv6 is enabled

Recommendation: ISSUE_ONLY (patch inline in the issue; a PR is optional). Title tag `[low priority]`: no (the repo uses no tags).

## Facts
- Upstream: https://github.com/Rudd-O/qubes-vpn, default branch `master`, HEAD `843fe1f29509b1fd70b570981a0af95c0d169a26` (2 Nov 2017). Same SHA as the 9 Dec audit; nothing changed since.
- Maintenance: no commits since Nov 2017. Open issues since 2016 to 2019 (#1, #2, #3, #5, #7, #9 "No longer working on fedora 26 template", #10 "No License", #12) have no maintainer reply. The repo isn't archived and accepts issues. The owner still works on other Qubes repos.
- Duplicates: none. Searched all 13 issues/PRs: nothing about IPv6 or leaks.
- Design intent: the README promises "leakproof" VPN, and `qubes-vpn-forwarding.service` is described as "Forbid VM traffic until Qubes OS leakproof VPN is up". The IPv6 path is an oversight, not a design choice: only `iptables` (IPv4) marks client traffic into routing table 78.
- License: the repo has no LICENSE file (issue #10). That doesn't stop an issue, but a PR would add code to an unlicensed tree.

## Bug
`qubes-vpn-forwarding on` marks client packets from `vif+` with `iptables -t mangle` and routes the marks into table 78, which is a blackhole until the tunnel is up. There's no `ip6tables` or `ip -6 rule` counterpart. When IPv6 is enabled on the VPN qube (`qvm-features <vpn-qube> ipv6 1`, off by default in Qubes), client IPv6 packets use the main routing table and leave `eth0` in cleartext. This happens before the VPN connects, while it's up, and after it drops.

## Who is affected, threat model
Users who installed this package in a Qubes ProxyVM and enabled IPv6 on that qube. The traffic of client qubes goes to the upstream network unencrypted, so the user's ISP or local network sees it, along with the user's real IPv6 address. That breaks the confidentiality and anonymity the VPN qube is supposed to give. It's an opt-in, third-party package (not part of Qubes), and IPv6 is off by default, so few users are affected. This is not a Qubes security issue.

## Evidence (tier: harness, Linux network namespaces; not a live Qubes VM)
- Topology: client netns -> ProxyVM netns (`vif5.0` in group 2, `eth0` in group 1) -> upstream netns. The ProxyVM loads pristine `qubes-ipv4.nft`, `qubes-ipv6.nft` and `qubes-antispoof.nft` from `QubesOS/qubes-core-agent-linux` `origin/main` `573c5c05` (copied in `tests/qubes-nft/`). A veth pair stands in for `tun0`.
- The project's own `qubes-vpn-forwarding` and `qubes-vpn-interface-control` run unmodified apart from `@SBINDIR@`-style substitution. The up and down scripts get the variables OpenVPN passes (OpenVPN itself isn't run).
- Traffic: 3 ICMP echo + 3 UDP datagrams per family from the client to 203.0.113.1 / 2001:db8::1. Captured with `tcpdump` on the ProxyVM's `eth0` and on the tunnel.
- Host: Ubuntu 24.04, kernel 7.0.0-1018-aws, iptables 1.8.10 (nf_tables), nftables 1.0.9.

| State | Pre-fix eth0 IPv4 / IPv6 | Post-fix eth0 IPv4 / IPv6 | Post-fix tunnel IPv4 |
|---|---|---|---|
| boot, VPN not started | 0 / 6 | 0 / 0 | 0 |
| VPN up | 0 / 6 | 0 / 0 | 6 |
| VPN down | 0 / 6 | 0 / 0 | 0 |

IPv6 disabled (`disable_ipv6=1`, `qubes-ipv6-disabled.nft`): with the fix, `qubes-vpn-forwarding on` and `off` still succeed, and IPv4 still goes through the tunnel (`logs/post-fix-ipv6-disabled.log`).

Reproduce on AWS: `sudo bash tests/test_ruddo.sh <checkout> pre <logdir> 1` (the script expects `common/` and `qubes-nft/` next to it, like the `tests/` layout here).

Not tested: a real Qubes VPN qube, real OpenVPN, Fedora templates. The earlier audit lane also found that the IPv4 up script refuses to configure the tunnel on OpenVPN 2.6/2.7, because `link_mtu` is no longer exported. That fails closed and isn't part of this kit.

## Patch
`patch/0001-Drop-client-IPv6-traffic-instead-of-leaking-it.patch`: 7 lines in `qubes-vpn-forwarding.in`. They mirror the existing IPv4 mark, rule and blackhole for IPv6, and undo them in `off`. The tunnel never carries IPv6, so client IPv6 is always dropped. `bash -n` passes. The audit's earlier 59-line patch (nft table, PATH, DCO, DNS) isn't proposed here, to keep one problem per change.
