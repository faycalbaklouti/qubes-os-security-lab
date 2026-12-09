# Four widely used Qubes Forum VPN guides: what each one does and where it can leak

> **Second review pass and live lab (30 November 2026).** Results per guide, from `tcpdump` in sys-net:
>
> - **#35168 (namespace kill switch): LIVE-CONFIRMED.** After the VPN qube's net qube was changed to sys-net and back, client traffic left outside the tunnel: 154 and 116 leaked lines (DNS queries, TCP connection attempts, ping). With `qvm-service sys-vpn disable-default-route on` plus WORKAROUNDS.md section 2: 0. [Trace 05](../../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt)
> - **#19141 (WireGuard, 4.2 and 4.3): LIVE-CONFIRMED for the GUI firewall method only.** With the tunnel stopped, DNS queries and a ping leaked (37 lines; TCP did not leak). The guide's strict command-line method leaked nothing. Traces [06](../../traces/06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt), [07](../../traces/07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt), [08](../../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)
> - **#38632 (OpenVPN): NOT-REPRODUCED.** Not tested live in this pass.
> - **#19061: RETRACTED.** The guide is for Qubes 4.1 only; on 4.3 its setup fails and blocks traffic instead of leaking.
>
> The fail-closed setup in [WORKAROUNDS.md](../WORKAROUNDS.md), section 2, gave 0 leaked lines in every tunnel-down test. Decisions: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **What this is** | A reading of four community guides against the networking code in Qubes 4.3. These are not Qubes bugs. They are gaps between what a guide sets up and what a reader may assume it protects. |
| **Highest rating that survived review** | HIGH for one guide (#35168, the network-namespace kill switch), confirmed live in the second pass. The others are MEDIUM, LOW, or retracted for Qubes 4.3. |
| **How it was proven** | First pass: source reading of the guides and of `qubes-core-agent-linux`. Second pass: guides #35168 and #19141 were set up in the live lab and their leaks captured with `tcpdump` in sys-net (traces 05 to 08); #38632 was not tested live. One general Qubes behaviour that affects kill switches was also captured live and is described at the end. |
| **Hostile review** | Third review ([`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md), section 2), in the first pass. Second pass: both reviewers for all four guides; decisions in the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md) (rows VPN-35168, VPN-19141, VPN-38632, VPN-19061). |
| **Test your own setup** | [WORKAROUNDS.md, section 8](../WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) |

## Summary

| Guide | Views | After review | In one sentence |
|---|---:|---|---|
| [#35168](https://forum.qubes-os.org/t/35168) WireGuard with a network-namespace kill switch | 1,735 | HIGH, LIVE-CONFIRMED (trace 05) | Changing the VPN qube's network qube undid the kill switch in the live test. A `sys-firewall` restart was not tested. |
| [#19141](https://forum.qubes-os.org/t/19141) WireGuard VPN setup (4.2 and 4.3) | 37,589 | MEDIUM, LIVE-CONFIRMED for the GUI method (traces 06, 07) | The graphical firewall method lets DNS and ping out when the tunnel is down. The guide says so and also gives a strict command-line method. |
| [#38632](https://forum.qubes-os.org/t/38632) OpenVPN gateway (4.2, 4.3) | 4,088 | LOW, NOT-REPRODUCED (not tested live) | A one-letter mistake in a systemd unit makes the kill switch load slightly late at boot. Otherwise the strongest of the four. |
| [#19061](https://forum.qubes-os.org/t/19061) Configuring a ProxyVM VPN gateway | 27,165 | RETRACTED for Qubes 4.3 | The guide's first line says it is for Qubes 4.1 only and points to #38632. Its commands do not work on 4.2 or 4.3. |

## Guide by guide

### #35168: WireGuard with a network-namespace kill switch

- **What the guide does:** it runs WireGuard so that forwarded traffic can only leave through the tunnel interface.
- **What it does not cover:** when the uplink interface of the VPN qube is re-attached, Qubes runs its normal interface set-up again, and that set-up replaces the default route. This happens when `sys-firewall` restarts or when you change the VPN qube's network qube. Traffic then follows the new route outside the tunnel until the VPN qube is restarted.
- **How sure are we:** read in the source (`network/setup-ip` replaces the default route when the uplink service restarts). Confirmed live in the second pass: after the VPN qube's network qube was changed to sys-net and back, 154 and 116 lines leaked in sys-net, and 0 with the fix below ([trace 05](../../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt)). A `sys-firewall` restart was not tested.
- **What to do:** in dom0, stop Qubes from installing a default route in that qube: `qvm-service sys-vpn disable-default-route on`. Add the dom0 firewall layer from the workarounds page. Then test.

### #19141: WireGuard VPN setup (4.2 and 4.3)

- **What the guide does:** it offers two ways to restrict the VPN qube in dom0. The command-line way (`qvm-firewall sys-vpn reset`, `add accept dsthost=<VPN IP>`, `del --rule-no 0`) leaves a single rule that allows only the VPN server. An optional section adds a kill switch inside the VPN qube for both IPv4 and IPv6.
- **What it does not do:** the graphical way ("Limit outgoing connections to") keeps the built-in exceptions for DNS and ping. The guide states this next to the instructions. If you stop there, DNS queries and pings from qubes behind the VPN qube go out unencrypted whenever the tunnel is down.
- **Refuted:** an earlier claim that this guide leaks IPv6. Its dom0 firewall step drops IPv6, and IPv6 is off by default in Qubes.
- **What to do:** use the command-line method, then check that `qvm-firewall sys-vpn list` shows no `dns` and no `icmp` line.

### #38632: OpenVPN gateway (4.2, 4.3)

- **What the guide does:** it creates its own `inet` firewall table in the VPN qube that drops forwarded traffic to and from the uplink for IPv4 and IPv6, handles DNS, and limits the qube's own traffic to the VPN program. It also sets dom0 firewall rules that allow only the VPN server.
- **What goes wrong:** its systemd unit says `type=oneshot` with a lower-case `t`. systemd ignores that line and treats the unit as a simple service, so boot does not wait for the kill-switch script, which also sleeps for two seconds. For the same reason a failing script does not stop boot.
- **How much it matters:** little. A leak needs a qube behind the VPN qube that is already running during early boot, and no dom0 rules. With the guide's dom0 rules in place the window is covered. LOW.
- **Refuted:** an earlier claim that this guide leaks IPv6.
- **What to do:** write `Type=oneshot` with a capital `T`, and add `RequiresMountsFor=/rw`, because the script lives under `/rw/config`.

### #19061: Configuring a ProxyVM VPN gateway

- **What the guide does:** it uses the older `iptables` chains that Qubes 4.1 had.
- **Retracted in the second review pass:** its first line says it applies to Qubes 4.1 only and sends 4.2 and 4.3 users to #38632. On 4.2 and 4.3 the chain it edits does not exist, so its DNS redirection is not installed.
- **What to do:** follow the guide's own advice and use #38632.

## One general Qubes behaviour that affects every kill switch

Qubes speeds up forwarding by handing established connections to a fast path. A drop rule that you add later does not stop a connection that is already on that fast path.

This was captured live: a test qube kept sending one UDP packet every quarter second; a drop rule for the uplink was then added by hand in the firewall qube; all 28 packets still left `sys-net`, and the rule's counter stayed at 0. See [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 110-165.

Review rated this LOW, because only connections that were already leaving unprotected are affected, and Qubes's own per-qube rules do clear such connections when they change. It matters when a kill switch is loaded after traffic has started. After loading kill-switch rules by hand, clear existing connections with `sudo conntrack -F`. Check first that the tool is there with `command -v conntrack`. For the related case where persistent UDP/TCP port-53 DNS flows keep reaching an earlier upstream resolver across VPN connects/disconnects or `dnat-dns` `drop`, see [Advisory 49 §4](../02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#4-a-netvm-or-vpn-qube-can-keep-sending-one-dns-flow-to-the-old-resolver-after-its-dns-servers-change).

## Where the details are

- The other guides, ranked by views: [`02-HIGH-popular-forum-netvm-guides-ranked-by-views.md`](02-HIGH-popular-forum-netvm-guides-ranked-by-views.md).
- Original first-pass audit notes: [`audit/phase2/vpn-netvm-leaks.md`](../../audit/phase2/vpn-netvm-leaks.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3, fixed-argv scripts, & declarative kernel `nf_tables` virtual registers — structurally `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: firewall, `conntrack`, IPv6 RDNSS, and VPN kill-switch bugs can let unwanted network packets through when unpatched, but they never execute attacker code or control `RIP`. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms **`0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls** (`nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays). Isolated-namespace `nft --debug=netlink -c` verification against Linux 6.18 `nft_do_chain()` proves all emitted rules write solely to virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4` with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) (JSON verdict: [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
  ```

