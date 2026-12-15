# MV2-T-mirage-dnshole-14-comment: done (judge JQ-MV2-T, 2026-12-13T16:55:45Z)

Posted on palainp/qubes-mirage-dnshole#14: https://github.com/palainp/qubes-mirage-dnshole/pull/14#issuecomment-7676368626 (comment id 7676368626, created 2026-12-13T16:55:45Z).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/08047201c706a216017d33145d4b82902788787a/proofs/palainp__qubes-mirage-dnshole__14/README.md

## Gates
1. Live re-read 16:49Z and right before posting: open, not merged, head db3cdc8d (the tested head), 0 comments, 0 reviews; palainp asks to test it and check whether #12 is fixed.
2. Answer first ("Yes, #14 fixes both points of #12 in my test"); 6 verbatim lines visible (all found verbatim in the folds); --pass=true result, regression list and untested scope (notification popup, --subdomains=true, real uplink) stated; 2 folds (main, #14); proof README answers 200 logged out; last line "Written with AI assistance.". His removal of the destination check is not questioned.
4. 0 comments before posting; read back once, identical.

## What I changed and why
Nothing; posted as MV2-T wrote it. Judgement: /srv/qubes-lab/runs/completion-20261212/JQ-MV2-T/judgements/palainp__qubes-mirage-dnshole__14.md

## Posted text (sha256 8c85148d236ab4de33226c2c92e4b761f7eba44fb66af081879ad2c6f3941324, 45179 characters)

~~~~markdown
Yes, #14 fixes both points of #12 in my test. A blocked name sent from a reused source port now gets `127.0.0.1`, and a packet with a spoofed source address is dropped at the client's interface.

I ran current main (`2ea93b74`) and this branch (`db3cdc8d`) on bare-metal Qubes OS 4.3.2 (Xen 4.19.6): a Fedora 44 client, the dnshole qube, and a netvm without uplink that answers DNS on 10.139.1.1. The probe resolves `example.com` and then the blocked `tracker.example.com` from the same UDP source port 53111, then sends two queries with the spoofed source address 10.137.0.250:

```text
# main: the blocked name gets its real address, and both kinds of query reach the netvm (10.137.0.15 is dnshole)
3b_sport53111_blocked_reused: OK(rcode=0 an=1 addrs=['198.51.100.99'])
1797178509.960 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x0c84 tot=65 UDP 22106->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178509.961 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 54749->53 ulen=45 mf=0 dns_q='spoofed.example.com'
[WARNING] [application] 10.137.0.250 does not exist as a client

# #14: localhost for the blocked name, the spoofed packets are dropped, neither query reaches the netvm
3b_sport53111_blocked_reused: OK(rcode=0 an=1 addrs=['127.0.0.1'])
[WARNING] [unikernel] Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)
```

With `--pass=true`, the same port reuse gave the real address of an unlisted name on main (`93.184.215.14`) and `127.0.0.1` with #14.

Everything else matched on both builds, in both modes: allowed and blocked names, DNS sent to port 5353 of the resolver address, non-DNS UDP and TCP to the resolver address (dropped, and #14 now logs them), ping to the resolver and to another host, and HTTP to another host. I didn't test the notification popup, `--subdomains=true`, or a real uplink.

The image I built from the head with the project's Dockerfile matches the `qubes-dnshole.sha256` in this PR (`ecd2a971...`). I'll close #13 in favour of this PR.

Full traces of the runs above (verbatim; only lab host names removed):

<details><summary>main 2ea93b74 (qubes-dnshole.xen 59ae6ee6...), deny mode and <code>--pass=true</code></summary>

```text
boot_id: ef0697c8-6fe4-404b-a5cb-a2e10a927de9 host: bare-metal host 2 ksm_run: 0
date_utc: 2026-12-13T16:14:38Z
main: 2ea93b74cb2dd6fb74af8bd25fe31c52959c3883   pr14 head: db3cdc8d194674a4f8d15867dfedc92441f60955
dom0_uname: 6.18.66-2.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  /var/lib/qubes/vm-kernels/e2e-mv2t-dns-main/vmlinuz
ecd2a971b3801838645040d60d7ea2b82f4348ec27f329988b08527a004e4ae4  /var/lib/qubes/vm-kernels/e2e-mv2t-dns-pr14/vmlinuz
python3-3.14.10-2.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64

================ DNShole PASS: main (e2e-mv2t-dns-main, kernelopts='') 2026-12-13T16:14:53Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-dns-main/vmlinuz",
kernelopts: ''
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  /var/lib/qubes/vm-kernels/e2e-mv2t-dns-main/vmlinuz
client_ip=10.137.0.16 dns_domid=476
capture started; probe starts at 16:15:10.006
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
1797178509.959 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x0c81 tot=57 UDP 47859->53 ulen=37 mf=0 dns_q='example.com'
1797178509.959 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0x3987 tot=73 UDP 53->47859 ulen=53 mf=0 dns_q='example.com'
1797178509.960 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x0c83 tot=57 UDP 22106->53 ulen=37 mf=0 dns_q='example.com'
1797178509.960 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0x3988 tot=73 UDP 53->22106 ulen=53 mf=0 dns_q='example.com'
1797178509.960 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x0c84 tot=65 UDP 22106->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178509.960 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0x3989 tot=81 UDP 53->22106 ulen=61 mf=0 dns_q='tracker.example.com'
1797178509.961 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 54749->53 ulen=45 mf=0 dns_q='spoofed.example.com'
1797178509.961 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 54749->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178509.961 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0x398a tot=81 UDP 53->54749 ulen=61 mf=0 dns_q='spoofed.example.com'
1797178509.961 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0x398b tot=81 UDP 53->54749 ulen=61 mf=0 dns_q='tracker.example.com'
1797178515.473 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x8b58 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178515.473 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0xd120 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178516.511 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x8e1e tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178516.511 vif476.0 10.139.1.1 -> 10.137.0.15 ip_id=0xd299 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178516.512 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0x7cde tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178516.512 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x1cc5 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178517.535 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0x7d90 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178517.535 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x1dc6 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178517.536 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0xbd42 tot=52 TCP 65391->80 flags=0x02 mf=0
1797178517.536 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0000 tot=52 TCP 80->65391 flags=0x12 mf=0
1797178517.537 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0xbd43 tot=40 TCP 65391->80 flags=0x10 mf=0
1797178517.537 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0xbd44 tot=58 TCP 65391->80 flags=0x18 mf=0
1797178517.537 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0fd6 tot=40 TCP 80->65391 flags=0x10 mf=0
1797178517.537 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0fd7 tot=95 TCP 80->65391 flags=0x18 mf=0
1797178517.537 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0fd8 tot=40 TCP 80->65391 flags=0x11 mf=0
1797178517.538 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0xbd45 tot=40 TCP 65391->80 flags=0x10 mf=0
1797178517.538 vif476.0 10.137.0.15 -> 93.184.215.14 ip_id=0xbd46 tot=40 TCP 65391->80 flags=0x11 mf=0
1797178517.538 vif476.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0fd9 tot=40 TCP 80->65391 flags=0x10 mf=0
1797178517.838 vif476.0 10.137.0.15 -> 199.7.91.13 ip_id=0x4f5d tot=56 UDP 3696->53 ulen=36 mf=0 dns_q=''
1797178517.838 vif476.0 10.137.0.13 -> 10.137.0.15 ip_id=0x65e5 tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178518.215 vif476.0 10.137.0.15 -> 193.0.14.129 ip_id=0x3669 tot=56 UDP 40631->53 ulen=36 mf=0 dns_q=''
1797178518.215 vif476.0 10.137.0.13 -> 10.137.0.15 ip_id=0x66fc tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178518.591 vif476.0 10.137.0.15 -> 192.203.230.10 ip_id=0x612b tot=56 UDP 15434->53 ulen=36 mf=0 dns_q=''
1797178518.968 vif476.0 10.137.0.15 -> 170.247.170.2 ip_id=0xe1cf tot=56 UDP 45195->53 ulen=36 mf=0 dns_q=''
1797178519.344 vif476.0 10.137.0.15 -> 199.7.91.13 ip_id=0x93cd tot=56 UDP 2238->53 ulen=36 mf=0 dns_q=''
1797178520.098 vif476.0 10.137.0.15 -> 192.36.148.17 ip_id=0x2957 tot=56 UDP 25800->53 ulen=36 mf=0 dns_q=''
1797178520.475 vif476.0 10.137.0.15 -> 192.58.128.30 ip_id=0x6ffe tot=56 UDP 34214->53 ulen=36 mf=0 dns_q=''
1797178520.851 vif476.0 10.137.0.15 -> 192.5.5.241 ip_id=0x1da7 tot=56 UDP 29900->53 ulen=36 mf=0 dns_q=''
1797178521.228 vif476.0 10.137.0.15 -> 193.0.14.129 ip_id=0x179d tot=56 UDP 3759->53 ulen=36 mf=0 dns_q=''
1797178521.981 vif476.0 10.137.0.15 -> 198.41.0.4 ip_id=0xcd20 tot=56 UDP 38895->53 ulen=36 mf=0 dns_q=''
1797178522.357 vif476.0 10.137.0.15 -> 198.41.0.4 ip_id=0xa568 tot=56 UDP 2303->53 ulen=36 mf=0 dns_q=''
1797178523.111 vif476.0 10.137.0.15 -> 192.33.4.12 ip_id=0x10c8 tot=56 UDP 60252->53 ulen=36 mf=0 dns_q=''
1797178523.487 vif476.0 10.137.0.15 -> 192.203.230.10 ip_id=0x719b tot=56 UDP 55003->53 ulen=36 mf=0 dns_q=''
1797178524.239 vif476.0 10.137.0.15 -> 192.5.5.241 ip_id=0x6829 tot=56 UDP 51257->53 ulen=36 mf=0 dns_q=''
1797178524.992 vif476.0 10.137.0.15 -> 192.36.148.17 ip_id=0xa791 tot=56 UDP 22209->53 ulen=36 mf=0 dns_q=''
1797178525.745 vif476.0 10.137.0.15 -> 202.12.27.33 ip_id=0x12ba tot=56 UDP 29619->53 ulen=36 mf=0 dns_q=''
1797178526.122 vif476.0 10.137.0.15 -> 192.33.4.12 ip_id=0x4e9d tot=56 UDP 9733->53 ulen=36 mf=0 dns_q=''
--- dnshole-console.txt (last 35 lines) ---
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [blkfront] Blkfront.alloc ring Blkif.51712 header_size = 64; index slot size = 112; number of entries = 128
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [qubes.db] connected
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.014 s
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [net-xen channel] connect 0
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=475
[2026-12-13 16:14:56] 2026-12-13T16:14:56-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-13 16:14:57] 2026-12-13T16:14:57-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:475/vif:0
[2026-12-13 16:14:57] 2026-12-13T16:14:57-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-13 16:14:57] 2026-12-13T16:14:57-00:00: [INFO] [dao] Watching backend/vif
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.16"
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-ip" = "10.137.0.16"
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-gateway" = "10.137.0.15"
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:15:00] 2026-12-13T16:15:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:15:01] 2026-12-13T16:15:01-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-header" = "# Generated by Qubes Core on Sun Dec 13 16:15:01 2026\n*filter\n:INPUT DROP [0:0]\n:FORWARD DROP [0:0]\n:OUTPUT ACCEPT [0:0]\n-A INPUT -i vif+ -p udp -m udp --dport 68 -j DROP\n-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A INPUT -p icmp -j ACCEPT\n-A INPUT -i lo -j ACCEPT\n-A INPUT -j REJECT --reject-with icmp-host-prohibited\n-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A FORWARD -i vif+ -o vif+ -j DROP\nCOMMIT\n"
[2026-12-13 16:15:01] 2026-12-13T16:15:01-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-domainrules/477" = "*filter\n-A FORWARD -s 10.137.0.16 -j ACCEPT\n-A FORWARD -s 10.137.0.16 -j DROP\nCOMMIT\n"
[2026-12-13 16:15:01] 2026-12-13T16:15:01-00:00: [INFO] [qubes.db] got update: "/qubes-iptables" = "reload"
[2026-12-13 16:15:04] 2026-12-13T16:15:04-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=477 device_id=0
[2026-12-13 16:15:04] 2026-12-13T16:15:04-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-13 16:15:04] 2026-12-13T16:15:04-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-13 16:15:04] 2026-12-13T16:15:04-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-13 16:15:04] 2026-12-13T16:15:04-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.16 (fe:ff:ff:ff:ff:ff)
[2026-12-13 16:15:06] 2026-12-13T16:15:06-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.16/"
[2026-12-13 16:15:06] 2026-12-13T16:15:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:15:06] 2026-12-13T16:15:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:15:06] 2026-12-13T16:15:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:15:10] 2026-12-13T16:15:10-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client
[2026-12-13 16:15:10] 2026-12-13T16:15:10-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client

================ DNShole PASS: main-pass (e2e-mv2t-dns-main, kernelopts='--pass=true') 2026-12-13T16:16:48Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-dns-main/vmlinuz",
kernelopts: '--pass=true'
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  /var/lib/qubes/vm-kernels/e2e-mv2t-dns-main/vmlinuz
client_ip=10.137.0.16 dns_domid=488
capture started; probe starts at 16:17:09.119
1_allowed_example_com: OK(rcode=0 an=1 addrs=['127.0.0.1'])
2_blocked_direct: OK(rcode=0 an=1 addrs=['198.51.100.99'])
3a_sport53111_listed_first: OK(rcode=0 an=1 addrs=['198.51.100.99'])
3b_sport53111_unlisted_reused: OK(rcode=0 an=1 addrs=['93.184.215.14'])
4_sent_spoofed_src_10.137.0.250: 2 packets sent
5a_udp5353_blocked_dns: OK(rcode=0 an=1 addrs=['198.51.100.99'])
5b_udp5353_nondns_payload: DROPPED(TimeoutError)
5c_tcp53_to_resolver: DROPPED(TimeoutError)
5c_tcp5353_to_resolver: DROPPED(TimeoutError)
6a_regression_ping_resolver_10.139.1.1: rc=0
6b_regression_ping_web_93.184.215.14: rc=0
6c_regression_http_93.184.215.14: OK('DNSHOLE_WEB_OK!')
--- uplink.txt (packets leaving dnshole toward upstream) ---
1797178629.065 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1ec4 tot=66 UDP 10756->53 ulen=46 mf=0 dns_q='blocked.example.test'
1797178629.065 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x80af tot=82 UDP 53->10756 ulen=62 mf=0 dns_q='blocked.example.test'
1797178629.066 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1ec5 tot=65 UDP 11632->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178629.066 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x80b0 tot=81 UDP 53->11632 ulen=61 mf=0 dns_q='tracker.example.com'
1797178629.066 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1ec6 tot=57 UDP 11632->53 ulen=37 mf=0 dns_q='example.com'
1797178629.066 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x80b1 tot=73 UDP 53->11632 ulen=53 mf=0 dns_q='example.com'
1797178629.066 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 23687->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178629.066 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x80b2 tot=81 UDP 53->23687 ulen=61 mf=0 dns_q='tracker.example.com'
1797178629.469 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1f87 tot=65 UDP 52946->5353 ulen=45 mf=0
1797178629.469 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x80b7 tot=81 UDP 5353->52946 ulen=61 mf=0
1797178634.587 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x7084 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178634.588 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x0aba tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178635.589 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x7269 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178635.589 vif488.0 10.139.1.1 -> 10.137.0.15 ip_id=0x0b8c tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178635.590 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x6fac tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178635.590 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0x1ba2 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178636.641 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x719d tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178636.641 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0x1f94 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178636.642 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x21a3 tot=52 TCP 30658->80 flags=0x02 mf=0
1797178636.643 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0000 tot=52 TCP 80->30658 flags=0x12 mf=0
1797178636.643 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x21a4 tot=40 TCP 30658->80 flags=0x10 mf=0
1797178636.643 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x21a5 tot=58 TCP 30658->80 flags=0x18 mf=0
1797178636.643 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcf81 tot=40 TCP 80->30658 flags=0x10 mf=0
1797178636.643 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcf82 tot=95 TCP 80->30658 flags=0x18 mf=0
1797178636.643 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcf83 tot=40 TCP 80->30658 flags=0x11 mf=0
1797178636.643 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x21a6 tot=40 TCP 30658->80 flags=0x10 mf=0
1797178636.644 vif488.0 10.137.0.15 -> 93.184.215.14 ip_id=0x21a7 tot=40 TCP 30658->80 flags=0x11 mf=0
1797178636.644 vif488.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcf84 tot=40 TCP 80->30658 flags=0x10 mf=0
1797178636.976 vif488.0 10.137.0.15 -> 192.36.148.17 ip_id=0x88c1 tot=56 UDP 43834->53 ulen=36 mf=0 dns_q=''
1797178636.976 vif488.0 10.137.0.13 -> 10.137.0.15 ip_id=0x60fd tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178637.353 vif488.0 10.137.0.15 -> 198.41.0.4 ip_id=0x5b45 tot=56 UDP 53598->53 ulen=36 mf=0 dns_q=''
1797178637.353 vif488.0 10.137.0.13 -> 10.137.0.15 ip_id=0x6182 tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178637.729 vif488.0 10.137.0.15 -> 198.97.190.53 ip_id=0x821d tot=56 UDP 64799->53 ulen=36 mf=0 dns_q=''
1797178638.106 vif488.0 10.137.0.15 -> 199.7.91.13 ip_id=0x3f84 tot=56 UDP 26937->53 ulen=36 mf=0 dns_q=''
1797178638.483 vif488.0 10.137.0.15 -> 170.247.170.2 ip_id=0x9dff tot=56 UDP 36534->53 ulen=36 mf=0 dns_q=''
1797178638.859 vif488.0 10.137.0.15 -> 192.5.5.241 ip_id=0x517b tot=56 UDP 46315->53 ulen=36 mf=0 dns_q=''
1797178639.236 vif488.0 10.137.0.15 -> 198.41.0.4 ip_id=0x307c tot=56 UDP 41776->53 ulen=36 mf=0 dns_q=''
1797178639.989 vif488.0 10.137.0.15 -> 192.112.36.4 ip_id=0xee76 tot=56 UDP 24278->53 ulen=36 mf=0 dns_q=''
1797178640.366 vif488.0 10.137.0.15 -> 192.58.128.30 ip_id=0xcc6f tot=56 UDP 29047->53 ulen=36 mf=0 dns_q=''
1797178640.742 vif488.0 10.137.0.15 -> 199.7.83.42 ip_id=0x68ad tot=56 UDP 45291->53 ulen=36 mf=0 dns_q=''
1797178641.119 vif488.0 10.137.0.15 -> 193.0.14.129 ip_id=0xa587 tot=56 UDP 50981->53 ulen=36 mf=0 dns_q=''
1797178641.496 vif488.0 10.137.0.15 -> 199.7.91.13 ip_id=0x8b94 tot=56 UDP 30597->53 ulen=36 mf=0 dns_q=''
1797178642.249 vif488.0 10.137.0.15 -> 192.58.128.30 ip_id=0x5419 tot=56 UDP 25050->53 ulen=36 mf=0 dns_q=''
1797178643.002 vif488.0 10.137.0.15 -> 192.5.5.241 ip_id=0x286a tot=56 UDP 64530->53 ulen=36 mf=0 dns_q=''
1797178643.755 vif488.0 10.137.0.15 -> 193.0.14.129 ip_id=0x7066 tot=56 UDP 60769->53 ulen=36 mf=0 dns_q=''
1797178644.508 vif488.0 10.137.0.15 -> 192.112.36.4 ip_id=0x5e33 tot=56 UDP 57031->53 ulen=36 mf=0 dns_q=''
1797178645.261 vif488.0 10.137.0.15 -> 199.7.83.42 ip_id=0xf475 tot=56 UDP 24390->53 ulen=36 mf=0 dns_q=''
1797178646.014 vif488.0 10.137.0.15 -> 192.33.4.12 ip_id=0x2fb3 tot=56 UDP 42473->53 ulen=36 mf=0 dns_q=''
1797178646.391 vif488.0 10.137.0.15 -> 198.97.190.53 ip_id=0x2b03 tot=56 UDP 28377->53 ulen=36 mf=0 dns_q=''
1797178647.144 vif488.0 10.137.0.15 -> 170.247.170.2 ip_id=0xec96 tot=56 UDP 21519->53 ulen=36 mf=0 dns_q=''
1797178647.897 vif488.0 10.137.0.15 -> 202.12.27.33 ip_id=0x7f78 tot=56 UDP 38128->53 ulen=36 mf=0 dns_q=''
--- dnshole-console.txt (last 35 lines) ---
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [blkfront] Negotiated a multi-page ring (size 2 ** 2 pages)
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [blkfront] Blkfront.alloc ring Blkif.51712 header_size = 64; index slot size = 112; number of entries = 128
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [qubes.db] connected
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.014 s
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [net-xen channel] connect 0
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=475
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:475/vif:0
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-13 16:16:56] 2026-12-13T16:16:56-00:00: [INFO] [dao] Watching backend/vif
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.16"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-ip" = "10.137.0.16"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-gateway" = "10.137.0.15"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-header" = "# Generated by Qubes Core on Sun Dec 13 16:17:00 2026\n*filter\n:INPUT DROP [0:0]\n:FORWARD DROP [0:0]\n:OUTPUT ACCEPT [0:0]\n-A INPUT -i vif+ -p udp -m udp --dport 68 -j DROP\n-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A INPUT -p icmp -j ACCEPT\n-A INPUT -i lo -j ACCEPT\n-A INPUT -j REJECT --reject-with icmp-host-prohibited\n-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A FORWARD -i vif+ -o vif+ -j DROP\nCOMMIT\n"
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-domainrules/489" = "*filter\n-A FORWARD -s 10.137.0.16 -j ACCEPT\n-A FORWARD -s 10.137.0.16 -j DROP\nCOMMIT\n"
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [qubes.db] got update: "/qubes-iptables" = "reload"
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=489 device_id=0
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.16 (fe:ff:ff:ff:ff:ff)
[2026-12-13 16:17:05] 2026-12-13T16:17:05-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.16/"
[2026-12-13 16:17:05] 2026-12-13T16:17:05-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:17:05] 2026-12-13T16:17:05-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:17:05] 2026-12-13T16:17:05-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:17:09] 2026-12-13T16:17:09-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client
```

</details>

<details><summary>#14 db3cdc8d (qubes-dnshole.xen ecd2a971...), deny mode and <code>--pass=true</code></summary>

```text
================ DNShole PASS: pr14 (e2e-mv2t-dns-pr14, kernelopts='') 2026-12-13T16:15:50Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-dns-pr14/vmlinuz",
kernelopts: ''
ecd2a971b3801838645040d60d7ea2b82f4348ec27f329988b08527a004e4ae4  /var/lib/qubes/vm-kernels/e2e-mv2t-dns-pr14/vmlinuz
client_ip=10.137.0.16 dns_domid=481
capture started; probe starts at 16:16:08.093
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
1797178568.043 vif481.0 10.137.0.15 -> 10.139.1.1 ip_id=0x543f tot=57 UDP 34853->53 ulen=37 mf=0 dns_q='example.com'
1797178568.043 vif481.0 10.139.1.1 -> 10.137.0.15 ip_id=0xe867 tot=73 UDP 53->34853 ulen=53 mf=0 dns_q='example.com'
1797178568.043 vif481.0 10.137.0.15 -> 10.139.1.1 ip_id=0x5441 tot=57 UDP 28236->53 ulen=37 mf=0 dns_q='example.com'
1797178568.043 vif481.0 10.139.1.1 -> 10.137.0.15 ip_id=0xe868 tot=73 UDP 53->28236 ulen=53 mf=0 dns_q='example.com'
1797178573.555 vif481.0 10.137.0.15 -> 10.139.1.1 ip_id=0xe70e tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178573.556 vif481.0 10.139.1.1 -> 10.137.0.15 ip_id=0x90c0 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178574.575 vif481.0 10.137.0.15 -> 10.139.1.1 ip_id=0xe8d5 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178574.575 vif481.0 10.139.1.1 -> 10.137.0.15 ip_id=0x917c tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178574.576 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0x90d8 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178574.576 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x6839 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178575.599 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0x918a tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178575.599 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x6c0e tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178575.601 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0xffe6 tot=52 TCP 50046->80 flags=0x02 mf=0
1797178575.601 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0000 tot=52 TCP 80->50046 flags=0x12 mf=0
1797178575.601 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0xffe7 tot=40 TCP 50046->80 flags=0x10 mf=0
1797178575.601 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0xffe8 tot=58 TCP 50046->80 flags=0x18 mf=0
1797178575.601 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x249d tot=40 TCP 80->50046 flags=0x10 mf=0
1797178575.601 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x249e tot=95 TCP 80->50046 flags=0x18 mf=0
1797178575.601 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0xffe9 tot=40 TCP 50046->80 flags=0x10 mf=0
1797178575.602 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x249f tot=40 TCP 80->50046 flags=0x11 mf=0
1797178575.602 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0xffea tot=40 TCP 50046->80 flags=0x11 mf=0
1797178575.602 vif481.0 93.184.215.14 -> 10.137.0.15 ip_id=0x24a0 tot=40 TCP 80->50046 flags=0x10 mf=0
1797178575.602 vif481.0 10.137.0.15 -> 93.184.215.14 ip_id=0xffeb tot=40 TCP 50046->80 flags=0x10 mf=0
1797178575.987 vif481.0 10.137.0.15 -> 192.33.4.12 ip_id=0x36ec tot=56 UDP 26704->53 ulen=36 mf=0 dns_q=''
1797178575.987 vif481.0 10.137.0.13 -> 10.137.0.15 ip_id=0xa236 tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178576.364 vif481.0 10.137.0.15 -> 192.33.4.12 ip_id=0x5b1a tot=56 UDP 12762->53 ulen=36 mf=0 dns_q=''
1797178576.364 vif481.0 10.137.0.13 -> 10.137.0.15 ip_id=0xa399 tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178577.117 vif481.0 10.137.0.15 -> 192.58.128.30 ip_id=0x3c05 tot=56 UDP 15276->53 ulen=36 mf=0 dns_q=''
1797178577.117 vif481.0 10.137.0.13 -> 10.137.0.15 ip_id=0xa4da tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178577.493 vif481.0 10.137.0.15 -> 192.58.128.30 ip_id=0xa4a8 tot=56 UDP 6862->53 ulen=36 mf=0 dns_q=''
1797178578.246 vif481.0 10.137.0.15 -> 198.97.190.53 ip_id=0xb354 tot=56 UDP 24434->53 ulen=36 mf=0 dns_q=''
1797178578.623 vif481.0 10.137.0.15 -> 199.7.91.13 ip_id=0x9618 tot=56 UDP 33812->53 ulen=36 mf=0 dns_q=''
1797178578.999 vif481.0 10.137.0.15 -> 198.41.0.4 ip_id=0x65a8 tot=56 UDP 53282->53 ulen=36 mf=0 dns_q=''
1797178579.376 vif481.0 10.137.0.15 -> 192.203.230.10 ip_id=0xb00c tot=56 UDP 59189->53 ulen=36 mf=0 dns_q=''
1797178579.753 vif481.0 10.137.0.15 -> 198.41.0.4 ip_id=0x50fc tot=56 UDP 12608->53 ulen=36 mf=0 dns_q=''
1797178580.506 vif481.0 10.137.0.15 -> 192.203.230.10 ip_id=0x759e tot=56 UDP 62721->53 ulen=36 mf=0 dns_q=''
1797178581.259 vif481.0 10.137.0.15 -> 170.247.170.2 ip_id=0x4fc4 tot=56 UDP 49184->53 ulen=36 mf=0 dns_q=''
1797178581.636 vif481.0 10.137.0.15 -> 192.36.148.17 ip_id=0xc9b4 tot=56 UDP 47021->53 ulen=36 mf=0 dns_q=''
1797178582.012 vif481.0 10.137.0.15 -> 170.247.170.2 ip_id=0xab52 tot=56 UDP 43873->53 ulen=36 mf=0 dns_q=''
1797178582.766 vif481.0 10.137.0.15 -> 192.5.5.241 ip_id=0x7a77 tot=56 UDP 46464->53 ulen=36 mf=0 dns_q=''
--- dnshole-console.txt (last 35 lines) ---
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.014 s
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [net-xen channel] connect 0
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=475
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:475/vif:0
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-13 16:15:55] 2026-12-13T16:15:55-00:00: [INFO] [dao] Watching backend/vif
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.16"
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-ip" = "10.137.0.16"
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-gateway" = "10.137.0.15"
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:15:58] 2026-12-13T16:15:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:15:59] 2026-12-13T16:15:59-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-header" = "# Generated by Qubes Core on Sun Dec 13 16:15:59 2026\n*filter\n:INPUT DROP [0:0]\n:FORWARD DROP [0:0]\n:OUTPUT ACCEPT [0:0]\n-A INPUT -i vif+ -p udp -m udp --dport 68 -j DROP\n-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A INPUT -p icmp -j ACCEPT\n-A INPUT -i lo -j ACCEPT\n-A INPUT -j REJECT --reject-with icmp-host-prohibited\n-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A FORWARD -i vif+ -o vif+ -j DROP\nCOMMIT\n"
[2026-12-13 16:15:59] 2026-12-13T16:15:59-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-domainrules/482" = "*filter\n-A FORWARD -s 10.137.0.16 -j ACCEPT\n-A FORWARD -s 10.137.0.16 -j DROP\nCOMMIT\n"
[2026-12-13 16:15:59] 2026-12-13T16:15:59-00:00: [INFO] [qubes.db] got update: "/qubes-iptables" = "reload"
[2026-12-13 16:16:02] 2026-12-13T16:16:02-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=482 device_id=0
[2026-12-13 16:16:02] 2026-12-13T16:16:02-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-13 16:16:02] 2026-12-13T16:16:02-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-13 16:16:02] 2026-12-13T16:16:02-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-13 16:16:02] 2026-12-13T16:16:02-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.16 (fe:ff:ff:ff:ff:ff)
[2026-12-13 16:16:04] 2026-12-13T16:16:04-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.16/"
[2026-12-13 16:16:04] 2026-12-13T16:16:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:16:04] 2026-12-13T16:16:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:16:04] 2026-12-13T16:16:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:16:08] 2026-12-13T16:16:08-00:00: [WARNING] [unikernel] Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)
[2026-12-13 16:16:08] 2026-12-13T16:16:08-00:00: [WARNING] [unikernel] Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)
[2026-12-13 16:16:08] 2026-12-13T16:16:08-00:00: [WARNING] [application] UDP non DNS packet for DNS address (requested by 10.137.0.16): drop
[2026-12-13 16:16:10] 2026-12-13T16:16:10-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
[2026-12-13 16:16:11] 2026-12-13T16:16:11-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
[2026-12-13 16:16:11] 2026-12-13T16:16:11-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
[2026-12-13 16:16:12] 2026-12-13T16:16:12-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop

================ DNShole PASS: pr14-pass (e2e-mv2t-dns-pr14, kernelopts='--pass=true') 2026-12-13T16:17:49Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-dns-pr14/vmlinuz",
kernelopts: '--pass=true'
ecd2a971b3801838645040d60d7ea2b82f4348ec27f329988b08527a004e4ae4  /var/lib/qubes/vm-kernels/e2e-mv2t-dns-pr14/vmlinuz
client_ip=10.137.0.16 dns_domid=494
capture started; probe starts at 16:18:09.035
1_allowed_example_com: OK(rcode=0 an=1 addrs=['127.0.0.1'])
2_blocked_direct: OK(rcode=0 an=1 addrs=['198.51.100.99'])
3a_sport53111_listed_first: OK(rcode=0 an=1 addrs=['198.51.100.99'])
3b_sport53111_unlisted_reused: OK(rcode=0 an=1 addrs=['127.0.0.1'])
4_sent_spoofed_src_10.137.0.250: 2 packets sent
5a_udp5353_blocked_dns: OK(rcode=0 an=1 addrs=['198.51.100.99'])
5b_udp5353_nondns_payload: DROPPED(TimeoutError)
5c_tcp53_to_resolver: DROPPED(TimeoutError)
5c_tcp5353_to_resolver: DROPPED(TimeoutError)
6a_regression_ping_resolver_10.139.1.1: rc=0
6b_regression_ping_web_93.184.215.14: rc=0
6c_regression_http_93.184.215.14: OK('DNSHOLE_WEB_OK!')
--- uplink.txt (packets leaving dnshole toward upstream) ---
1797178689.042 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xd209 tot=66 UDP 18586->53 ulen=46 mf=0 dns_q='blocked.example.test'
1797178689.042 vif494.0 10.139.1.1 -> 10.137.0.15 ip_id=0xe616 tot=82 UDP 53->18586 ulen=62 mf=0 dns_q='blocked.example.test'
1797178689.043 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xd20a tot=65 UDP 8045->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178689.044 vif494.0 10.139.1.1 -> 10.137.0.15 ip_id=0xe618 tot=81 UDP 53->8045 ulen=61 mf=0 dns_q='tracker.example.com'
1797178689.445 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xd340 tot=65 UDP 59265->5353 ulen=45 mf=0
1797178689.445 vif494.0 10.139.1.1 -> 10.137.0.15 ip_id=0xe6e3 tot=81 UDP 5353->59265 ulen=61 mf=0
1797178694.562 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xf80f tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178694.562 vif494.0 10.139.1.1 -> 10.137.0.15 ip_id=0x1366 tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178695.566 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xf951 tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178695.566 vif494.0 10.139.1.1 -> 10.137.0.15 ip_id=0x16bf tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178695.570 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x80da tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178695.570 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0x574f tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178696.590 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x83de tot=84 ICMP type=8 code=0 pay=64 mf=0
1797178696.590 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0x58dc tot=84 ICMP type=0 code=0 pay=64 mf=0
1797178696.591 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x0f3a tot=52 TCP 38574->80 flags=0x02 mf=0
1797178696.591 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0x0000 tot=52 TCP 80->38574 flags=0x12 mf=0
1797178696.591 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x0f3b tot=40 TCP 38574->80 flags=0x10 mf=0
1797178696.591 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x0f3c tot=58 TCP 38574->80 flags=0x18 mf=0
1797178696.591 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcce2 tot=40 TCP 80->38574 flags=0x10 mf=0
1797178696.591 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcce3 tot=95 TCP 80->38574 flags=0x18 mf=0
1797178696.591 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcce4 tot=40 TCP 80->38574 flags=0x11 mf=0
1797178696.592 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x0f3d tot=40 TCP 38574->80 flags=0x10 mf=0
1797178696.592 vif494.0 10.137.0.15 -> 93.184.215.14 ip_id=0x0f3e tot=40 TCP 38574->80 flags=0x11 mf=0
1797178696.592 vif494.0 93.184.215.14 -> 10.137.0.15 ip_id=0xcce5 tot=40 TCP 80->38574 flags=0x10 mf=0
1797178696.796 vif494.0 10.137.0.15 -> 198.41.0.4 ip_id=0x2200 tot=56 UDP 722->53 ulen=36 mf=0 dns_q=''
1797178696.796 vif494.0 10.137.0.13 -> 10.137.0.15 ip_id=0x64dc tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178697.173 vif494.0 10.137.0.15 -> 202.12.27.33 ip_id=0xeca9 tot=56 UDP 14367->53 ulen=36 mf=0 dns_q=''
1797178697.173 vif494.0 10.137.0.13 -> 10.137.0.15 ip_id=0x65fa tot=84 ICMP type=3 code=0 pay=64 mf=0
1797178697.550 vif494.0 10.137.0.15 -> 192.33.4.12 ip_id=0x26cc tot=56 UDP 54246->53 ulen=36 mf=0 dns_q=''
1797178697.927 vif494.0 10.137.0.15 -> 192.33.4.12 ip_id=0xe808 tot=56 UDP 3543->53 ulen=36 mf=0 dns_q=''
1797178698.679 vif494.0 10.137.0.15 -> 198.41.0.4 ip_id=0x009a tot=56 UDP 1541->53 ulen=36 mf=0 dns_q=''
1797178699.432 vif494.0 10.137.0.15 -> 170.247.170.2 ip_id=0xff8f tot=56 UDP 44536->53 ulen=36 mf=0 dns_q=''
1797178699.809 vif494.0 10.137.0.15 -> 192.36.148.17 ip_id=0xa4df tot=56 UDP 59174->53 ulen=36 mf=0 dns_q=''
1797178700.186 vif494.0 10.137.0.15 -> 193.0.14.129 ip_id=0xf8b9 tot=56 UDP 58679->53 ulen=36 mf=0 dns_q=''
1797178700.562 vif494.0 10.137.0.15 -> 192.58.128.30 ip_id=0x7485 tot=56 UDP 18830->53 ulen=36 mf=0 dns_q=''
1797178700.939 vif494.0 10.137.0.15 -> 199.7.91.13 ip_id=0x0932 tot=56 UDP 26320->53 ulen=36 mf=0 dns_q=''
1797178701.316 vif494.0 10.137.0.15 -> 192.58.128.30 ip_id=0x0731 tot=56 UDP 37004->53 ulen=36 mf=0 dns_q=''
1797178702.069 vif494.0 10.137.0.15 -> 202.12.27.33 ip_id=0xc5c5 tot=56 UDP 46841->53 ulen=36 mf=0 dns_q=''
--- dnshole-console.txt (last 35 lines) ---
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.014 s
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [net-xen channel] connect 0
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=475
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:475/vif:0
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-13 16:17:56] 2026-12-13T16:17:56-00:00: [INFO] [dao] Watching backend/vif
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.16"
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-ip" = "10.137.0.16"
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.16/visible-gateway" = "10.137.0.15"
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:17:59] 2026-12-13T16:17:59-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:18:00] 2026-12-13T16:18:00-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-header" = "# Generated by Qubes Core on Sun Dec 13 16:18:00 2026\n*filter\n:INPUT DROP [0:0]\n:FORWARD DROP [0:0]\n:OUTPUT ACCEPT [0:0]\n-A INPUT -i vif+ -p udp -m udp --dport 68 -j DROP\n-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A INPUT -p icmp -j ACCEPT\n-A INPUT -i lo -j ACCEPT\n-A INPUT -j REJECT --reject-with icmp-host-prohibited\n-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT\n-A FORWARD -i vif+ -o vif+ -j DROP\nCOMMIT\n"
[2026-12-13 16:18:00] 2026-12-13T16:18:00-00:00: [INFO] [qubes.db] got update: "/qubes-iptables-domainrules/495" = "*filter\n-A FORWARD -s 10.137.0.16 -j ACCEPT\n-A FORWARD -s 10.137.0.16 -j DROP\nCOMMIT\n"
[2026-12-13 16:18:00] 2026-12-13T16:18:00-00:00: [INFO] [qubes.db] got update: "/qubes-iptables" = "reload"
[2026-12-13 16:18:03] 2026-12-13T16:18:03-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=495 device_id=0
[2026-12-13 16:18:03] 2026-12-13T16:18:03-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-13 16:18:03] 2026-12-13T16:18:03-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-13 16:18:03] 2026-12-13T16:18:03-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-13 16:18:03] 2026-12-13T16:18:03-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.16 (fe:ff:ff:ff:ff:ff)
[2026-12-13 16:18:05] 2026-12-13T16:18:05-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.16/"
[2026-12-13 16:18:05] 2026-12-13T16:18:05-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/policy" = "drop"
[2026-12-13 16:18:05] 2026-12-13T16:18:05-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16/0000" = "action=accept"
[2026-12-13 16:18:05] 2026-12-13T16:18:05-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.16" = ""
[2026-12-13 16:18:09] 2026-12-13T16:18:09-00:00: [WARNING] [unikernel] Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)
[2026-12-13 16:18:09] 2026-12-13T16:18:09-00:00: [WARNING] [unikernel] Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)
[2026-12-13 16:18:09] 2026-12-13T16:18:09-00:00: [WARNING] [application] UDP non DNS packet for DNS address (requested by 10.137.0.16): drop
[2026-12-13 16:18:11] 2026-12-13T16:18:11-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
[2026-12-13 16:18:12] 2026-12-13T16:18:12-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
2026-12-13T16:18:12-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
[2026-12-13 16:18:13] 2026-12-13T16:18:13-00:00: [WARNING] [application] TCP for DNS is not supported (requested by 10.137.0.16): drop
```

</details>

Full record with commands, versions, raw logs and packet captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/08047201c706a216017d33145d4b82902788787a/proofs/palainp__qubes-mirage-dnshole__14/README.md

Written with AI assistance.

~~~~
