# Facts for the body of QubesOS/qubes-core-agent-linux#705

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-2), 16 Dec 2026, from the final diff (commit f752f1b4,
tree 9ffd21e4) and the runs of this lane. Place: V visible, T bold Testing and verification fold, F plain fold with
decisive lines. The proof page link is written PROOF_URL. Kind bug:mid (no security claim; the issue is labelled
bug and C: networking).

## What breaks (V)
- A net qube forwards new connections from its uplink to any interface that isn't a vif: from eth0 or a NIC into a
  VPN tunnel, a second NIC or a container bridge, and between wired Ethernet and Wi-Fi in sys-net.
- QubesOS/qubes-issues#11320. HW42's analysis on the issue: the qubes-firewall table accepts everything that doesn't
  come from a vif (`iifname != "vif*" accept`), so the forward chain of the `qubes` table, which has an accept policy,
  decides, and forwarding between such interfaces "should not be the default".

## Cause (V, one sentence)
- The forward chain of table ip/ip6 qubes has `policy accept` and drops only traffic towards vifs.

## The change (V)
- Policy drop in that chain (IPv4 and IPv6). After the existing rules (custom-forward, invalid, established/related,
  towards vifs) it accepts new connections only from downstream qubes (group 2), from interfaces NetworkManager shares
  (group 3) and from bridges in group 0 (Docker, Podman, libvirt).
- qubes-nmhook puts an interface in group 3 while its applied NetworkManager connection shares IPv4 or IPv6 (read
  over D-Bus, because `nmcli device modify` changes the applied connection without the profile), and back in group 0
  when that stops or the device goes down. It never touches the uplink (group 1) or vifs (group 2).
- Per-qube filtering stays in qubes-firewall (QubesOS/qubes-issues#3644); outgoing Docker traffic keeps working
  (QubesOS/qubes-issues#8222).
- Behaviour change to state (V, one sentence): forwarding an incoming connection from the uplink to another interface,
  for example to a published container port, now needs a rule in the custom-forward chain.
- Limit (V or T, one clause): a bridge in group 0 stays accepted whatever it is used for; nftables can't tell a
  container bridge from a bridge over a NIC.

## Verification (T: three to five plain sentences)
- Bare-metal Qubes OS 4.3.2. RPMs built from v4.3.48 plus this commit, and a control build of v4.3.48 alone, each
  installed in a throwaway clone of fedora-44-xfce; the official 4.3.48-1.fc44 template as the third arm. The three
  changed files are identical on v4.3.48 and main, and the backport has the same blobs.
- A throwaway net qube with NetworkManager got emulated interfaces (veth pairs into network namespaces): an uplink, an
  inner tunnel-like interface, a second NIC and a bridge with a container; a client qube behind it. The observable is
  ping replies out of 4.
- Official and control: all three unsolicited paths from the uplink got 4/4 replies. With the commit: 0/4 each.
- With the commit these still got 4/4: bridge to uplink, downstream qube to uplink, an explicit custom-forward rule,
  and a client of a NetworkManager shared connection on a veth (group 0 -> 3 after up, 0 after `nmcli device modify`
  to method disabled while the profile stayed shared, 3 after modifying it back, 0 after down).
- `./run-tests` (35) and CI's shellcheck line pass on the commit.
- Not run: Debian templates, a real Docker daemon, a real Wi-Fi hotspot, IPv6 traffic.
- Full logs: PROOF_URL

## Decisive lines (F, one fold per run)
Official package:
```
uplink isp0 -> inner interface 10.200.0.2:              4 received
uplink isp0 -> second NIC 198.51.100.2:                 4 received
uplink isp0 -> bridge 10.88.0.2:                        4 received
```
With the commit:
```
		type filter hook forward priority filter; policy drop;
uplink isp0 -> inner interface 10.200.0.2:              0 received
uplink isp0 -> second NIC 198.51.100.2:                 0 received
uplink isp0 -> bridge 10.88.0.2:                        0 received
```
With the commit, forwarding that keeps working:
```
bridge 10.88.0.2 -> uplink 192.0.2.2:                   4 received
downstream qube -> uplink 192.0.2.2:                    4 received
uplink -> 10.200.0.2 with a custom-forward rule:        4 received
hs0 group after up (shared): 3
hotspot client 10.42.9.2 -> uplink 192.0.2.2:           4 received
hs0 group after nmcli device modify to method disabled (profile still shared): 0
hs0 group after nmcli device modify back to shared: 3
hs0 group after down: 0
```
Control build of v4.3.48 (same as official):
```
uplink isp0 -> inner interface 10.200.0.2:              4 received
hs0 group after up (shared): 0
```

## References (V, last lines)
- Fixes QubesOS/qubes-issues#11320

## Not for the body
- Model names, lane and host names, KSM state, the openQA history of the earlier head.
