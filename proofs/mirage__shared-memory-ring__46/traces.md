<details><summary>Environment and versions</summary>

```text
date_utc: 2026-12-12T10:38:28Z
pr: mirage/shared-memory-ring#46
base_sha: 8278e6ea61c49438831ec1a18793eb9fc3d81c67
head_sha: 7b0bbbc2c1129284c507af2135be08cf0d712c35
unikernel_harness: mirage/qubes-mirage-firewall 1c582c8
dom0_uname: 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.l1pr1005.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
gcc-16.2.1-3.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
xen-runtime-4.21.2-6.fc44.x86_64
6.18.64-1.qubes.fc41.x86_64
```

</details>

<details><summary>Before (Ring.Rpc.Back): main 8278e6ea crashes firewall and cuts off innocent client</summary>

```text
================ Ring.Rpc.Back PASS: base (e2e-l6-smr-base) 2026-12-12T10:38:54Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-smr-base/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-l6-smr-base/vmlinuz
--- 1. Baseline innocent client traffic BEFORE ring corruption ---
[before_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1001ms
[before_attack] dns_query: OK(ip=198.51.100.7)
[before_attack] udp_echo: OK(b'ECHO:good-udp')
[before_attack] http_get: OK('SMR_OK!')
Name                                        ID   Mem VCPUs	State	Time(s)
e2e-l6-sfw                                 976    64     1     -b----       0.1
--- 2. Hostile peer e2e-l6-sbad sends 3 valid TX requests then bogus req_prod=1 (< req_cons=3) ---
[smr46-front] backend domid=976 path=/local/domain/976/backend/vif/978/0
[smr46-front] backend state=2
[smr46-front] allocated tx_gref=1173 rx_gref=1205 data_gref=1204 evtchn=19
[smr46-front] connected! backend state=4
[smr46-front] baseline TX done: req_prod=3 rsp_prod=3
[smr46-front] injected bogus req_prod=0x1 (1), notified evtchn
--- 3. Firewall state after bogus req_prod ---
e2e-l6-sfw is an invalid domain identifier (rc=-6)
FIREWALL_DOMAIN_CRASHED_DEAD
--- 4. Innocent client traffic AFTER ring corruption ---
[after_attack] ping_198.51.100.7: rc=1 2 packets transmitted, 0 received, 100% packet loss, time 1058ms
[after_attack] dns_query: ERR(OSError)
[after_attack] udp_echo: ERR(OSError)
[after_attack] http_get: ERR(OSError)
--- 5. Firewall console (tail) ---
[2026-12-12 10:39:14] 2026-12-12T10:39:14-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 10:39:14] 2026-12-12T10:39:14-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
2026-12-12T10:39:18-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=978 device_id=0
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 19
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [INFO] [dispatcher] Client 978:0 (IP: 10.137.0.100) ready
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.100
[2026-12-12 10:39:18] 0   any   accept
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [WARNING] [dispatcher] Ignored unknown ARP message: ARP address types are not IPv4 and Ethernet
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [WARNING] [dispatcher] Ignored unknown ARP message: ARP address types are not IPv4 and Ethernet
[2026-12-12 10:39:18] 2026-12-12T10:39:18-00:00: [WARNING] [dispatcher] Ignored unknown ARP message: ARP address types are not IPv4 and Ethernet
[2026-12-12 10:39:18] Fatal error: allocation failure during minor GC
[2026-12-12 10:39:18] Aborted
[2026-12-12 10:39:18] Solo5: solo5_abort() called
```

</details>

<details><summary>After (Ring.Rpc.Back): PR head 7b0bbbc2 rejects impossible req_prod and keeps innocent client online</summary>

```text
================ Ring.Rpc.Back PASS: head (e2e-l6-smr-head) 2026-12-12T10:39:42Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-smr-head/vmlinuz",
358b95dbaa6b45a7de86404e774274e011f1d522f1d2d3326a04c522396e22c4  /var/lib/qubes/vm-kernels/e2e-l6-smr-head/vmlinuz
--- 1. Baseline innocent client traffic BEFORE ring corruption ---
[before_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1003ms
[before_attack] dns_query: OK(ip=198.51.100.7)
[before_attack] udp_echo: OK(b'ECHO:good-udp')
[before_attack] http_get: OK('SMR_OK!')
Name                                        ID   Mem VCPUs	State	Time(s)
e2e-l6-sfw                                 979    64     1     -b----       0.0
--- 2. Hostile peer e2e-l6-sbad sends 3 valid TX requests then bogus req_prod=1 (< req_cons=3) ---
[smr46-front] backend domid=979 path=/local/domain/979/backend/vif/982/0
[smr46-front] backend state=2
[smr46-front] allocated tx_gref=836 rx_gref=837 data_gref=838 evtchn=19
[smr46-front] connected! backend state=4
[smr46-front] baseline TX done: req_prod=3 rsp_prod=3
[smr46-front] injected bogus req_prod=0x1 (1), notified evtchn
--- 3. Firewall state after bogus req_prod ---
Name                                        ID   Mem VCPUs	State	Time(s)
e2e-l6-sfw                                 979    64     1     -b----       0.0
--- 4. Innocent client traffic AFTER ring corruption ---
[after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1027ms
[after_attack] dns_query: OK(ip=198.51.100.7)
[after_attack] udp_echo: OK(b'ECHO:good-udp')
[after_attack] http_get: OK('SMR_OK!')
--- 5. Firewall console (tail) ---
[2026-12-12 10:40:21] 2026-12-12T10:40:21-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.100/"
[2026-12-12 10:40:21] 2026-12-12T10:40:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.100/policy" = "drop"
[2026-12-12 10:40:21] 2026-12-12T10:40:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.100/0000" = "action=accept"
[2026-12-12 10:40:21] 2026-12-12T10:40:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.100" = ""
2026-12-12T10:40:26-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=982 device_id=0
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 19
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [INFO] [dispatcher] Client 982:0 (IP: 10.137.0.100) ready
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.100
[2026-12-12 10:40:26] 0   any   accept
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [WARNING] [dispatcher] Ignored unknown ARP message: ARP address types are not IPv4 and Ethernet
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [WARNING] [dispatcher] Ignored unknown ARP message: ARP address types are not IPv4 and Ethernet
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [WARNING] [dispatcher] Ignored unknown ARP message: ARP address types are not IPv4 and Ethernet
[2026-12-12 10:40:26] 2026-12-12T10:40:26-00:00: [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")
```

</details>

<details><summary>Before & After (Ring.Rpc.Front): main 8278e6ea crash vs PR head 7b0bbbc2 clean rejection</summary>

```text
================ Ring.Rpc.Front PASS: base (e2e-l6-smr-base) 2026-12-12T10:40:58Z ================
fw_domid=987
[smr46-netback] fw_domid=987 rx_ref=10 prev(req=263,rsp=7) -> injected rsp_prod=0xfffffff0 (lport=18)
Name                                        ID   Mem VCPUs	State	Time(s)
e2e-l6-sfw                                 987    64     1     --psc-       0.1
--- Firewall console (tail) ---
[2026-12-12 10:41:03]                                           DNS primary resolver:       10.139.1.1
[2026-12-12 10:41:03]                                           DNS secondary resolver:     10.139.1.2
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=975
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:975/vif:0
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.98 (00:16:3e:5e:6c:00)
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.98 (00:16:3e:5e:6c:00)
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [udp] UDP layer connected on 10.137.0.98/0
[2026-12-12 10:41:03] 2026-12-12T10:41:03-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 10:41:06] Fatal error: allocation failure during minor GC
[2026-12-12 10:41:06] Aborted
[2026-12-12 10:41:06] Solo5: solo5_abort() called

---
================ Ring.Rpc.Front PASS: head (e2e-l6-smr-head) 2026-12-12T10:41:10Z ================
fw_domid=988
[smr46-netback] fw_domid=988 rx_ref=10 prev(req=263,rsp=7) -> injected rsp_prod=0xfffffff0 (lport=18)
Name                                        ID   Mem VCPUs	State	Time(s)
e2e-l6-sfw                                 988    64     1     -b----       0.1
--- Firewall console (tail) ---
[2026-12-12 10:41:23]                                           NetVM IP on uplink network: 10.137.0.97
[2026-12-12 10:41:23]                                           Our IP on client networks:  10.137.0.98
[2026-12-12 10:41:23]                                           DNS primary resolver:       10.139.1.1
[2026-12-12 10:41:23]                                           DNS secondary resolver:     10.139.1.2
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=975
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:975/vif:0
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.98 (00:16:3e:5e:6c:00)
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.98 (00:16:3e:5e:6c:00)
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [udp] UDP layer connected on 10.137.0.98/0
[2026-12-12 10:41:23] 2026-12-12T10:41:23-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 10:41:26] 2026-12-12T10:41:26-00:00: [ERROR] [net-xen channel] [Frontend-RX] Failed to read the ring: Failure("Ring.Rpc.Front.ack_responses: Netif.RX.0: impossible rsp_prod 4294967280 (rsp_cons 7, 256 slots)")
```

</details>

<details><summary>Reproducible Mirage Xen build output</summary>

```text
-> installed solo5.0.12.1
-> installed ocaml-solo5.1.3.5
Done.
 ↳ install external dependencies for monorepo
==> Using lockfile mirage/qubes-firewall-xen.opam.locked
The dependencies have been installed. Run 'make build' to build the unikernel.
 ↳ fetch monorepo dependencies in the duniverse folder
==> Using lockfile mirage/qubes-firewall-xen.opam.locked
Successfully pulled 60/60 repositories
The sources have been pulled to the duniverse folder. Run 'make build' to build the unikernel.
dune build --profile release --root . ./dist
+ make unikernel
gmake[1]: Entering directory '/tmp/orb-build/_build/solo5/duniverse/mirage-xen/lib/bindings'
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o bmap.o bmap.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o clock_stubs.o clock_stubs.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o evtchn.o evtchn.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o gnttab.o gnttab.c
ocamlfind -toolchain solo5 ocamlopt -ccopt "-I ./include/ -O2 -std=c99 -Wall -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"   -c -o main.o main.c
ar r libmirage-xen_bindings.a bmap.o clock_stubs.o evtchn.o gnttab.o main.o
gmake[1]: Leaving directory '/tmp/orb-build/_build/solo5/duniverse/mirage-xen/lib/bindings'
ar: creating libmirage-xen_bindings.a
Your unikernel binary is now ready in ./dist/qubes-firewall.xen
Execute the binary using solo5-hvt, solo5-spt, xl, ...
cp dist/qubes-firewall.xen dist/qubes-firewall.xen.debug
strip dist/qubes-firewall.xen
cp dist/qubes-firewall.xen .
sha256sum qubes-firewall.xen
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  qubes-firewall.xen
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/kernels/smr46-base.xen
=== Building smr46-base done 2026-12-12T09:49:28Z ===

---
-> installed solo5.0.12.1
-> installed ocaml-solo5.1.3.5
Done.
 ↳ install external dependencies for monorepo
==> Using lockfile mirage/qubes-firewall-xen.opam.locked
The dependencies have been installed. Run 'make build' to build the unikernel.
 ↳ fetch monorepo dependencies in the duniverse folder
==> Using lockfile mirage/qubes-firewall-xen.opam.locked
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
Your unikernel binary is now ready in ./dist/qubes-firewall.xen
Execute the binary using solo5-hvt, solo5-spt, xl, ...
cp dist/qubes-firewall.xen dist/qubes-firewall.xen.debug
strip dist/qubes-firewall.xen
cp dist/qubes-firewall.xen .
sha256sum qubes-firewall.xen
358b95dbaa6b45a7de86404e774274e011f1d522f1d2d3326a04c522396e22c4  qubes-firewall.xen
358b95dbaa6b45a7de86404e774274e011f1d522f1d2d3326a04c522396e22c4  /srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/kernels/smr46-head.xen
=== Building smr46-head done 2026-12-12T10:04:53Z ===
```

</details>
