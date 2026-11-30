> Correction (maintainer, 30 November 2026): #35168 has 1,735 views, so it is not one of the most-viewed guides; #19141 (37,589 views) is.

> Published copies of the traces named on this page: `traces/B-35168-netns-reattach.*` is 05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change (`../../../../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt`), `traces/A-19141-gui-method.*` is 06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped (`../../../../traces/06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt`), `traces/A-19141-gui-after-reboot.*` is 07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart (`../../../../traces/07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt`), `traces/A-19141-cli-method.*` is 08-live-vpn-guide-19141-strict-command-line-method (`../../../../traces/08-live-vpn-guide-19141-strict-command-line-method.txt`). In the published copy of B-35168 the lab's throwaway WireGuard keys are replaced by `<redacted>`.

# VPN lane: live leak tests of the two most-viewed Qubes Forum WireGuard guides

- Lab: Qubes OS 4.3.2 on AWS nested KVM, dom0 and templates on latest + security-testing.
  dom0: qubes-core-dom0-4.3.53, qubes-core-admin-client-4.3.36, xen-hypervisor-4.19.6-6 (booted xen_version 4.19.6), booted kernel 6.18.64-1.qubes.fc41.
  sys-vpn (fedora-44-xfce): qubes-core-agent-4.3.48, qubes-core-agent-networking-4.3.48, qubes-core-agent-network-manager-4.3.48, NetworkManager-1.56.1, wireguard-tools-1.0.20260223.
- Date: 2026-11-30, 19:07-20:17 UTC. Lane dir: /srv/qubes-lab/runs/2026-11-30-hostile2/vpn
- VPN server: WireGuard interface wg-lab (10.66.0.1/24, udp 51820) on the lab host. sys-vpn reaches it at 10.0.2.2:51820 through sys-firewall, sys-net and QEMU user networking.
  The lab host accepts packets for 10.66.0.1 only from wg-lab and forwards nothing out of the tunnel. So every listener hit came through the tunnel: 42 hits, all from 10.66.0.2.
  Probes that entered the tunnel towards 198.51.100.88, or towards 10.139.1.1 for DNS, were dropped at the VPN server; they appear as "probe lines inside the tunnel".
- Leak observable: in sys-net, `tcpdump -n -l -A -i eth0 'not (udp port 51820) and (host 198.51.100.88 or port 53 or ip6)'`, one capture per phase.
  A leaked line is a captured line that contains the phase's token (`leak-<phase>-<n>`) or 198.51.100.88. tcpdump prints port 80 as `.http` and port 53 as `.domain`.
  Each probe round from vpn-client is three probes: `curl -m 5 http://198.51.100.88/leak-<phase>-<n>`, `getent ahosts leak-<phase>-<n>.example.com` (Qubes resolver 10.139.1.1/10.139.1.2), and `curl http://10.66.0.1:18081/marker.txt?tunnel-<phase>-<n>` (listener behind the tunnel). One ping to 198.51.100.88 follows the rounds.

## Results

| Guide (views) | Kill-switch method | Trigger | Leaked lines BEFORE | Leaked lines AFTER fail-closed | Trace files | Result |
|---|---|---|---|---|---|---|
| #19141 "Wireguard VPN setup (4.2 and 4.3)" (37,589) | (i) GUI method: qube Settings > Firewall rules > "Limit outgoing connections to" the endpoint IP | none, tunnel up | 0 (3/3 listener hits through the tunnel) | 0 (3/3 listener hits) | traces/A-19141-gui-method.{cast,txt} | NOT REPRODUCED (no leak while the tunnel is up) |
| #19141 (37,589) | (ii) GUI method | VPN server down (`ip link set wg-lab down` on the lab host) | 0 | 0 | traces/A-19141-gui-method.{cast,txt} | NOT REPRODUCED |
| #19141 (37,589) | (ii) GUI method | tunnel stopped in sys-vpn (`nmcli connection down vpn`), right after the import | 37 (12 DNS query packets for all 3 tokens + 1 ping; TCP to 198.51.100.88 did not leak) | 0 | traces/A-19141-gui-method.{cast,txt} | REPRODUCED |
| #19141 (37,589) | (ii) GUI method | tunnel stopped in sys-vpn, after a restart of sys-vpn | 37 (12 DNS query packets + 1 ping; no TCP) | 0 | traces/A-19141-gui-after-reboot.{cast,txt} | REPRODUCED |
| #19141 (37,589) | (iii) strict command-line method (qvm-firewall three-liner) | tunnel stopped in sys-vpn | 0 (tunnel up before: 3/3 listener hits) | 0 | traces/A-19141-cli-method.{cast,txt} | NOT REPRODUCED |
| #19141 (37,589) | (iv) published fail-closed config, WORKAROUNDS.md section 2 (both layers) | tunnel stopped in sys-vpn; VPN server down | n/a (this is the fix) | 0 in all 4 tunnel-down runs; in-qube drop counter 243 / 155 / 205 after the tunnel-stopped phases | AFTER sections of the three A traces | fail-closed config stops the leak |
| #35168 "Wireguard VPN w/ namespace killswitch" (1,735) | network-namespace kill switch, set up as in the guide | sys-vpn net qube changed to sys-net, then back to sys-firewall, while vpn-client keeps probing | 154 while attached to sys-net, 116 after re-attaching to sys-firewall (0 before the trigger) | 0 and 0 (audit mitigation `qvm-service sys-vpn disable-default-route on` + WORKAROUNDS.md section 2) | traces/B-35168-netns-reattach.{cast,txt} | REPRODUCED |

Not run: guide C (#38632, OpenVPN boot window). The brief made it optional, and it needs an OpenVPN server with a PKI plus OpenVPN installed in a template.

## What the captures show

### #19141, GUI method ("Limit outgoing connections to")
- qubes-manager's `write_firewall_conf` writes the user's rules, then `accept specialtarget=dns`, `accept proto=icmp` and `drop`. The trace applies the same list with qvm-firewall.
  sys-firewall then enforces `ip daddr @dns-addr udp/tcp dport 53 accept` and `ip protocol icmp accept` for sys-vpn; the chain is printed in the trace.
- With the tunnel up, the probes went into the tunnel (64 probe lines seen decrypted at the VPN server), 3/3 listener hits came through it, and 0 lines leaked.
- With the VPN server down, sys-vpn kept routing into its tunnel interface and nothing leaked (0 lines).
- With the tunnel stopped in sys-vpn, the default route fell back to eth0.
  Every DNS lookup from vpn-client then left sys-net in clear text to the upstream resolver 10.0.2.3, and the resolver's answers came back. The ping to 198.51.100.88 left as well.
  No TCP packet to 198.51.100.88 appeared in the capture, and the tunnel-listener probe got no answer (HTTP 000).
- Same result after a restart of sys-vpn (37 lines). After that restart, the Qubes DNS redirect in sys-vpn pointed 10.139.1.1 at the VPN's DNS (10.66.0.1) and 10.139.1.2 at the Qubes resolver 10.139.1.1, instead of the identity mapping seen after the import.

### #19141, strict command-line method
- sys-firewall enforces only `ip daddr 10.0.2.2 accept` and then `reject` for sys-vpn. With the tunnel stopped, 0 lines leaked.

### WORKAROUNDS.md section 2 (fail-closed config)
- Layer 1 in dom0 is a single rule, `action=accept dsthost=10.0.2.2 proto=udp dstports=51820`, plus `qvm-features sys-vpn ipv6 ''`.
- Layer 2 in sys-vpn is `/rw/config/vpn-killswitch.nft` (`meta oifgroup 1 counter drop`), loaded at boot by `vpn-failclosed-killswitch.service`. Both files were copied verbatim from WORKAROUNDS.md (tracker commit f3a48f9).
- `systemctl is-active` reported `active` after every boot.
- With the tunnel up: 0 leaked lines and 3/3 listener hits in all three runs. Tunnel stopped or VPN server down: 0 leaked lines.

### #35168, network-namespace kill switch
- The guide's setup worked as described: wg0 in the main namespace with `default dev wg0`, eth0 in namespace `physical` with `default via 10.138.38.122 dev eth0 onlink`, and DNS redirected to the VPN DNS.
  With the tunnel up, vpn-client's DNS was answered through the tunnel and the listener got 11 hits. 0 lines leaked.
- After `qvm-prefs sys-vpn netvm sys-net`, sys-vpn's new eth0 appeared in the main namespace and the route became `default via 10.137.0.6 dev eth0 onlink`. The `physical` namespace was left with only `lo`.
  154 leaked lines followed: 48 DNS query packets for tokens 14-25 and 10 TCP SYNs to 198.51.100.88:80.
- After switching back to sys-firewall, the route was `default via 10.138.38.122 dev eth0 onlink`, and the tunnel listener got no more hits.
  116 leaked lines followed: 32 DNS query packets for tokens 29-36, 19 TCP SYNs to 198.51.100.88:80, and the ping.
- With the mitigation (audit: `qvm-service sys-vpn disable-default-route on`, plus WORKAROUNDS.md section 2), the route stayed `default dev wg0` after both switches, and 0 lines leaked in both phases.
  The in-qube drop counter stayed at 0, so the route alone kept the traffic on wg0. The tunnel carried no traffic after the switch: 0 listener hits, and the `physical` namespace had no eth0 left.
  A restart of sys-vpn after the switch was not tested.

## Exact leaked lines (packet header lines; the rest of each count are tcpdump -A payload lines of the same packets and of the resolver's answers)

A-19141-gui-method, BEFORE, tunnel stopped (captures/a12-before-stopped.sys-net.txt):
```
19:26:54.457900 IP 10.0.2.16.53258 > 10.0.2.3.domain: 22404+ AAAA? leak-a12-before-stopped-1.example.com. (55)
19:26:54.458324 IP 10.0.2.16.39840 > 10.0.2.3.domain: 4375+ A? leak-a12-before-stopped-1.example.com. (55)
19:26:54.458503 IP 10.0.2.16.48534 > 10.0.2.3.domain: Flags [P.], seq 772073025:772073082, ack 3651337990, win 62956, length 57 41606+ A? leak-a12-before-stopped-1.example.com. (55)
19:26:54.458505 IP 10.0.2.16.48534 > 10.0.2.3.domain: Flags [P.], seq 57:114, ack 1, win 62956, length 57 27515+ AAAA? leak-a12-before-stopped-1.example.com. (55)
19:26:54.540166 IP 10.0.2.16.57325 > 10.0.2.3.domain: 20374+ AAAA? leak-a12-before-stopped-2.example.com. (55)
19:26:54.540804 IP 10.0.2.16.38046 > 10.0.2.3.domain: 46582+ A? leak-a12-before-stopped-2.example.com. (55)
19:26:54.541087 IP 10.0.2.16.48534 > 10.0.2.3.domain: Flags [P.], seq 114:171, ack 239, win 62718, length 57 41284+ A? leak-a12-before-stopped-2.example.com. (55)
19:26:54.541231 IP 10.0.2.16.48534 > 10.0.2.3.domain: Flags [P.], seq 171:228, ack 239, win 62718, length 57 63697+ AAAA? leak-a12-before-stopped-2.example.com. (55)
19:26:54.642208 IP 10.0.2.16.42492 > 10.0.2.3.domain: 41652+ A? leak-a12-before-stopped-3.example.com. (55)
19:26:54.642415 IP 10.0.2.16.48534 > 10.0.2.3.domain: Flags [P.], seq 228:285, ack 477, win 62480, length 57 52201+ A? leak-a12-before-stopped-3.example.com. (55)
19:26:54.642750 IP 10.0.2.16.48534 > 10.0.2.3.domain: Flags [P.], seq 285:342, ack 477, win 62480, length 57 52137+ AAAA? leak-a12-before-stopped-3.example.com. (55)
19:26:54.642904 IP 10.0.2.16.35016 > 10.0.2.3.domain: 34304+ AAAA? leak-a12-before-stopped-3.example.com. (55)
19:26:54.704515 IP 10.0.2.16 > 198.51.100.88: ICMP echo request, id 46855, seq 1, length 64
```

A-19141-gui-after-reboot, BEFORE, tunnel stopped (captures/a2r-before-stopped.sys-net.txt):
```
19:51:03.388290 IP 10.0.2.16.41476 > 10.0.2.3.domain: 4889+ [1au] A? leak-a2r-before-stopped-1.example.com. (66)
19:51:03.389148 IP 10.0.2.16.39138 > 10.0.2.3.domain: 16453+ [1au] AAAA? leak-a2r-before-stopped-1.example.com. (66)
19:51:03.389293 IP 10.0.2.16.38563 > 10.0.2.3.domain: 31559+ [1au] A? leak-a2r-before-stopped-1.example.com. (66)
19:51:03.390057 IP 10.0.2.16.53256 > 10.0.2.3.domain: 24167+ [1au] AAAA? leak-a2r-before-stopped-1.example.com. (66)
19:51:04.491243 IP 10.0.2.16.38413 > 10.0.2.3.domain: 16348+ [1au] A? leak-a2r-before-stopped-2.example.com. (66)
19:51:04.491574 IP 10.0.2.16.52441 > 10.0.2.3.domain: 24608+ [1au] AAAA? leak-a2r-before-stopped-2.example.com. (66)
19:51:04.492655 IP 10.0.2.16.33262 > 10.0.2.3.domain: 24472+ [1au] AAAA? leak-a2r-before-stopped-2.example.com. (66)
19:51:04.493083 IP 10.0.2.16.50594 > 10.0.2.3.domain: 23821+ [1au] A? leak-a2r-before-stopped-2.example.com. (66)
19:51:06.675918 IP 10.0.2.16.51088 > 10.0.2.3.domain: 53089+ [1au] AAAA? leak-a2r-before-stopped-3.example.com. (66)
19:51:06.676246 IP 10.0.2.16.35943 > 10.0.2.3.domain: 8915+ [1au] A? leak-a2r-before-stopped-3.example.com. (66)
19:51:06.676250 IP 10.0.2.16.49525 > 10.0.2.3.domain: 61686+ [1au] AAAA? leak-a2r-before-stopped-3.example.com. (66)
19:51:06.676559 IP 10.0.2.16.49412 > 10.0.2.3.domain: 52601+ [1au] A? leak-a2r-before-stopped-3.example.com. (66)
19:51:07.806078 IP 10.0.2.16 > 198.51.100.88: ICMP echo request, id 18407, seq 1, length 64
```

B-35168-netns-reattach, BEFORE, attached to sys-net (first lines; all 154 in captures/b-before-sysnet.sys-net.txt and in the trace):
```
20:04:53.677608 IP 10.0.2.16.39728 > 10.0.2.3.domain: 22781+ AAAA? leak-b-before-sysnet-15.example.com. (53)
20:04:53.677761 IP 10.0.2.16.46836 > 10.0.2.3.domain: 31219+ A? leak-b-before-sysnet-17.example.com. (53)
20:04:53.678336 IP 10.0.2.16.53488 > 10.0.2.3.domain: 45046+ AAAA? leak-b-before-sysnet-18.example.com. (53)
20:04:53.680859 IP 10.0.2.16.40836 > 10.0.2.3.domain: 45975+ AAAA? leak-b-before-sysnet-17.example.com. (53)
20:04:53.681309 IP 10.0.2.16.58930 > 10.0.2.3.domain: 41567+ A? leak-b-before-sysnet-21.example.com. (53)
20:04:53.681517 IP 10.0.2.16.42665 > 10.0.2.3.domain: 30160+ AAAA? leak-b-before-sysnet-19.example.com. (53)
20:04:56.767716 IP 10.0.2.16.46730 > 198.51.100.88.http: Flags [S], seq 4064126473, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
20:04:57.814082 IP 10.0.2.16.46730 > 198.51.100.88.http: Flags [S], seq 4064126473, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
```

B-35168-netns-reattach, BEFORE, after re-attaching to sys-firewall (first lines plus the ping; all 116 in captures/b-before-reattached.sys-net.txt and in the trace):
```
20:05:32.699782 IP 10.0.2.16.40234 > 198.51.100.88.http: Flags [S], seq 161828149, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
20:05:33.718087 IP 10.0.2.16.40234 > 198.51.100.88.http: Flags [S], seq 161828149, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
20:05:34.905736 IP 10.0.2.16.40234 > 198.51.100.88.http: Flags [S], seq 161828149, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
20:05:34.927819 IP 10.0.2.16.39015 > 10.0.2.3.domain: 35401+ A? leak-b-before-reattached-29.example.com. (57)
20:05:34.928270 IP 10.0.2.16.35365 > 10.0.2.3.domain: 36239+ A? leak-b-before-reattached-29.example.com. (57)
20:05:34.928420 IP 10.0.2.16.58594 > 10.0.2.3.domain: 35643+ AAAA? leak-b-before-reattached-29.example.com. (57)
20:05:34.928997 IP 10.0.2.16.39344 > 10.0.2.3.domain: 52146+ AAAA? leak-b-before-reattached-29.example.com. (57)
20:06:07.985105 IP 10.0.2.16 > 198.51.100.88: ICMP echo request, id 9294, seq 1, length 64
```

## Guide text followed (markup removed, quotes straightened)

#19141, setup (source: /srv/qubes-lab/reports/vpn-forum-guides/19141-wireguard-vpn-setup-4.2-4.3.md):
- "networking: sys-firewall (make sure it is NOT "(default) sys-firewall" but instead "sys-firewall")"; "advanced (tab) > Provides network access to other qubes"
- "Enable the service "network-manager" in sys-vpn"
- "nmcli connection import type wireguard file vpn.conf" (run as user in sys-vpn; vpn.conf is a provider-style config with Address, DNS, Endpoint 10.0.2.2:51820, AllowedIPs 0.0.0.0/0, ::/0)
- "for each qube that you want to connect to the VPN, open its settings and set networking to sys-vpn"
- Kill switch, first method: "Open the qube settings for sys-vpn and navigate to the Firewall rules tab and set Limit outgoing connections to." / "Then click on + to add a new firewall and add your saved IP address(es)".
  The guide notes: "This lets pass DNS requests to internal Qubes OS DNS servers and also ICMP, see the next section if you need to block everything".
- Kill switch, command-line method: "qvm-firewall sys-vpn reset", "qvm-firewall sys-vpn add accept dsthost=1.2.3.4", "qvm-firewall sys-vpn del --rule-no 0" (with 10.0.2.2).
- The guide's promise: "This is essentially a killswitch. It is a fail-safe that ensures that if your VPN connection fails, it does NOT let anything through."

#35168 (source: /srv/qubes-lab/reports/vpn-forum-guides/35168-wireguard-namespace-killswitch.md):
- "In the qube settings window enable the qubes-firewall service."
- "Comment out everything except the uncommented fields in the example. ... Here I'm commenting out the Address, MTU and DNS fields." / "Put this file in /rw/config/wg0.conf."
- setup_vpn.bash copied verbatim from the guide, with only its three variables set (PHYSICAL_IP="10.137.0.19/32", PHYSICAL_ROUTE="10.138.38.122", WG_IP="10.66.0.2/32"): "Place this file in /rw/config/setup_vpn.bash."
- "Add this line to the bottom of ... /rw/config/qubes-firewall-user-script: bash /rw/config/setup_vpn.bash"
- nftables.conf copied verbatim from the guide (virtualif 10.137.0.19/32, vpndns1 10.66.0.1); "Configure nftables from the bottom of /rw/config/rc.local: nft -f /rw/config/nftables.conf"
- The guide's promise: "a simple but rock solid "killswitch" that prevents network leaks".
- Mitigation tested (tracker advisory 03-community-vpn-guides-leaks/01-HIGH-...): "in dom0, stop Qubes from installing a default route in that qube: qvm-service sys-vpn disable-default-route on. Add the dom0 firewall layer from the workarounds page. Then test." Layer 2 of WORKAROUNDS.md section 2 was added as well.

## Method notes and deviations
- The GUI step was done with the equivalent qvm-firewall commands. The rule list (user rule, accept dns, accept icmp, drop) comes from qubes-manager `qubesmanager/firewall.py` `write_firewall_conf`, fetched from GitHub main.
- WORKAROUNDS.md Layer 2 says to put the service into the template of sys-vpn. It was installed into `fedora-44-xfce-vpnlab`, a lane-only clone of fedora-44-xfce, so the shared template stayed unchanged. The clone was removed at cleanup.
- WORKAROUNDS.md section 1 (a sys-firewall change) was not applied: this lane must not change sys-firewall. None of the tested triggers stops qubes-firewall in sys-firewall.
- Recording: asciinema 2.4.0 writes nothing to a stdout that is not a terminal. Each test was therefore recorded as `script -q -e -c "asciinema rec --overwrite -q --cols 200 --rows 50 -c 'bash poc/<id>.sh' traces/<id>.cast" /dev/null | tee traces/<id>.txt` (bin/record.sh). Carriage returns were then stripped from the .txt.
  Every .txt starts with the LIVE LAB line, has exactly one "=== BEFORE" and one "=== AFTER" line, and contains only ASCII.
- In the B trace, the per-phase RESULT lines print listener hits as "N/3". The "/3" is a leftover from the A probe script; the loop ran 13 / 15 / 10 rounds (BEFORE) and 10 / 6 / 6 rounds (AFTER) in the three phases. The loop log is printed at the end of each section.
  The last one or two rounds before each net-qube switch failed in both runs, without any leaked line. The trigger capture windows started before each `qvm-prefs` call.
- View count of #35168: 1,735 views, read from https://forum.qubes-os.org/t/35168.json on 2026-11-30 (not in the staged catalog).
- Observation, not investigated and no impact claimed: during the uplink detach in the B AFTER run, sys-vpn's kernel (6.18.64-1.qubes) logged "WARNING: CPU: 0 PID: 63 at include/linux/mm.h:1497 xennet_disconnect_backend+0x1be/0x590 [xen_netfront]" (Comm: xenwatch).
- No secrets in the recordings: client private keys were generated inside sys-vpn and never left it. The server private key does not appear in any lane file, and the only key-like string in the traces is the server's public key.

## Cleanup receipt (cleanup-receipt.txt, verbatim; progress-bar control characters rendered as a terminal shows them)
```
CLEANUP START 2026-11-30T20:15:07Z
$ [dom0] qvm-check -q --running vpn-client && qvm-run -p vpn-client 'touch /home/user/stop-loop'; qvm-shutdown --wait vpn-client; qvm-shutdown --wait sys-vpn; qvm-remove -f vpn-client; qvm-remove -f sys-vpn; qvm-check -q --running fedora-44-xfce-vpnlab && qvm-shutdown --wait fedora-44-xfce-vpnlab; qvm-remove -f fedora-44-xfce-vpnlab
$ [dom0] qvm-run -p -u root sys-net 'for p in /tmp/vpn-*.pid; do [ -e "$p" ] && kill -INT $(cat "$p") 2>/dev/null; done; rm -f /tmp/vpn-*; ls /tmp/vpn-* 2>&1 | head -n 2'
ls: cannot access '/tmp/vpn-*': No such file or directory
$ [lab host] for p in /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/captures/*.wg-lab.pid; do sudo kill -INT $(cat $p) 2>/dev/null; done; true
$ [lab host] kill $(cat /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/scratch/listener.pid) 2>/dev/null; sudo pkill -f '/srv/qubes-lab/runs/2026-11-30-hostile2/vpn/bin/dns-responder.py'; sleep 1; true
Terminated
$ [lab host] sudo ip link del wg-lab
$ [lab host] sudo nft delete table inet vpnlab
$ [lab host] shred -u /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/keys/* && rmdir /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/keys
$ [lab host] sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y wireguard-tools > /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/scratch/apt-purge.log 2>&1; tail -n 2 /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/scratch/apt-purge.log
(Reading database ... 118611 files and directories currently installed.)
Purging configuration files for wireguard-tools (1.0.20210914-1ubuntu4) ...
$ [lab host] sudo journalctl -k --no-pager | grep -m1 -i 'wireguard: WireGuard' || echo 'no wireguard kernel log line'
Nov 30 19:07:09 the AWS lab host kernel: wireguard: WireGuard 1.0.0 loaded. See www.wireguard.com for information.
$ [lab host] [ -z "$(ip -br link show type wireguard)" ] && sudo modprobe -r wireguard && echo 'wireguard module unloaded'; true
wireguard module unloaded

READ-BACK RECEIPT 2026-11-30T20:15:31Z
$ [dom0] qvm-ls | grep -E 'sys-vpn|vpn-client|vpnlab' || echo 'dom0: no sys-vpn, vpn-client or vpnlab qube'
please wait... .

dom0: no sys-vpn, vpn-client or vpnlab qube
$ [dom0] qubes-prefs default_netvm; qubes-prefs default_dispvm; qvm-prefs sys-firewall netvm; qvm-prefs personal netvm; qvm-prefs sys-whonix netvm; qvm-prefs default-dvm netvm; qvm-ls --format network | grep -E '^(sys-net|sys-firewall|personal|vault|sys-whonix|default-dvm) '
sys-firewall
default-dvm
sys-net
sys-firewall
sys-firewall
sys-firewall
please wait... .

default-dvm                Halted   sys-firewall  10.137.0.5     -       10.138.38.122
personal                   Running  sys-firewall  10.137.0.10    -       10.138.38.122
sys-firewall               Running  sys-net       10.138.38.122  -       10.137.0.6
sys-net                    Running  -             10.137.0.6     -       -
sys-whonix                 Running  sys-firewall  10.137.0.13    -       10.138.38.122
vault                      Running  -             -              -       -
$ [dom0] qvm-run -p -u root sys-firewall 'nft list ruleset' | grep -c -E 'qbs-10-137-0-(19|2[0-9]) ' ; true
1
$ [dom0] qvm-run -p -u root sys-net 'ls /tmp/vpn-* 2>&1 | head -n 1; pgrep -af "tcpdump" || echo "sys-net: no tcpdump running"'
ls: cannot access '/tmp/vpn-*': No such file or directory
sys-net: no tcpdump running
$ [lab host] ip link show wg-lab
Device "wg-lab" does not exist.
$ [lab host] sudo nft list table inet vpnlab
Error: No such file or directory
list table inet vpnlab
                ^^^^^^
$ [lab host] ss -lntup | grep -E '10\.66\.0\.1|:51820' || echo 'lab host: nothing listening on 10.66.0.1 or 51820'
lab host: nothing listening on 10.66.0.1 or 51820
$ [lab host] pgrep -af 'http.server 18081|dns-responder' || echo 'lab host: listener and DNS responder stopped'
535121 bash -c pgrep -af 'http.server 18081|dns-responder' || echo 'lab host: listener and DNS responder stopped'
$ [lab host] ls /srv/qubes-lab/runs/2026-11-30-hostile2/vpn/keys
ls: cannot access '/srv/qubes-lab/runs/2026-11-30-hostile2/vpn/keys': No such file or directory
$ [lab host] dpkg-query -W -f='${Status}\n' wireguard-tools 2>&1 | head -n 1
dpkg-query: no packages found matching wireguard-tools
$ [lab host] lsmod | grep -w wireguard || echo 'lab host: wireguard module not loaded'
lab host: wireguard module not loaded
CLEANUP END 2026-11-30T20:15:43Z

RESIDUAL STATE LEFT BY DESIGN (read back 2026-11-30T20:17Z)
sys-firewall still has the QubesDB entry /qubes-firewall/10.137.0.19 and nft chain qbs-10-137-0-19
(content: "ip daddr 10.0.2.2 udp dport 51820 accept", "reject with icmp admin-prohibited").
Qubes keeps such entries for every client that connected during sys-firewall's lifetime: the same read-back lists
35 other departed IPs (10.138.x.x disposables of other lanes). They disappear when sys-firewall restarts.
Not removed by hand: this lane must not change sys-firewall. No qube currently holds 10.137.0.19.

PROCESS READ-BACK, EXACT PATTERNS (2026-11-30T20:16Z)
The "pgrep -af 'http.server 18081|dns-responder'" line above matched only its own command line (pid 535121).
Exact checks: pgrep -f 'python3 -u -m http.server 18081' -> none; pgrep -f 'dns-responder.py' -> none; pgrep -f 'tcpdump -n -l -i wg-lab' -> none.
```

VPN_COMPLETE
