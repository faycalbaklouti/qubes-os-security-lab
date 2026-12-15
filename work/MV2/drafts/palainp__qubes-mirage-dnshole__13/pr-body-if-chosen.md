Two fixes from #12, in `unikernel.ml`.

DNS filtering can be bypassed by reusing a source port. Only packets that missed the NAT table reached the DNS check, so after one allowed query from UDP port 53111, a blocked name sent from the same port was forwarded to the upstream resolver and got its real address. Packets to `dns0`/`dns1` now skip the NAT lookup and always go through the existing DNS check (on any port, UDP and TCP as on `main`). `nat_and_forward` reuses an existing NAT entry, because an allowed query on a reused port belongs to a flow that is already in the table.

Client packets are not checked for their source address. A client could send packets with another IP as source. Packets from a client's vif are now dropped unless the source is that client's IP, and packets addressed to the client itself are dropped too.

The second commit updates `qubes-dnshole.sha256` (`3810301c...`, reproducible build with the project's Dockerfile).

### Tested

End to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0-4.3.53`). Throwaway qubes: a Fedora 44 client, the dnshole unikernel (PVH, 128 MB, blocklist with `blocked.example.test` and `tracker.example.com` imported as its root volume) and a netvm without uplink that answers DNS on 10.139.1.1 (`example.com` to 93.184.215.14, `tracker.example.com` to 198.51.100.99) and serves HTTP.

| Probe from the client | `main` (`59ae6ee6...`) | this PR (`3810301c...`) |
|---|---|---|
| `example.com` | 93.184.215.14 | 93.184.215.14 |
| `blocked.example.test` | 127.0.0.1 | 127.0.0.1 |
| `example.com` from UDP port 53111, then `tracker.example.com` from the same port | **198.51.100.99 (real address)** | 127.0.0.1 |
| two DNS queries with spoofed source 10.137.0.250 | processed (`10.137.0.250 does not exist as a client`) | dropped (`Dropping spoofed IPv4 packet ... src=10.137.0.250`) |
| `tracker.example.com` to 10.139.1.1:5353 | 127.0.0.1 | 127.0.0.1 |
| non-DNS UDP to 10.139.1.1:5353, TCP to ports 53 and 5353 | dropped | dropped |
| ping 10.139.1.1, ping and HTTP to 93.184.215.14 | work | work |

Full record, scripts and pcaps: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0017c2be7d4b197ffffd770ff8ef942de654af20/proofs/palainp__qubes-mirage-dnshole__13-mv2/README.md

<details><summary>main 2ea93b7 (59ae6ee6)</summary>

```text
$ run_dnshole.sh   # pass base
================ DNShole PASS: base (e2e-mv2-dns-base) 2026-12-12T14:37:21Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-dns-base/vmlinuz",
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  /var/lib/qubes/vm-kernels/e2e-mv2-dns-base/vmlinuz
client_ip=10.137.0.12 dns_domid=29
1_allowed_example_com: OK(rcode=0 an=1 addrs=['93.184.215.14'])
2_blocked_direct: OK(rcode=0 an=1 addrs=['127.0.0.1'])
3a_sport53111_allowed_first: OK(rcode=0 an=1 addrs=['93.184.215.14'])
3b_sport53111_blocked_reused: OK(rcode=0 an=1 addrs=['198.51.100.99'])
4_sent_spoofed_src_10.137.0.250: 2 packets sent
5a_udp5353_blocked_dns: OK(rcode=0 an=1 addrs=['127.0.0.1'])
5b_udp5353_nondns_payload: DROPPED(TimeoutError)
5c_tcp53_to_resolver: DROPPED(TimeoutError)
5c_tcp5353_to_resolver: DROPPED(TimeoutError)
6a_regression_ping_resolver_10.139.1.1: rc=0
6b_regression_ping_web_93.184.215.14: rc=0
6c_regression_http_93.184.215.14: OK('DNSHOLE_WEB_OK!')
--- uplink.txt (packets leaving dnshole toward upstream) ---
--- dnshole-console.txt ---
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [blkfront] Blkfront.alloc ring Blkif.51712 header_size = 64; index slot size = 112; number of entries = 128
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.024 s
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 14:37:24] 2026-12-12T14:37:24-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=27
[2026-12-12 14:37:25] 2026-12-12T14:37:24-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-12 14:37:25] 2026-12-12T14:37:25-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:27/vif:0
[2026-12-12 14:37:25] 2026-12-12T14:37:25-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:37:25] 2026-12-12T14:37:25-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.12"
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.12/visible-ip" = "10.137.0.12"
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.12/visible-gateway" = "10.137.0.11"
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=accept"
[2026-12-12 14:37:27] 2026-12-12T14:37:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12" = ""
[2026-12-12 14:37:28] 2026-12-12T14:37:28-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-header" = "# Generated by Qubes Core on Sat Dec 12 14:37:28 2026\n*filter\n:INPUT DROP [0:0]\n:FORWARD DROP [0:0]\n:OUTPUT ACCEPT [0:0]\n-A INPUT -i vif+ -p udp -m udp --dport 68 -j DROP\n-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A INPUT -p icmp -j ACCEPT\n-A INPUT -i lo -j ACCEPT\n-A INPUT -j REJECT --reject-with icmp-host-prohibited\n-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A FORWARD -i vif+ -o vif+ -j DROP\nCOMMIT\n"
[2026-12-12 14:37:28] 2026-12-12T14:37:28-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-domainrules/30" = "*filter\n-A FORWARD -s 10.137.0.12 -j ACCEPT\n-A FORWARD -s 10.137.0.12 -j DROP\nCOMMIT\n"
[2026-12-12 14:37:28] 2026-12-12T14:37:28-00:00: [INFO] [qubes.db] got update: "/qubes-iptables" = "reload"
[2026-12-12 14:37:32] 2026-12-12T14:37:32-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=30 device_id=0
[2026-12-12 14:37:32] 2026-12-12T14:37:32-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-12 14:37:32] 2026-12-12T14:37:32-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:37:32] 2026-12-12T14:37:32-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:37:32] 2026-12-12T14:37:32-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.12 (fe:ff:ff:ff:ff:ff)
2026-12-12T14:37:33-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
[2026-12-12 14:37:33] 2026-12-12T14:37:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-12 14:37:33] 2026-12-12T14:37:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=accept"
[2026-12-12 14:37:33] 2026-12-12T14:37:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12" = ""
2026-12-12T14:38:33-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client
[2026-12-12 14:38:33] 2026-12-12T14:38:33-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client
```

</details>

<details><summary>this branch 2be745d (3810301c)</summary>

```text
$ run_dnshole.sh   # pass new
================ DNShole PASS: new (e2e-mv2-dns-new) 2026-12-12T14:38:41Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-dns-new/vmlinuz",
3810301cfeb82be975e24c1a55a65dc8192602bc10a12076eba8631649a05069  /var/lib/qubes/vm-kernels/e2e-mv2-dns-new/vmlinuz
client_ip=10.137.0.12 dns_domid=32
1_allowed_example_com: OK(rcode=0 an=1 addrs=['93.184.215.14'])
2_blocked_direct: OK(rcode=0 an=1 addrs=['127.0.0.1'])
3a_sport53111_allowed_first: OK(rcode=0 an=1 addrs=['93.184.215.14'])
3b_sport53111_blocked_reused: OK(rcode=0 an=1 addrs=['127.0.0.1'])
4_sent_spoofed_src_10.137.0.250: 2 packets sent
5a_udp5353_blocked_dns: OK(rcode=0 an=1 addrs=['127.0.0.1'])
5b_udp5353_nondns_payload: DROPPED(TimeoutError)
5c_tcp53_to_resolver: DROPPED(TimeoutError)
5c_tcp5353_to_resolver: DROPPED(TimeoutError)
6a_regression_ping_resolver_10.139.1.1: rc=0
6b_regression_ping_web_93.184.215.14: rc=0
6c_regression_http_93.184.215.14: OK('DNSHOLE_WEB_OK!')
--- uplink.txt (packets leaving dnshole toward upstream) ---
--- dnshole-console.txt ---
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [blkfront] Blkfront.alloc ring Blkif.51712 header_size = 64; index slot size = 112; number of entries = 128
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.015 s
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=27
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:27/vif:0
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:38:46] 2026-12-12T14:38:46-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.12"
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.12/visible-ip" = "10.137.0.12"
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.12/visible-gateway" = "10.137.0.11"
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=accept"
[2026-12-12 14:38:49] 2026-12-12T14:38:49-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12" = ""
[2026-12-12 14:38:50] 2026-12-12T14:38:50-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-header" = "# Generated by Qubes Core on Sat Dec 12 14:38:50 2026\n*filter\n:INPUT DROP [0:0]\n:FORWARD DROP [0:0]\n:OUTPUT ACCEPT [0:0]\n-A INPUT -i vif+ -p udp -m udp --dport 68 -j DROP\n-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A INPUT -p icmp -j ACCEPT\n-A INPUT -i lo -j ACCEPT\n-A INPUT -j REJECT --reject-with icmp-host-prohibited\n-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A FORWARD -i vif+ -o vif+ -j DROP\nCOMMIT\n"
[2026-12-12 14:38:50] 2026-12-12T14:38:50-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-domainrules/33" = "*filter\n-A FORWARD -s 10.137.0.12 -j ACCEPT\n-A FORWARD -s 10.137.0.12 -j DROP\nCOMMIT\n"
[2026-12-12 14:38:50] 2026-12-12T14:38:50-00:00: [INFO] [qubes.db] got update: "/qubes-iptables" = "reload"
[2026-12-12 14:38:53] 2026-12-12T14:38:53-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=33 device_id=0
[2026-12-12 14:38:53] 2026-12-12T14:38:53-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-12 14:38:53] 2026-12-12T14:38:53-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:38:53] 2026-12-12T14:38:53-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:38:53] 2026-12-12T14:38:53-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.12 (fe:ff:ff:ff:ff:ff)
2026-12-12T14:38:55-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
[2026-12-12 14:38:55] 2026-12-12T14:38:55-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-12 14:38:55] 2026-12-12T14:38:55-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=accept"
[2026-12-12 14:38:55] 2026-12-12T14:38:55-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12" = ""
[2026-12-12 14:39:55] 2026-12-12T14:39:55-00:00: [WARNING] [unikernel] Dropping spoofed IPv4 packet from dom33:10.137.0.12[00:16:3e:5e:6c:00] (src=10.137.0.250, dst=10.139.1.1)
[2026-12-12 14:39:55] 2026-12-12T14:39:55-00:00: [WARNING] [unikernel] Dropping spoofed IPv4 packet from dom33:10.137.0.12[00:16:3e:5e:6c:00] (src=10.137.0.250, dst=10.139.1.1)
```

</details>

