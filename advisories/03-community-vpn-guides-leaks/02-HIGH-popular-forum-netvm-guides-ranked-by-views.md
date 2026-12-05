# Popular Qubes Forum network guides: 15 audited, ranked, with what each really does

> **Second review pass and live lab (30 November 2026).** Results per guide, from `tcpdump` in sys-net:
>
> - **#35168 (namespace kill switch): LIVE-CONFIRMED.** After the VPN qube's net qube was changed to sys-net and back, client traffic left outside the tunnel: 154 and 116 leaked lines (DNS queries, TCP connection attempts, ping). With `qvm-service sys-vpn disable-default-route on` plus WORKAROUNDS.md section 2: 0. [Trace 05](../../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt)
> - **#19141 (WireGuard, 4.2 and 4.3): LIVE-CONFIRMED for the GUI firewall method only.** With the tunnel stopped, DNS queries and a ping leaked (37 lines; TCP did not leak). The guide's strict command-line method leaked nothing. Traces [06](../../traces/06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt), [07](../../traces/07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt), [08](../../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)
> - **#38632 (OpenVPN): NOT-REPRODUCED.** Not tested live in this pass.
> - **#19061: RETRACTED.** The guide is for Qubes 4.1 only; on 4.3 its setup fails and blocks traffic instead of leaking.
>
> The fail-closed setup in [WORKAROUNDS.md](../WORKAROUNDS.md), section 2, gave 0 leaked lines in every tunnel-down test. Decisions: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).
>
> The other guides on this page were reviewed from their text only and were not tested live.

| | |
|---|---|
| **What this is** | A reading of the most viewed community guides for VPN, DNS, proxy and related network qubes against Qubes 4.3. These are not Qubes bugs. |
| **How many** | 15 guides audited, with **208,414** views together (#35168's 1,735 views were read from the forum in the second pass). Views are not installations. |
| **Highest rating that survived review** | HIGH for #35168, confirmed live in the second pass. #13749 was rated HIGH in the first pass from source reading only and was not re-reviewed in the second pass. |
| **How it was proven** | First pass: source reading of saved copies of the guides. Second pass: #35168 and #19141 were tested live (traces 05 to 08), and #38632 and #19061 were re-reviewed by both reviewers. The other 11 guides were not re-reviewed in the second pass: source reading only, no security impact demonstrated. |
| **Hostile review** | Third review ([`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md), section 2). Of its 18 verdict rows, 3 are refuted, 8 downgraded and 7 confirmed, 5 of those with caveats (first pass). Second pass: see the note above and the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). |
| **Test your own setup** | [WORKAROUNDS.md, section 8](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) |

Source: the guides category of the forum sorted by views, <https://forum.qubes-os.org/c/guides/14?ascending=false&order=views>, read on 2026-11-29. The saved catalog has 27 guides with 302,598 views in total; the 15 below are the ones about network qubes that were audited in detail.

## Guides with a problem found in the first pass, most serious first

Only #35168 and #19141 were confirmed live, in the second pass. The guides marked "not re-reviewed" come from the first pass's source reading only; no security impact was demonstrated for them.

| Guide | Views | After review | What the guide does, and what is missing | How sure |
|---|---:|---|---|---|
| [#13749](https://forum.qubes-os.org/t/13749) How to set up a `sys-dns` qube | 12,928 | HIGH in the first pass; not re-reviewed | Redirects DNS to an encrypting resolver using `iptables` chains from older Qubes releases. On 4.2 and 4.3 those chains do not exist, so Qubes's own DNS forwarding stays active and queries can bypass the encrypting resolver without any error. | Plausible from source. The guide dates from the Fedora 36 era. Not captured. |
| [#35168](https://forum.qubes-os.org/t/35168) WireGuard with a network-namespace kill switch | 1,735 | HIGH, LIVE-CONFIRMED (trace 05) | Kill switch is undone when the uplink is re-attached, until the VPN qube restarts. Details in [the four-guide audit](01-HIGH-forum-vpn-netvm-guides-leak-audit.md). | Captured live in the second pass (trace 05). |
| [#19141](https://forum.qubes-os.org/t/19141) WireGuard VPN setup (4.2 and 4.3) | 37,589 | MEDIUM, LIVE-CONFIRMED for the GUI method (traces 06, 07) | Offers a strict command-line firewall method and a graphical one. The graphical one lets DNS and ping out when the tunnel is down, and the guide says so. | Confirmed from the guide text. |
| [#39005](https://forum.qubes-os.org/t/39005) Amnezia VPN, Amnezia WG, VLESS | 5,558 | MEDIUM in the first pass; not re-reviewed | Has one protection layer, inside the VPN qube: a forward drop for IPv4 and IPv6, which also stops forwarded DNS. It sets no dom0 firewall rule, so nothing backs that layer up if it fails to load. | Confirmed from the guide text. |
| [#23804](https://forum.qubes-os.org/t/23804) IVPN app (4.2) | 4,397 | MEDIUM in the first pass; not re-reviewed | Has an IPv4 and IPv6 kill switch. It patches the VPN app's firewall script from a start-up script, late in boot, and ignores errors from that step. | Confirmed with caveats. |
| [#38632](https://forum.qubes-os.org/t/38632) OpenVPN gateway (4.2, 4.3) | 4,088 | LOW, NOT-REPRODUCED (not tested live) | Strong design with its own firewall table and dom0 rules. A lower-case `type=oneshot` makes the kill switch load slightly late at boot. | Confirmed. Needs unusual timing to matter. |
| [#23694](https://forum.qubes-os.org/t/23694) ProtonVPN app (4.2) | 20,778 | LOW in the first pass; not re-reviewed | Includes an optional rule that sends DNS to a public resolver. The guide labels that rule as being for use without the kill switch. | Downgraded from HIGH. |
| [#19902](https://forum.qubes-os.org/t/19902) Transparent proxy qube (4.1, 4.2) | 4,872 | LOW in the first pass; not re-reviewed | Its dom0 rules drop DNS and ping and allow only the proxy. Its in-qube commands use the older chains, so on 4.2 and 4.3 things stop working instead of leaking. | Downgraded from HIGH. |
| [#20933](https://forum.qubes-os.org/t/20933) nftables firewall guide (4.2) | 7,398 | LOW, informational, in the first pass; not re-reviewed | A general firewall tutorial. Its example chain has the same priority as Qubes's DNS chain, so copying it for DNS redirection may not behave as expected. | Confirmed. |

## Guides that were downgraded without a rating

These were downgraded in the first pass and not re-reviewed in the second pass, except #19061, which the second pass retracted.

| Guide | Views | What the review found |
|---|---:|---|
| [#25107](https://forum.qubes-os.org/t/25107) Mullvad VPN app (4.3 and 4.2) | 23,678 | The guide **does** include a kill switch for IPv4 and IPv6 inside the VPN qube, and tells readers that a dom0 firewall rule is stronger. An earlier claim that it has no IPv6 kill switch was false. Its DNS helper script points DNS back at the normal Qubes resolvers when the app is disconnected. With the guide's kill switch in place those queries are dropped; without it, they leave unencrypted like all other traffic. The guide **does not** set a dom0 firewall rule itself. A concern that the script could stop noticing changes to `resolv.conf` was not demonstrated. |
| [#21172](https://forum.qubes-os.org/t/21172) Mullvad WireGuard (4.2 and 4.1) | 8,963 | The guide's firewall script uses `iptables` commands. On 4.2 and 4.3 the two lines that drop forwarded traffic on the uplink run first and **do** take effect when the `iptables` command is installed. The later lines that redirect DNS to the VPN's resolver fail, because the chain they name no longer exists, so DNS stops working instead of leaking. The script **does not** stop at the first error. A full leak would need the `iptables` command to be missing, and that case was not verified. |
| [#19061](https://forum.qubes-os.org/t/19061) Configuring a ProxyVM VPN gateway | 27,165 | Retracted in the second pass: the guide's first line says it is for Qubes 4.1 only and points to #38632, and on 4.3 its setup fails and blocks traffic instead of leaking. |
| [#19072](https://forum.qubes-os.org/t/19072) Anonymizing your MAC address | 16,482 | Informational. The finding only restated what the guide already explains, and the guide's configuration does change the address at every boot. |

## Checked and not a leak bug

| Guide | Views | Why the earlier claim was wrong |
|---|---:|---|
| [#20438](https://forum.qubes-os.org/t/20438) VLESS obfuscation VPN | 27,657 | The start-up ordering that was criticised belongs to the remote server's service file, not to the qube. The guide **does** lock the qube down in dom0: it limits outgoing connections to the server's address and port, then removes the DNS and ping exceptions with `qvm-firewall`. |
| [#19004](https://forum.qubes-os.org/t/19004) Tailscale setup | 5,126 | Tailscale here is a mesh network client. The guide does not set up an exit node and makes no anonymity claim. Direct connections to the internet are how it is meant to work. |

One further claim was refuted: that guides #19141 and #38632 leak IPv6. Both drop it.

## A note on the live capture

The live trace contains a step labelled with guide #21172 ([`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 92-108). The trace does not record the script that was run for that step, so it is not proof about the guide itself, and the review found that the guide as written still installs its drop rules when `iptables` is present. What the step does show is a Qubes behaviour: after a user firewall script that failed to install its kill switch, `qubes-firewall` still reported `active` and nothing was blocked. One test packet and an HTTP request got out. Review rated that behaviour LOW, because the script is the administrator's own. The firewall patch changes it; see [the firewall advisory](../02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) for the trade-off.

## What a safe VPN qube needs

Whatever guide you follow, check that you end up with both of these:

1. **A dom0 firewall rule on the VPN qube** that allows only the VPN server's address, protocol and port, with no `dns` and no `icmp` line. This is enforced outside the VPN qube, so it holds even if the VPN qube misbehaves.
2. **A kill switch inside the VPN qube** that drops forwarded traffic on the uplink for IPv4 and IPv6, and that is loaded before the qube starts forwarding (and note [Advisory 49 §4](../02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#4-a-netvm-or-vpn-qube-can-keep-sending-one-dns-flow-to-the-old-resolver-after-its-dns-servers-change) for flushing persistent UDP/TCP port-53 `conntrack` entries when DNS resolvers switch across VPN connects/disconnects).

Then test it. Commands for both layers and for the test are in [WORKAROUNDS.md, section 8](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch).

Original first-pass audit notes: [`audit/phase2/top-forum-netvm-guides-leaks.md`](../../audit/phase2/top-forum-netvm-guides-leaks.md).
