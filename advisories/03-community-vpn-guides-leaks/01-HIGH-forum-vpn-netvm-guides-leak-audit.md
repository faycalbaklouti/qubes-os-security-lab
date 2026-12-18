# Four widely used Qubes Forum VPN guides: what each one does and where it can leak

Two of four widely used VPN guides from the Qubes Forum let traffic leave outside the VPN tunnel in live tests. With one guide, changing the VPN qube's net qube undid its kill switch. With the other, the graphical firewall method let DNS queries and a ping out while the tunnel was stopped. The third guide was not tested live, and the fourth is for Qubes 4.1 only.

These are not Qubes bugs. They are gaps between what a guide sets up and what a reader may assume it protects. If your VPN qube comes from a forum guide, test it with [WORKAROUNDS.md, section 8](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch). The fail-closed setup in [section 8, step 2 of WORKAROUNDS.md][wa8s2] gave 0 leaked lines in every tunnel-down test.

| About this audit | Details |
|---|---|
| What this is | A reading of four community guides against the networking code in Qubes 4.3. |
| Highest rating that survived review | HIGH for one guide (#35168, the network-namespace kill switch), confirmed live in the second pass. The others are MEDIUM, LOW, or retracted for Qubes 4.3. |
| How it was proven | First pass: source reading of the guides and of `qubes-core-agent-linux`. Second pass, on 30 November 2026: guides #35168 and #19141 were set up in the live lab, and their leaks were captured with `tcpdump` in `sys-net` (traces 05 to 08). #38632 was not tested live. One general Qubes behavior that affects kill switches was also captured live and is described at the end. |
| Hostile review | First pass: the third review ([`verification/03`][review3], section 2). Second pass: both reviewers for all four guides. The decisions are in the [second-pass ledger][ledger2], rows VPN-35168, VPN-19141, VPN-38632 and VPN-19061. |
| Upstream status, checked 18 December 2026 | Guide #35168 is unchanged since July 2025. A courtesy note for its forum thread is drafted, and on 17 December 2026 the owner of this audit decided to post it ([upstream status][upstream]). |

## Summary

| Guide and rating after review | What happens |
|---|---|
| [#35168][g35168] WireGuard with a network-namespace kill switch. 1,735 views. HIGH, LIVE-CONFIRMED (trace 05). | Changing the VPN qube's net qube undid the kill switch in the live test. A `sys-firewall` restart was not tested. |
| [#19141][g19141] WireGuard VPN setup (4.2 and 4.3). 37,589 views. MEDIUM, LIVE-CONFIRMED for the GUI method (traces 06, 07). | The graphical firewall method lets DNS and ping out when the tunnel is down. The guide says so and also gives a strict command-line method. |
| [#38632][g38632] OpenVPN gateway (4.2, 4.3). 4,088 views. LOW, NOT-REPRODUCED (source reading only, not tested live). | A one-letter mistake in a systemd unit lets forwarding start before the kill-switch rules take effect. Otherwise it is the strongest of the four: its own firewall table in the VPN qube is backed by dom0 firewall rules that allow only the VPN server. |
| [#19061][g19061] Configuring a ProxyVM VPN gateway. 27,165 views. RETRACTED for Qubes 4.3. | The first line of the guide says it is for Qubes 4.1 only and points to #38632. Its commands do not work on 4.2 or 4.3. |

## Guide by guide

### #35168: WireGuard with a network-namespace kill switch

| Question | Answer |
|---|---|
| What the guide does | It runs WireGuard so that forwarded traffic can only leave through the tunnel interface. |
| What it does not cover | When the VPN qube's uplink interface is re-attached, Qubes runs its normal interface set-up again, and that set-up replaces the default route. This happens when `sys-firewall` restarts or when you change the net qube that the VPN qube uses. Traffic then follows the new route outside the tunnel until the VPN qube is restarted. |
| How sure this is | Read in the source: `network/setup-ip` replaces the default route when the uplink service restarts. The second pass confirmed it live for a change of the net qube, not for a `sys-firewall` restart. After a change to `sys-net` and back, 154 and 116 lines of DNS, TCP and ping traffic leaked in `sys-net`, and 0 with the fix below ([trace 05][trace05]). |
| What to do | In dom0, stop Qubes from installing a default route in that qube: `qvm-service sys-vpn disable-default-route on`. Add the dom0 firewall layer from [section 8, step 2 of the workarounds page][wa8s2]. Then test. |

### #19141: WireGuard VPN setup (4.2 and 4.3)

| Question | Answer |
|---|---|
| What the guide does | It offers two ways to restrict the VPN qube in dom0. The command-line way (`qvm-firewall sys-vpn reset`, `add accept dsthost=<VPN IP>`, `del --rule-no 0`) leaves a single rule that allows only the VPN server. An optional section adds a kill switch inside the VPN qube for both IPv4 and IPv6. |
| What it does not do | The graphical way ("Limit outgoing connections to") keeps the built-in exceptions for DNS and ping. The guide states this next to the instructions. If you stop there, DNS queries and pings from qubes behind the VPN qube go out unencrypted whenever the tunnel is down. |
| How sure this is | Confirmed live for the graphical method only. With the tunnel stopped, DNS queries and a ping leaked (37 lines). TCP did not leak. The guide's strict command-line method leaked nothing. Traces [06][trace06], [07][trace07], [08][trace08]. |
| Refuted | An earlier claim that this guide leaks IPv6. Its dom0 firewall step drops IPv6, and IPv6 is off by default in Qubes. |
| What to do | Shut down the VPN qube first, because `reset` briefly allows all traffic. Then use the command-line method, and check that `qvm-firewall sys-vpn list` shows no `dns` and no `icmp` line. |

### #38632: OpenVPN gateway (4.2, 4.3)

| Question | Answer |
|---|---|
| What the guide does | It creates its own `inet` firewall table in the VPN qube. The table drops forwarded traffic to and from the uplink for IPv4 and IPv6, handles DNS, and limits the qube's own traffic to the VPN program. The guide also sets dom0 firewall rules that allow only the VPN server. |
| What goes wrong | Its systemd unit says `type=oneshot` with a lower-case `t`. systemd ignores that line and treats the unit as a simple service. So boot does not wait for the kill-switch script, which also sleeps for two seconds. For the same reason a failing script does not stop boot. |
| How much it matters | Little, so the rating is LOW. A leak needs a qube behind the VPN qube that is already running during early boot, and no dom0 rules. With the guide's dom0 rules in place the window is covered. This guide was not tested live. |
| Refuted | An earlier claim that this guide leaks IPv6. |
| What to do | Write `Type=oneshot` with a capital `T`. Add `RequiresMountsFor=/rw`, because the script lives under `/rw/config`. |

### #19061: Configuring a ProxyVM VPN gateway

| Question | Answer |
|---|---|
| What the guide does | It uses the older `iptables` chains that Qubes 4.1 had. |
| Why it was retracted | The second review pass retracted it. Its first line says it applies to Qubes 4.1 only and sends 4.2 and 4.3 users to #38632. On 4.2 and 4.3 the chain it edits does not exist, so its DNS redirection is not installed. On 4.3 its setup fails and blocks traffic instead of leaking. |
| What to do | Follow the guide's own advice and use #38632. |

## One general Qubes behavior that affects every kill switch

Qubes speeds up forwarding by handing established connections to a fast path. A drop rule that you add later does not stop a connection that is already on that fast path.

In a live capture, a test qube kept sending one UDP packet every quarter second. A drop rule for the uplink was then added by hand in the firewall qube. All 28 packets still left `sys-net`, and the rule's counter stayed at 0. See [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 110-165.

Review rated this LOW. Only connections that were already leaving unprotected are affected. Qubes normally clears such connections when the firewall rules of a qube change, but [07-MEDIUM][a07] shows cases where it doesn't. The fast path matters when a kill switch is loaded after traffic has started. After loading kill-switch rules by hand, clear existing connections with `sudo conntrack -F`. Check first that the tool is there with `command -v conntrack`.

DNS flows on UDP or TCP port 53 that stay open can keep reaching an earlier upstream resolver. This happens across VPN connects and disconnects, or after `dnat-dns` switches to `drop`. See [Advisory 49, section 4](../02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#4-a-netvm-or-vpn-qube-can-keep-sending-one-dns-flow-to-the-old-resolver-after-its-dns-servers-change).

## Where the details are

- The other guides, ranked by views: [`02-HIGH-popular-forum-netvm-guides-ranked-by-views.md`](02-HIGH-popular-forum-netvm-guides-ranked-by-views.md).
- Original first-pass audit notes: [`audit/phase2/vpn-netvm-leaks.md`](../../audit/phase2/vpn-netvm-leaks.md).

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

[review3]: ../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md
[upstream]: ../UPSTREAM-STATUS.md
[wa8s2]: ../WORKAROUNDS.md#step-2-two-layers-that-fail-closed
[a07]: ../01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md
[ledger2]: ../../verification/adversarial-review/07-second-pass-hostile-review.md
[g35168]: https://forum.qubes-os.org/t/35168
[g19141]: https://forum.qubes-os.org/t/19141
[g38632]: https://forum.qubes-os.org/t/38632
[g19061]: https://forum.qubes-os.org/t/19061
[trace05]: ../../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt
[trace06]: ../../traces/06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt
[trace07]: ../../traces/07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt
[trace08]: ../../traces/08-live-vpn-guide-19141-strict-command-line-method.txt

Models used: first-pass review by Claude Fable 5.2 ([review][review3]), review of the four guide claims in the second pass by Claude Fable 5.2 and Gemini 4 Carbon, as the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md) records. Text by Claude Fable 5.2, with edits by Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
