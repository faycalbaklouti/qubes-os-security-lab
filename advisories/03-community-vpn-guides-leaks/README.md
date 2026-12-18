# Community VPN guides and user-created VPN qubes: leak audits

These reports cover VPN and proxy qubes that users set up themselves, mostly from community guides. They cover neither default Qubes OS networking nor `sys-whonix`. Its firewall, `whonix-firewall`, already uses `policy drop` in the forward chain. Start with the [tested VPN self-check and fail-closed kill switch in WORKAROUNDS.md](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch).

This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential. The [security and disclosure guidance](../../SECURITY.md) explains this.

## Reports in this folder

| Report | What breaks, and for whom |
|---|---|
| [`01-HIGH`][r01]: forum VPN guides leak audit | Two widely followed Qubes Forum VPN setups leaked client packets, or DNS and ping, outside the VPN tunnel. This happened when the tunnel stopped or when the VPN qube's net qube changed. |
| [`02-HIGH`][r02]: popular forum network guides, selected by view count (23 topics, 285k views) | Guide #35168 stays HIGH, as in the four-guide audit: re-attaching the VPN qube's uplink undoes its kill switch until the qube restarts. The `sys-dns` guide #13749 and the OpenVPN guide #3354 each have a MEDIUM leak in live captures. The OpenVPN qube let DNS and ICMP out past its GUI firewall. |
| [`03-MEDIUM`][r03]: upstream traffic into the tunnel of a user-created VPN qube ([qubes-issues#11320][i11320]) | A compromised upstream net qube may be able to send packets into the tunnel of a VPN or proxy qube that you created. In a lab test, `sys-net` sent packets through `sys-firewall` into a dummy tunnel that the test had added there. A real VPN was not tested. |

### Four VPN guides

Live `tcpdump` captures on Qubes OS 4.3.2 recorded the leaks ([Traces 05 to 08](../../traces/README.md)). The captures show leaked packets before the fix and none with the [fail-closed kill switch](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch).

### The ranked network guides

On 9 December 2026 the audit added live captures on Qubes OS 4.3.2 for #13749 and #3354 ([Trace 45](../../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt)). It also added model tests of more than 250 phases, in network namespaces against R4.3 `v4.3.48`. In those tests #19902 was retracted, because it fails closed. #23694, #23804 and #39005 were downgraded to LOW.

The page records one template difference as well. `fedora-44-xfce` has `iptables-nft`. `debian-13-xfce` has no `iptables`.

The [reference folder](reference/README.md) holds two drop-ins, `50-sys-dns-fail-closed` and `50-vpn-fail-closed`.

The audit used live captures in `sys-net`, models of R4.3 in Linux network namespaces, and source reading. Two independent reviews checked it ([report](../../verification/verified-patches/expansion/coverage-ledgers/e5-forum-guides-23topics-report.md)).

### Upstream forwarding into a VPN qube

The forward chain in `qubes-ipv4.nft` and `qubes-ipv6.nft` accepts by default. Its policy is `policy accept`. It drops `oifgroup 2` but not `iifgroup 1`. Inside a VPN or proxy qube, the `setup-ip` script normally puts the Xen uplink `eth0` into group 1. Some uplinks stay in group 0.

[Trace 13](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) is a live run with a dummy tunnel. A standalone patch, `11320-qubes-core-agent-linux-nft-uplink-forward-{main,r43}.patch`, is a candidate for review and is listed in the [patch index](../../patches/verified/core-python/README.md). It was verified with `ip netns` on a host, in [candidates/11320](../../verification/maintainer-triage/candidates/11320/README.md). [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt) shows its IPv4 `iifgroup 1` rule loaded on Qubes OS 4.3.2, without a traffic test of that rule. The pull request [qubes-core-agent-linux#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) proposes a different fix. Its first version and its revision of 16 December 2026 were both tested on bare-metal Qubes OS 4.3.2 ([first proof](../../proofs/QubesOS__qubes-core-agent-linux__705/README.md), [record of the revision](../../proofs/QubesOS__qubes-core-agent-linux__705-v3/README.md)).

Do not deploy `iifgroup != 2`, which breaks group-0 containers. Do not apply [withdrawn patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch).

## Related findings in other folders

The results in this section come from models in containers or Linux network namespaces, with two exceptions. Live tests on bare metal also covered the WireGuard gateway `qubes-core-wg`. The audio policy review used offline tests against real Qubes code and a bare-metal check of its QubesDB wiring. Audio playback and capture in a separate audio qube were not tested.

### Third-party VPN repositories

[Advisory 54](../02-outside-threat-model-worth-fixing/54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md) tested four community VPN repositories in a model of Qubes 4.3 `v4.3.48`. Three of them showed windows in which traffic was forwarded in cleartext.

| Repository | Result in the model |
|---|---|
| `Rudd-O/qubes-vpn`, 59 GitHub stars | Downstream IPv6 left in cleartext when IPv6 is enabled on the qube. |
| `tasket/Qubes-vpn-support`, 133 GitHub stars | A window in early boot on nft-only Debian 13 templates that lack `iptables`. Fedora 44 with `iptables-nft` failed closed. |
| `a-barinov/liteqube`, 60 GitHub stars | Its `core-vpn`, from the 4.1 era, has no kill switch in the forward chain for `eth0`. |
| `hkbakke/qubes-wireguard`, 21 GitHub stars | Leaked 0 packets on stock R4.3. |

There are 11 verified patches in [`expansion/c2-community-vpn-mirage-hardening/`](../../patches/verified/expansion/c2-community-vpn-mirage-hardening/README.md).

### A frozen ExpressVPN guide on GitHub

The guide `docs/common-tasks/Setup-ExpressVPN-Service-in-Qubes` is in `Qubes-Community/Contents`. That repository has been soft read-only upstream since August 2023, after the guides moved to the Qubes OS Forum. The guide uses the legacy `iptables -I FORWARD`. In the model it fails open for IPv4 on nft-only templates without `iptables`, and for IPv6 when IPv6 is enabled.

[`expansion/c1-top-community/Qubes-Community__Contents.patch`](../../patches/verified/expansion/c1-top-community/Qubes-Community__Contents.patch) updates the guide to the `nftables` of Qubes 4.2 and 4.3. With it the model saw 0 cleartext packets across `v6on` and `v6off`. See [Advisory 55](../02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md).

### Community Salt formulas for VPN and DNS

[Advisory 56](../02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md) covers `unman/shaker` and `ben-grande/qusal`. Four of their rule files failed as a whole under `nft -f` in the namespace model. This happened when `ip qubes dnat-dns` (or `ip6 qubes`) was not created yet.

- `mullvad/update_dns.nft` in `unman/shaker`
- `pihole/update_nft.nft` in `unman/shaker`
- `dnscrypt/update_nft.nft` in `unman/shaker`
- `50-sys-pihole` in `ben-grande/qusal`

The `sys-wireguard` formula of `qusal` leaked 0 packets in every tested state. The patches are in [`expansion/c3-community-salt-split-tools/`](../../patches/verified/expansion/c3-community-salt-split-tools/README.md).

### A standalone WireGuard gateway and the forum "Audio qube" guide

These two audits are from 11 December 2026.

The [WireGuard gateway audit](../../docs/community-qubes-core-wg-audit.md) covers `James333666999/qubes-core-wg`. The version is `0.1.0-alpha`, commit `bbcbd6f`. The audit proves that a `DNS =` line can inject `nftables` rules. In a namespace lab 24/36 uplink packets left in cleartext. On bare-metal Xen 4.19.6 the rule loaded live before the fix. After the fix it was refused with `invalid IPv4 DNS` ([`Trace 60`](../../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt)). The fix is [`04-qubes-core-wg-hardening-v2.diff`](../../patches/verified/baremetal-and-community-20261211/04-qubes-core-wg-hardening-v2.diff).

The [audio qube policy audit](../../docs/community-forum-audio-qube-policy-audit.md) is the companion review of the popular "Audio qube" guide, forum topic `t/audio-qube/20685`. It checks the guide against the policy parser `FilePolicy` and `qubesd` of R4.3. The audit also provides a minimal hardened `/etc/qubes/policy.d/30-sys-audio.policy`.

### DNS flows that survive a VPN or DNS change

A qube behind a VPN qube can keep one UDP socket or one TCP connection open to port 53. After the VPN connects or disconnects, or after the DNS servers of a net qube change, that qube can keep reaching the old DNS server. This lasts until the connection-tracking entries are flushed, even after Qubes has switched its DNS redirect to `drop`.

This was shown in Linux network namespaces with the real Qubes scripts and rules, not on a live Qubes system. No leak past a full-tunnel VPN to an ISP's resolver was demonstrated. The self-check and the flush commands are in [WORKAROUNDS.md, section 18.4](../WORKAROUNDS.md#184-dns-flows-after-a-vpn-or-dns-change). The details are in [Advisory 49](../02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md).

## Code execution: what was checked

The analysis found no path to code execution. All three reports in this folder concern network rules, and so do the reference drop-ins in [`reference/`](reference/README.md). The subjects are:

- declarative packet-forwarding rules of `nf_tables` and `iptables`
- the ordering of `systemd` units (`Type=oneshot`)
- `conntrack` state

The analysis classifies all of that as `Class A2`. Static checks of the Python syntax tree and `bash -n` checks were combined with a check of the netlink bytecode against `nft_do_chain()` of Linux 6.18. They report `PC_CONTROLLED = 0` and 0 shell or code executions, both before and after mitigation.

The proof notes are in two files, [one for the firewall and VPN rules](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) and [one for the later advisories and the reference scripts](../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md). [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run. To run the proof from a clone of this repository, use `python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py`.

[r01]: 01-HIGH-forum-vpn-netvm-guides-leak-audit.md
[r02]: 02-HIGH-popular-forum-netvm-guides-ranked-by-views.md
[r03]: 03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md
[i11320]: https://github.com/QubesOS/qubes-issues/issues/11320

Models used: third-pass review of the ranked-guides report by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [report of that pass](../../verification/verified-patches/expansion/coverage-ledgers/e5-forum-guides-23topics-report.md) records its reviewers. Each report in this folder names the models of its own review passes, and the second- and third-pass records are in the [review ledgers](../../verification/adversarial-review/). GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
