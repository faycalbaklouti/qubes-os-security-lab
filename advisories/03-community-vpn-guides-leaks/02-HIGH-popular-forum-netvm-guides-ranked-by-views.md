# Popular Qubes Forum network guides: 18 audited, ranked, with what each really does

Four of the most viewed network guides on the Qubes Forum let traffic leave unprotected in live tests on Qubes OS 4.3.2. Guide #35168 is rated HIGH. Guides #19141, #13749 and #3354 are rated MEDIUM. The other 14 guides were checked for leaks in a Linux network-namespace model or by source reading, and none of them is rated above LOW.

These are community guides, not Qubes OS bugs. If your VPN or DNS qube comes from one of them, find the guide in the table below. Then test your own setup: a VPN qube with [WORKAROUNDS.md, section 8](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch), a `sys-dns` qube with [section 21A][wa21a]. The reference drop-ins `50-sys-dns-fail-closed` and `50-vpn-fail-closed` are described at the end of this page.

| About this audit | Details |
|---|---|
| What this is | A reading and test of the most viewed community guides for VPN, DNS, proxy and related network qubes against Qubes 4.3. |
| How many | 18 network-qube guides audited in detail, with 243,101 views together. All 18 view counts were read on 9 December 2026. Five more top-viewed guides were reviewed from source only (#31973, #19014, #10874, #8039, #2522), which makes 23 topics and 285,557 views in total. Views are not installations. |
| Highest rating that survived review | HIGH for #35168, confirmed live in Trace 05. #13749 was rated HIGH from source reading in the first pass. It is MEDIUM after the live reproduction in Trace 45 and adversarial review. |
| Hostile review | First pass: [`verification/03`][review3] (section 2). Second pass: [second-pass ledger][ledger2]. Third pass (9 December 2026): two independent adversarial reviews. |
| Latest pass | Third review pass, with live Trace 45, on 9 December 2026. |
| Upstream status, checked 18 December 2026 | Guide #35168 is unchanged since July 2025, and guides #3354 and #13749 since September 2023. Courtesy notes for their forum threads are drafted, and on 17 December 2026 the owner of this audit decided to post them ([upstream status][upstream]). |

Source: the guides category of the forum sorted by views, <https://forum.qubes-os.org/c/guides/14?ascending=false&order=views>, re-archived on 9 December 2026.

## The 18 guides at a glance

Only #35168, #19141, #13749 (posts #1, #17 and #119) and #3354 have live packet captures from Qubes OS 4.3.2. Trace 45 also checked live which `iptables` packages two templates install by default. Each section states the exact scope of its tests or source review. Views are as of 9 December 2026.

| Guide | After review, and the evidence |
|---|---|
| [#35168][g35168] WireGuard with a network-namespace kill switch. 1,760 views. | HIGH, LIVE-CONFIRMED. Live, Trace 05. |
| [#19141][g19141] WireGuard VPN setup (4.2 and 4.3). 38,221 views. | MEDIUM, LIVE-CONFIRMED for the GUI method. Live, Traces 06 to 08. |
| [#3354][g3354] OpenVPN in a Fedora NetworkManager AppVM. 7,152 views. | MEDIUM, LIVE-CONFIRMED. Live, Trace 45, and model. |
| [#13749][g13749] How to set up a `sys-dns` qube. 12,972 views. | MEDIUM, LIVE-CONFIRMED. Three posts live in Trace 45 and in the model. Five more posts in the model only. |
| [#39005][g39005] Amnezia VPN, Amnezia WG, VLESS. 5,740 views. | LOW. Model and source reading. |
| [#23804][g23804] IVPN app (4.2). 4,443 views. | LOW. Model and source reading. |
| [#38632][g38632] OpenVPN gateway (4.2, 4.3). 4,165 views. | LOW, NOT-REPRODUCED. Source reading only, not tested live. |
| [#23694][g23694] ProtonVPN app (4.2). 21,003 views. | LOW. Model. |
| [#20933][g20933] nftables firewall guide (4.2). 7,456 views. | LOW, informational. Source reading. |
| [#25107][g25107] Mullvad VPN app (4.3 and 4.2). 24,071 views. | LOW, informational. Model. |
| [#4244][g4244] PSA: VPN for Dummies, now `qubes-tunnel`. 18,167 views. | Not a leak. Model and source reading. |
| [#21172][g21172] Mullvad WireGuard (4.2 and 4.1). 9,020 views. | Not rated. Live template check and model. |
| [#26528][g26528] Mullvad VPN setup (privsec.dev). 7,341 views. | Not rated. Model. |
| [#19061][g19061] Configuring a ProxyVM VPN gateway. 27,290 views. | Retracted. Source reading. |
| [#19072][g19072] Anonymizing your MAC address. 16,562 views. | Informational. Source reading. |
| [#20438][g20438] VLESS obfuscation VPN. 27,673 views. | No leak found. Model. |
| [#19004][g19004] Tailscale setup. 5,169 views. | No leak found. Source reading. |
| [#19902][g19902] Transparent proxy qube (4.1 and 4.2). 4,896 views. | No leak found. The first-pass claim is retracted. Model. |

## How the results were obtained

### Live captures on Qubes OS 4.3.2

All live traffic results are `tcpdump` captures in `sys-net`.

- Traces 05 to 08, on 30 November 2026, cover #35168 and #19141.
- Trace 45, on 9 December 2026, covers #13749 (posts #1, #17 and #119) and #3354.
- Trace 45 also records whether two templates include `iptables` by default. They are `fedora-44-xfce` and `debian-13-xfce`.
- Trace 45 also tests the two reference drop-ins, `50-sys-dns-fail-closed` and `50-vpn-fail-closed`.

Trace 45 has three limits. The test's dom0 lacked the unrelated QSB-126, QSB-127 and QSB-128 packages, so package freshness beyond the listed package versions (NVRs) is unverified. Stand-ins replaced `dnscrypt-proxy` and OpenVPN. Two auxiliary checks did not work as tests and show nothing. They are after step C2 and before step D6 in the trace.

Only part of the behavior of the two reference files was tested live:

| Behavior of the reference files | Evidence |
|---|---|
| Both files loaded at qube start | Live |
| The `sys-dns` file loaded into a running qube with one open UDP DNS socket | Live |
| 0 packets with an invalid `VPN_IF` while an earlier valid table was still loaded | Live |
| The VPN file loaded into a running qube with open connections | Model only |
| Both files keeping the qube's own connections and locally answered connections | Model only |
| An invalid `VPN_IF` at qube start | Model only |

### Linux network-namespace model

The model uses `qubes-core-agent-linux` `v4.3.48`. It is not a live Qubes system. Of the guides with live captures, #3354 and posts #1, #17 and #119 of #13749 also ran in the model. The model also covers these guides without a live capture:

- #4244
- #26528, for its optional `nft` layer
- #21172, for its `qubes-firewall-user-script`
- #19902
- #39005, Section 1
- #23694, #23804, #25107 and #20438
- #13749, posts #21, #57, #92, #94 and #165

### Source reading only

- #38632, #19061, #20933, #19072 and #19004
- #39005, the `sys-awg` section
- #4244, post #5
- 5 topics that are not about tunnels

## Guides with a confirmed or partial issue, most serious first

### #35168: WireGuard with a network-namespace kill switch

HIGH, LIVE-CONFIRMED on 30 November 2026 ([Trace 05](../../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt)).

The kill switch is undone when the uplink is re-attached, until the VPN qube restarts. In the live test the VPN qube's net qube was changed to `sys-net` and back. Client traffic then left outside the tunnel: 154 and 116 leaked lines (DNS queries, TCP connection attempts, ping). With `qvm-service sys-vpn disable-default-route on` plus [section 8, step 2 of WORKAROUNDS.md][wa8s2] there were 0. The details are in [the four-guide audit](01-HIGH-forum-vpn-netvm-guides-leak-audit.md).

### #19141: WireGuard VPN setup (4.2 and 4.3)

MEDIUM, LIVE-CONFIRMED for the GUI firewall method only, on 30 November 2026.

The guide offers a strict command-line firewall method and a graphical one. The graphical one lets DNS and ping out when the tunnel is down, and the guide warns readers about that limitation. Live, with the tunnel stopped, DNS queries and a ping leaked (37 lines). TCP did not leak. The strict command-line method leaked nothing (0 leaks in Trace 08). The captures are Traces [06](../../traces/06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt), [07](../../traces/07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt) and [08](../../traces/08-live-vpn-guide-19141-strict-command-line-method.txt).

### #3354: OpenVPN in a Fedora NetworkManager AppVM

MEDIUM, LIVE-CONFIRMED on 9 December 2026 ([Trace 45](../../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt), steps D1 to D9, plus the namespace model).

The guide tells readers *"you can prevent dns-leak"* by choosing *"Limit outgoing internet connections to…"* on the GUI firewall tab of the VPN qube. That choice always keeps two exceptions, `specialtarget=dns` and `proto=icmp`. The tab itself says *"All DNS requests and ICMP (pings) will be allowed"*. Post #19 asked whether `accept dns` causes a DNS leak and got no answer.

The live test ran with the tunnel down (step D2). A dummy `tun0` interface stood in for the tunnel. The firewall rule allowed the gateway address `10.0.2.2`, where the guide has the hostname of a VPN provider. 3 cleartext DNS queries (8 outbound port-53 packets) and 1 ICMP ping left `sys-net` on `eth0`. TCP port 80 and `8.8.8.8` were blocked. A strict dom0 rule that allows only the server IP leaked 0 packets. So did the reference drop-in `50-vpn-fail-closed`.

### #13749: How to set up a `sys-dns` qube

MEDIUM, LIVE-CONFIRMED on 9 December 2026 ([Trace 45](../../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt)). This is a downgrade from HIGH in the first pass. Posts #1, #17 and #119 were captured live (steps A0 to C6) and also run in the namespace model. Posts #21, #57, #92, #94 and #165 were run in the model only.

The rating is MEDIUM and not HIGH for two reasons. Stock Qubes already sends cleartext DNS to the upstream resolver, and no VPN tunnel is bypassed. But the guide's sole promise, DNS encryption, silently does nothing on 4.2 and 4.3.

The first post has about 13k views. It is a wiki post for R4.1 with `fedora-36-minimal`, last edited on 7 September 2023. It uses `iptables -t nat ... PR-QBS`, and the `PR-QBS` chain does not exist on 4.2 or 4.3.

In the live test all 3/3 probes to the Qubes DNS addresses `10.139.1.1` and `10.139.1.2` bypassed the local stand-in resolver (steps A1 to A3). The probes left `sys-net` in cleartext on `eth0`, 8 outbound port-53 packets per run. It made no difference whether `iptables` was present. A 4th probe sent straight to `8.8.8.8` also left. Post #1 never redirected that address. Replies have reported since December 2023 that these rules do not work on Qubes 4.2 (posts #44 to #51, #52, #65 and #75). The first post was never updated and still shows the old commands without a warning.

Post #17, by `qubist`, is for R4.1 with `fedora-37-minimal`. The default `fedora-44-xfce` has `iptables-nft` preinstalled. There the post failed closed (step A4): 0 packets, and DNS lookups time out. The same post leaked when `/usr/sbin/iptables` was moved away (step A5). `debian-13-xfce` has no `iptables` by default. `fedora-44-minimal` is not installed in the lab and was not checked live.

Post #119 uses `nftables` and has small reach. It protected default DNS at first (step B1). After the uplink of `sys-dns` was re-attached, Qubes rewrote `ip qubes dnat-dns`. All 3/3 default-DNS probes (8 packets) then left in cleartext again, at step B2.

Posts #57, #92, #94 and #165 also use `nftables`. They fail closed in the steady state of the model. Post #153 notes an early-boot window with `rc.local`. #165 is only the firewall-qube half of a work in progress.

Post #21 blocks default DNS in the model until a `netvm` change. After that change default DNS leaks.

With the reference drop-in `50-sys-dns-fail-closed` there were 0 leaked packets in every live step: boot, runtime migration of an open UDP socket, uplink re-attach, resolver stop and a `qubes-firewall` restart.

### #39005: Amnezia VPN, Amnezia WG, VLESS

LOW, a downgrade from MEDIUM in the first pass. No leak was found in Section 1. The evidence is the namespace model for Section 1 and source reading for the `sys-awg` section.

Post #1 has two Qubes setups.

1. The AmneziaVPN GUI app setup runs in a qube named `sys-vpn` or `sys-amnezia`. Its template is `debian-13-xfce`. It puts kill-switch rules for IPv4 and IPv6 into `/rw/config/qubes-firewall-user-script`. The rules have the form `nft add rule [ip6] qubes custom-forward oifname eth0 counter drop`. `qubes-firewall` is enabled by default on qubes that provide network. This setup failed closed (0 leaks) in the model. No security impact was demonstrated. It is a single layer only, with no dom0 rule.
2. The separate AmneziaWG CLI section (`sys-awg`) was read in the source only. Its setup runs `awg-quick up awg0` from `rc.local`. The setup also puts `1.1.1.1` into the downstream `resolv.conf`. The section has no kill switch and no dom0 rule unless the reader copies the kill switch of Section 1. It was not packet-tested end to end. It is unrated, and no security impact was demonstrated.

### #23804: IVPN app (4.2)

LOW, a downgrade from MEDIUM in the first pass. The evidence is the namespace model and source reading.

The guide's kill switch lives in `/rw/config/qubes-firewall-user-script`. It is `custom-forward oifname eth0 counter drop` for IPv4 and IPv6, and it failed closed (0 leaks) in the model. The guide also has an optional DNS DNAT rule to `9.9.9.9`. Without the kill switch, that rule sends cleartext DNS to `9.9.9.9` when the tunnel is down. The `rc.local` patch of `/opt/ivpn/etc/firewall.sh` is for DNS handover. It was not executed, because the IVPN daemon was not run.

### #38632: OpenVPN gateway (4.2, 4.3)

LOW, NOT-REPRODUCED. It was not tested live. The evidence is source reading.

The guide uses its own firewall table and dom0 rules. A lower-case `type=oneshot` lets forwarding start before the kill-switch rules take effect. That needs unusual timing to matter.

### #23694: ProtonVPN app (4.2)

LOW, a downgrade from HIGH in the first pass. The evidence is the namespace model.

The kill switch is `custom-forward oifname eth0 counter drop` for IPv4 and IPv6. It failed closed (0 leaks) in the model. The guide includes an optional DNS rule to `9.9.9.9`, explicitly titled *"Avoid DNS leaks when no killswitch"*. Without the kill switch, that rule sends cleartext DNS to `9.9.9.9` when the tunnel is down.

### #20933: nftables firewall guide (4.2)

LOW, informational. The evidence is source reading.

This is a general firewall tutorial. Its example NAT chain uses the same priority as the Qubes `dnat-dns` chain. Copying it for DNS redirection may therefore race the rule ordering.

## Guides rated informational, unrated or retracted

### #25107: Mullvad VPN app (4.3 and 4.2)

LOW, informational. With the kill switch, the model showed no leak.

The guide includes a kill switch for IPv4 and IPv6, `custom-forward oifname eth0 counter drop`, and notes that `qvm-firewall` is stronger. In the model, with the kill switch enabled, 0 packets leaked across both tunnel-down events that were tested. These were a disconnect and a lost tunnel without a DNS change. An uplink re-attach was not run. Without the optional kill switch, traffic leaks when disconnected. Mullvad's own app firewall was not modeled.

### #4244: PSA: VPN for Dummies, now `qubes-tunnel`

Not a leak. It is a usability break on 4.3, found in the model.

Post #1 points to `QubesOS-contrib/qubes-tunnel` at commit `3085492`. Its RPM and DEB packages both require `iptables`. On R4.3 with `iptables-nft`, `tunnel-restrict-firewall` sets the forward chain of the IPv4 filter table to a drop policy. It adds no accept rule for `tun+`, because `QBS-FORWARD` no longer exists. So nothing is forwarded even with the tunnel up (0 leaks).

From source reading: in post #5 the same author recommends NetworkManager plus GUI firewall settings instead. That setup has the DNS and ping exceptions demonstrated live for #3354. Post #28 asks about DNS leaks and gets no answer.

### #21172: Mullvad WireGuard (4.2 and 4.1)

Not rated. No security impact was demonstrated end to end.

The guide targets `fedora-38 (or later)`. The live template check in Trace 45 (its section 0) found that the default `fedora-44-xfce` preinstalls `iptables-nft-1.8.11-13.fc44`. So `iptables -I FORWARD -o eth0 -j DROP` fails closed when the tunnel is down, while `PR-QBS` fails. That breaks default Qubes DNS even with the tunnel up. On Fedora this is a LOW note about usability and about having a single layer.

The default `debian-13-xfce` has no `iptables` binary installed. The trace shows `un iptables <none>` for it. In a model of `qubes-firewall-user-script` alone, without `iptables`, the tunnel-down case leaked. But the guide specifies Fedora, and its Mullvad `wg-quick` profile also invokes `iptables` (post #5). That profile was not run end to end.

### #26528: Mullvad VPN setup (privsec.dev)

Not rated.

The guide relies primarily on the Lockdown mode of the Mullvad app, which can't be run in the lab without an account and a daemon. Its optional layer is `nft add rule [ip6] qubes custom-forward oifname eth0 counter drop`. That layer failed closed (0 leaks) in the model.

### #19061: Configuring a ProxyVM VPN gateway

Retracted in the second pass. The guide is explicitly for Qubes 4.1 only and points to #38632. On 4.3 its setup fails and blocks traffic instead of leaking.

### #19072: Anonymizing your MAC address

Informational. The guide is accurate for Qubes 4.3. It changes the MAC address at every boot, as documented.

## Checked and not a leak bug

### #20438: VLESS obfuscation VPN

The guide locks the VPN qube down in dom0 to the server address. It explicitly deletes both the DNS and the ICMP rule, with `qvm-firewall vless del --rule-no 1` run twice. It failed closed (0 packets) in the model when `sing-box` stopped and after an uplink re-attach.

### #19004: Tailscale setup

A mesh network client without an exit node and without an anonymity claim. Direct internet access is intended.

### #19902: Transparent proxy qube (4.1 and 4.2)

The first-pass claim is retracted. It had missed a separate section of the guide, *"For Qubes R4.2"*, which uses `nftables`. That section stands next to three strict `qvm-firewall` rules in dom0:

- `drop dns`
- `drop icmp`
- `drop`

The guide was re-tested in two independent R4.3 model harnesses, for IPv4 and IPv6, with the dom0 rules and with the in-qube rules alone. 0 packets leaked across a service stop and an uplink re-attach, and across all tested phases.

### Five more guides, checked from source only

These guides don't set up Linux forwarding or DNS redirection, so this audit found no leak surface of that kind in them.

| Guide | Views |
|---|---:|
| #19014, a pointer to Whonix | 13,037 |
| #31973, an OpenBSD `sys-net` using `pf` | 10,861 |
| #10874, Wi-Fi OPSEC | 7,778 |
| #2522, tinyproxy over `qubes.ConnectTCP` with `networking none` | 6,238 |
| #8039, VPN timezone | 4,542 |

## A note on the earlier Trace 01 capture

[`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) (lines 92 to 108) contains a step labeled with guide #21172. The trace does not record the script body. The step shows that `qubes-firewall` stays `active` when a user script exits non-zero (see [the firewall advisory](../02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md)). It does not show guide #21172 on its stated Fedora template, where `iptables-nft` is preinstalled.

## What a safe VPN qube or `sys-dns` qube needs

A VPN qube needs two independent layers.

1. A dom0 firewall rule on the VPN qube. It allows only the IP address, protocol and port of the VPN server, and it has no `dns` and no `icmp` line. Apply it with the VPN qube shut down, because `qvm-firewall reset` briefly allows everything.
2. A fail-closed kill switch inside the qube, loaded before forwarding begins. Use either the template systemd unit in [WORKAROUNDS.md, section 8](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) or the file `/rw/config/qubes-firewall.d/50-vpn-fail-closed`. The file needs no template edit unless `custom-persist` is enabled, as [section 21B][wa21b] of WORKAROUNDS.md says. Restart the VPN qube after installing either one. Check the systemd unit as [section 8, step 3][wa8s3] says, and the file with `sudo nft list table inet vpn-failclosed`.

The network-namespace model showed two more behaviors of `50-vpn-fail-closed`:

- It stages an unconditional guard table before the `$VPN_IF` rules. The guard covers `iifgroup 2` and `oifgroup 2`. So a bad interface name of more than 15 characters still fails closed.
- When it is loaded into a running qube, it forgets existing forwarded connections, so that they can't keep using the Qubes `qubes-accel` fast path. It keeps the VPN client's own connection to its server. With many open connections the forgetting takes seconds, and during that time they can still send.

A `sys-dns` qube needs the following. The full procedure, with its packet check, is in [section 21A][wa21a] of WORKAROUNDS.md.

1. Remove the old redirect lines from `/rw/config/rc.local`. Those are the `iptables` or `dnat-dns` lines of the guide. Make sure that your encrypting resolver listens on `127.0.0.1:53`.
2. Place the file `/rw/config/qubes-firewall.d/50-sys-dns-fail-closed` in the DNS qube and make it executable (`chmod +x`). If `sys-dns` is a named disposable, place it in its disposable template. If `custom-persist` is enabled, install it in `/etc/qubes/qubes-firewall.d/` of the template instead, as [section 21A][wa21a] says.
3. Restart `sys-dns`.
4. Verify with `sudo nft list table inet sysdns-failclosed`. Then repeat the `tcpdump` check of section 21A in `sys-net`: no cleartext DNS packets from the app qubes should leave it.
5. Keep `sys-firewall` between `sys-dns` and the app qubes. The chain is then `sys-net <- sys-dns <- sys-firewall <- app qubes`. The per-qube firewall rules in `sys-firewall` then continue to govern DNS access.

## Code execution: what was checked

The analysis covers bugs in the firewall, in `conntrack` handling, in IPv6 RDNSS, in a `sys-dns` qube and in VPN kill switches. Some of them can let unwanted network packets through when a rule or a tunnel changes. The analysis found that none of these bugs corrupts CPU memory or hijacks an instruction pointer. It classifies them as Class A2, with `PC_CONTROLLED = 0` on the tested paths before and after mitigation. The class covers memory-safe Python 3, scripts with fixed arguments and the declarative virtual registers of `nf_tables` in the kernel.

<details>
<summary>How the code-execution checks were run</summary>

Four checks confirm 0 shell or code executions and `PC_CONTROLLED = 0`, both before and after mitigation:

- static analysis of the Python syntax tree with `py_ast_boundary_check.py`
- `bash -n` and `sh -n` checks, which include [`50-sys-dns-fail-closed` and `50-vpn-fail-closed`](reference/README.md)
- inspection of the netlink bytecode against `nft_do_chain()` of Linux 6.18, which uses only the data registers `NFT_REG_VERDICT` and `NFT_REG_1..4`
- adversarial `pytest` harnesses for command injection

</details>

The proof notes are in two files, [one for the firewall and VPN rules](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) and [one for the later advisories and the reference scripts](../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md). There is a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json), and [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
```

[review3]: ../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md
[upstream]: ../UPSTREAM-STATUS.md
[wa8s2]: ../WORKAROUNDS.md#step-2-two-layers-that-fail-closed
[wa8s3]: ../WORKAROUNDS.md#step-3-check-that-it-worked
[wa21a]: ../WORKAROUNDS.md#a-user-created-sys-dns-qube-13749-am-i-affected-fail-closed-fix-and-verification
[wa21b]: ../WORKAROUNDS.md#b-no-template-edit-vpn-kill-switch-drop-in-50-vpn-fail-closed
[ledger2]: ../../verification/adversarial-review/07-second-pass-hostile-review.md
[g35168]: https://forum.qubes-os.org/t/35168
[g19141]: https://forum.qubes-os.org/t/19141
[g3354]: https://forum.qubes-os.org/t/3354
[g13749]: https://forum.qubes-os.org/t/13749
[g39005]: https://forum.qubes-os.org/t/39005
[g23804]: https://forum.qubes-os.org/t/23804
[g38632]: https://forum.qubes-os.org/t/38632
[g23694]: https://forum.qubes-os.org/t/23694
[g20933]: https://forum.qubes-os.org/t/20933
[g25107]: https://forum.qubes-os.org/t/25107
[g4244]: https://forum.qubes-os.org/t/4244
[g21172]: https://forum.qubes-os.org/t/21172
[g26528]: https://forum.qubes-os.org/t/26528
[g19061]: https://forum.qubes-os.org/t/19061
[g19072]: https://forum.qubes-os.org/t/19072
[g20438]: https://forum.qubes-os.org/t/20438
[g19004]: https://forum.qubes-os.org/t/19004
[g19902]: https://forum.qubes-os.org/t/19902

Models used: reviews by Claude Fable 5.2 in all three passes and by Gemini 4 Carbon in the second and third, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [first-pass review][review3], the [second-pass ledger][ledger2] and the [report of the third pass](../../verification/verified-patches/expansion/coverage-ledgers/e5-forum-guides-23topics-report.md) record these models. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
