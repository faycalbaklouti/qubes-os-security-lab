<details><summary>Environment and versions</summary>

```text
date_utc: 2026-12-12T13:10:31Z
pr: palainp/qubes-mirage-dnshole#13
base_sha: 2ea93b74cb2dd6fb74af8bd25fe31c52959c3883
head_sha: 7781c7e8106cf4845273c6a223ef83af19231aa3
dom0_uname: 6.18.64-1.qubes.fc41.x86_64
dom0_ksm_run: 0
xen_version            : 4.19.6
qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
python3-3.14.10-2.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
6.18.64-1.qubes.fc41.x86_64
```

</details>

<details><summary>Before: main 2ea93b74 (qubes-dnshole.xen 59ae6ee6...)</summary>

```text
================ DNShole PASS: base (e2e-l6-dns-base) 2026-12-12T13:10:48Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-dns-base/vmlinuz",
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  /var/lib/qubes/vm-kernels/e2e-l6-dns-base/vmlinuz
client_ip=10.137.0.64 dns_domid=1445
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
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [blkfront] Blkfront.plug id=51712
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [blkfront] Blkback advertises multi-page ring (size 2 ** 4 pages)
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [blkfront] Negotiated a multi-page ring (size 2 ** 2 pages)
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [blkfront] Blkfront.alloc ring Blkif.51712 header_size = 64; index slot size = 112; number of entries = 128
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [qubes.db] connected
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.010 s
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=1444
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:1444/vif:0
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 13:10:54] 2026-12-12T13:10:54-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.64"
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.64/visible-ip" = "10.137.0.64"
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.64/visible-gateway" = "10.137.0.63"
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/policy" = "drop"
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/0000" = "action=accept"
[2026-12-12 13:10:58] 2026-12-12T13:10:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64" = ""
[2026-12-12 13:11:02] 2026-12-12T13:11:02-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=1446 device_id=0
[2026-12-12 13:11:02] 2026-12-12T13:11:02-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-12 13:11:02] 2026-12-12T13:11:02-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 13:11:02] 2026-12-12T13:11:02-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 13:11:02] 2026-12-12T13:11:02-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.64 (fe:ff:ff:ff:ff:ff)
2026-12-12T13:11:04-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.64/"
[2026-12-12 13:11:04] 2026-12-12T13:11:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/policy" = "drop"
[2026-12-12 13:11:04] 2026-12-12T13:11:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/0000" = "action=accept"
[2026-12-12 13:11:04] 2026-12-12T13:11:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64" = ""
[2026-12-12 13:12:04] 2026-12-12T13:12:04-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client
[2026-12-12 13:12:04] 2026-12-12T13:12:04-00:00: [WARNING] [application] 10.137.0.250 does not exist as a client
```

</details>

<details><summary>After: PR head 7781c7e8 (qubes-dnshole.xen 16df72c6...) + non-53 & normal-use regression</summary>

```text
================ DNShole PASS: head (e2e-l6-dns-head) 2026-12-12T13:12:12Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-dns-head/vmlinuz",
16df72c6bb0c674b55ec485c39e3b54182a4deedaa0790866d3d8d342b87c206  /var/lib/qubes/vm-kernels/e2e-l6-dns-head/vmlinuz
client_ip=10.137.0.64 dns_domid=1451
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
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [qubes.db] connected
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [unikernel] QubesDB, qrexec and GUI agents connected in 0.009 s
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [unikernel] parsing tracking.txt
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=1444
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 8
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:1444/vif:0
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 13:12:24] 2026-12-12T13:12:24-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.64"
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.64/visible-ip" = "10.137.0.64"
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.64/visible-gateway" = "10.137.0.63"
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/policy" = "drop"
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/0000" = "action=accept"
[2026-12-12 13:12:28] 2026-12-12T13:12:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64" = ""
[2026-12-12 13:12:34] 2026-12-12T13:12:34-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=1452 device_id=0
[2026-12-12 13:12:34] 2026-12-12T13:12:34-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 12
[2026-12-12 13:12:34] 2026-12-12T13:12:34-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 13:12:34] 2026-12-12T13:12:34-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 13:12:34] 2026-12-12T13:12:34-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.64 (fe:ff:ff:ff:ff:ff)
2026-12-12T13:12:36-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.64/"
[2026-12-12 13:12:36] 2026-12-12T13:12:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/policy" = "drop"
[2026-12-12 13:12:36] 2026-12-12T13:12:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64/0000" = "action=accept"
[2026-12-12 13:12:36] 2026-12-12T13:12:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.64" = ""
[2026-12-12 13:13:36] 2026-12-12T13:13:36-00:00: [WARNING] [unikernel] Dropping spoofed IPv4 packet from dom1452:10.137.0.64[00:16:3e:5e:6c:00] (src=10.137.0.250, dst=10.139.1.1)
[2026-12-12 13:13:36] 2026-12-12T13:13:36-00:00: [WARNING] [unikernel] Dropping spoofed IPv4 packet from dom1452:10.137.0.64[00:16:3e:5e:6c:00] (src=10.137.0.250, dst=10.139.1.1)
2026-12-12T13:13:38-00:00: [WARNING] [unikernel] Dropping TCP packet to DNS resolver from 10.137.0.64 to enforce DNS inspection
[2026-12-12 13:13:39] 2026-12-12T13:13:39-00:00: [WARNING] [unikernel] Dropping TCP packet to DNS resolver from 10.137.0.64 to enforce DNS inspection
2026-12-12T13:13:40-00:00: [WARNING] [unikernel] Dropping TCP packet to DNS resolver from 10.137.0.64 to enforce DNS inspection
[2026-12-12 13:13:41] 2026-12-12T13:13:41-00:00: [WARNING] [unikernel] Dropping TCP packet to DNS resolver from 10.137.0.64 to enforce DNS inspection
```

</details>

<details><summary>Reproducible Docker build and CI hash check</summary>

```text
-> removed   solo5.0.13.1
-> installed solo5.0.12.1
-> installed ocaml-solo5.1.3.5
Done.
 ↳ install external dependencies for monorepo
==> Using lockfile mirage/qubes-dnshole-xen.opam.locked
The dependencies have been installed. Run 'make build' to build the unikernel.
 ↳ fetch monorepo dependencies in the duniverse folder
==> Using lockfile mirage/qubes-dnshole-xen.opam.locked
Successfully pulled 60/60 repositories
The sources have been pulled to the duniverse folder. Run 'make build' to build the unikernel.
+ make unikernel
dune build --profile release --root . ./dist
gmake[1]: Entering directory '/tmp/orb-build/_build/solo5/duniverse/mirage-xen/lib/bindings'
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o bmap.o bmap.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o clock_stubs.o clock_stubs.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o evtchn.o evtchn.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o gnttab.o gnttab.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o main.o main.c
ar r libmirage-xen_bindings.a bmap.o clock_stubs.o evtchn.o gnttab.o main.o
gmake[1]: Leaving directory '/tmp/orb-build/_build/solo5/duniverse/mirage-xen/lib/bindings'
ar: creating libmirage-xen_bindings.a
Your unikernel binary is now ready in ./dist/qubes-dnshole.xen
Execute the binary using solo5-hvt, solo5-spt, xl, ...
cp dist/qubes-dnshole.xen dist/qubes-dnshole.xen.debug
strip dist/qubes-dnshole.xen
cp dist/qubes-dnshole.xen .
sha256sum qubes-dnshole.xen
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  qubes-dnshole.xen
59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92  dist/qubes-dnshole.xen

---

-> installed solo5.0.12.1
-> installed ocaml-solo5.1.3.5
Done.
 ↳ install external dependencies for monorepo
==> Using lockfile mirage/qubes-dnshole-xen.opam.locked
The dependencies have been installed. Run 'make build' to build the unikernel.
 ↳ fetch monorepo dependencies in the duniverse folder
==> Using lockfile mirage/qubes-dnshole-xen.opam.locked
Successfully pulled 60/60 repositories
The sources have been pulled to the duniverse folder. Run 'make build' to build the unikernel.
+ make unikernel
dune build --profile release --root . ./dist
gmake[1]: Entering directory '/tmp/orb-build/_build/solo5/duniverse/mirage-xen/lib/bindings'
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o bmap.o bmap.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o clock_stubs.o clock_stubs.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o evtchn.o evtchn.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o gnttab.o gnttab.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o main.o main.c
ar r libmirage-xen_bindings.a bmap.o clock_stubs.o evtchn.o gnttab.o main.o
gmake[1]: Leaving directory '/tmp/orb-build/_build/solo5/duniverse/mirage-xen/lib/bindings'
ar: creating libmirage-xen_bindings.a
Your unikernel binary is now ready in ./dist/qubes-dnshole.xen
Execute the binary using solo5-hvt, solo5-spt, xl, ...
cp dist/qubes-dnshole.xen dist/qubes-dnshole.xen.debug
strip dist/qubes-dnshole.xen
cp dist/qubes-dnshole.xen .
sha256sum qubes-dnshole.xen
16df72c6bb0c674b55ec485c39e3b54182a4deedaa0790866d3d8d342b87c206  qubes-dnshole.xen
CI_CHECK: SHA256 MATCHES
```

</details>
