A running HVM whose guest has no Xen PV network driver, such as Windows without the Qubes Windows Tools network driver, keeps using its old netvm after its `netvm` is changed, even after `netvm` is set to none. With this change qubesd refuses that change while the qube runs, so `netvm` no longer shows a path the traffic doesn't take.

Such a guest sends its traffic through the emulated network card, which is backed by a vif of the device-model stubdomain. libxl creates that vif as a copy of the guest's NIC when the domain is built, and a netvm change only detaches and re-attaches the guest's own PV vif. The old netvm keeps the stubdomain's vif, the qube's antispoofing entry and its firewall chain, so it keeps forwarding. Moving the stubdomain's vif to the new netvm needs libxl and stubdomain support, which is what QubesOS/qubes-issues#6829 waits for, so this PR doesn't close the issue.

The check reads `/local/domain/<stubdomain>/device/vif` from xenstore. The stubdomain removes that entry itself when the guest's PV drivers unplug the emulated card (`qemu-ifdown` in qubes-vmm-xen-stubdom-linux), so HVMs with PV network drivers still change netvm while running. Setting the netvm the qube already uses is still allowed. A change of the global `default_netvm` goes through the same check, so it is refused while such a qube runs on the default netvm; on stock it succeeds and leaves that qube on the old netvm in the same way.

Tested in a nested Qubes OS 4.3.2 lab: stock qubes-core-dom0 4.3.53-1 against 4.3.53 with this commit, built as an RPM (Xen 4.19.6-7, xen-hvm-stubdom-linux 4.3.4-1). The HVM runs the Fedora 44 template with `xen_netfront` blacklisted, so it has only its emulated rtl8139 card and gets its address from the stubdomain's DHCP server. It sends one UDP packet per second to <public-ip> and fetches `http://<public-ip>/` every two seconds. Each 20 s tcpdump window started after the step had finished:

| Step on the running HVM | stock 4.3.53-1 | with this change |
|---|---|---|
| `qvm-prefs test-hvm netvm test-fwb` | exit 0, `netvm` shows test-fwb; 116 HVM packets through test-fwa, 0 through test-fwb | exit 1, `Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm`; 83 through test-fwa, 0 through test-fwb |
| `qvm-prefs test-hvm netvm ''` | exit 0, `netvm` shows none; 78 through test-fwa, `curl` still gets 301 | exit 1, `netvm` stays test-fwa; 107 through test-fwa |
| shut down, set test-fwb, start | 118 through test-fwb, 0 through test-fwa | 117 through test-fwb, 0 through test-fwa |

In the first regression run, the HVM with PV network drivers showed no UDP packets on either net qube after the change with this build (30 on stock), because that script started the guest's traffic only after the change; with the traffic started before the change, both builds give the same counts. A PVH qube and an HVM that uses PV network drivers still switch test-fwa → test-fwb → none → test-fwa while running, with the traffic following each step, on both builds. The new unit test fails without the change and passes with it; `qubes/tests/vm`, `app.py`, `api_admin.py` and `firewall.py` give the same results on `main` and with the change. Not tested: a real Windows guest, and the MiniOS stubdomain (`linux-stubdom` feature false), which has no `qemu-ifdown` hook, so every netvm change of a running HVM using it would be refused. Raw logs and captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f79d3e463eacbe60e89634b960a6846cd1da30a3/proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change/README.md

<details><summary>Before: stock qubes-core-dom0 4.3.53-1 (05-repro.sh before)</summary>

```
== run-before start 2026-12-13T01:13:39Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
xen_version            : 4.19.6
domids: test-fwa=9 test-fwb=10 sys-net=5
  01:14:38 test-hvm started: domid 17, stubdomain test-hvm-dm domid 18
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 01:14:45 seq=4 http=301
  01:15:16 settle check: qvm-run to test-fwa took 0 s
  01:15:16 qvm-prefs test-hvm netvm = [test-fwa]
    guest vif   (xl network-list test-hvm):    backend-domid=9 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=9 state=4 
## 01:15:17 capture window A-netvm-fwa: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa  232 packets, 116 from/to the HVM address 10.137.0.25   first: 01:15:19.496376 vif18.0 In  IP 10.137.0.25.43111 > <public-ip>.distinct: UDP, length 28
   test-fwb    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
   sys-net       234 packets,   0 from/to the HVM address 10.137.0.25   first: 01:15:22.405914 vif9.0 In  IP 10.137.0.23.44617 > <public-ip>.distinct: UDP, length 28
### 01:15:41 STEP 1: qvm-prefs test-hvm netvm test-fwb
    exit code 0
  01:15:56 qvm-prefs test-hvm netvm = [test-fwb]
    guest vif   (xl network-list test-hvm):    backend-domid=10 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=9 state=4 
## 01:15:56 capture window B-after-netvm-fwb: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa  232 packets, 116 from/to the HVM address 10.137.0.25   first: 01:16:02.168718 vif18.0 In  IP 10.137.0.25.49075 > <public-ip>.distinct: UDP, length 28
   test-fwb    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
grep: write error: Broken pipe
   sys-net       234 packets,   0 from/to the HVM address 10.137.0.25   first: 01:16:02.246870 vif9.0 In  IP 10.137.0.23.49075 > <public-ip>.distinct: UDP, length 28
### 01:16:22 STEP 2: qvm-prefs test-hvm netvm '' (disconnect)
    exit code 0
  01:16:33 qvm-prefs test-hvm netvm = []
    guest vif   (xl network-list test-hvm):    
    stubdom vif (xl network-list test-hvm-dm): backend-domid=9 state=4 
## 01:16:33 capture window C-after-netvm-none: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa  156 packets,  78 from/to the HVM address 10.137.0.25   first: 01:16:35.719689 vif18.0 In  IP 10.137.0.25.51970 > <public-ip>.distinct: UDP, length 28
   test-fwb    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
   sys-net       132 packets,   0 from/to the HVM address 10.137.0.25   first: 01:16:37.038896 vif9.0 In  IP 10.137.0.23.43427 > <public-ip>.distinct: UDP, length 28
## 01:16:59 guest: last curl results and routes
    guest: 01:16:33 seq=92 http=301
    guest: 01:16:35 seq=94 http=301
    guest: 01:16:38 seq=96 http=301
    guest: 01:16:40 seq=98 http=301
    guest: 01:16:42 seq=100 http=301
    guest: 01:16:47 seq=102 http=301
    guest: 01:16:52 seq=104 http=301
    guest: 01:17:03 seq=106 http=301
    guest: lo               UNKNOWN        127.0.0.1/8 ::1/128 
    guest: eth0             UP             10.137.0.25/32 
    guest: default via 10.137.0.23 dev eth0 
    guest: 10.137.0.23 dev eth0 scope link 
## 01:17:04 net qube state for 10.137.0.25
-- test-fwa (domid 9)
  /connected-ips=[10.137.0.26]
  antispoof allowed:  "vif12.0" . 10.137.0.25,     "vif14.0" . 10.137.0.25,     "vif15.0" . 10.137.0.25,     "vif18.0" . 10.137.0.25 }
  qubes-forward: ip saddr 10.137.0.25 jump qbs-10-137-0-25
  route: 10.137.0.25 dev vif18.0 scope link metric 32734 
-- test-fwb (domid 10)
  /connected-ips=[]
  antispoof allowed: 
  qubes-forward: ip saddr 10.137.0.25 jump qbs-10-137-0-25
  route: 
### 01:17:05 STEP 3: shut down, set netvm test-fwb, start again
    exit code 0
  01:18:06 test-hvm started: domid 19, stubdomain test-hvm-dm domid 20
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 01:18:14 seq=2 http=301
  01:18:47 settle check: qvm-run to test-fwa took 1 s
  01:18:47 qvm-prefs test-hvm netvm = [test-fwb]
    guest vif   (xl network-list test-hvm):    backend-domid=10 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=10 state=4 
## 01:18:47 capture window D-restarted-on-fwb: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
grep: write error: Broken pipe
   test-fwb  236 packets, 118 from/to the HVM address 10.137.0.25   first: 01:18:49.780607 vif20.0 In  IP 10.137.0.25.55216 > <public-ip>.distinct: UDP, length 28
grep: write error: Broken pipe
   sys-net       236 packets,   0 from/to the HVM address 10.137.0.25   first: 01:18:49.942865 vif10.0 In  IP 10.137.0.24.55216 > <public-ip>.distinct: UDP, length 28
    guest: 01:19:04 seq=46 http=301
    guest: 01:19:06 seq=48 http=301
    guest: 01:19:08 seq=50 http=301
== run-before end 2026-12-13T01:19:23Z
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 with this change, RPM 4.3.53-2 (05-repro.sh after)</summary>

```
== run-after start 2026-12-13T01:25:03Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-2.if10.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
xen_version            : 4.19.6
domids: test-fwa=9 test-fwb=10 sys-net=5
  01:25:55 test-hvm started: domid 25, stubdomain test-hvm-dm domid 26
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 
  01:27:14 settle check: qvm-run to test-fwa took 1 s
  01:27:14 qvm-prefs test-hvm netvm = [test-fwa]
    guest vif   (xl network-list test-hvm):    backend-domid=9 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=9 state=4 
## 01:27:14 capture window A-netvm-fwa: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa  234 packets, 117 from/to the HVM address 10.137.0.25   first: 01:27:16.004473 vif26.0 In  IP 10.137.0.25.55290 > <public-ip>.distinct: UDP, length 28
   test-fwb    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
   sys-net       258 packets,   0 from/to the HVM address 10.137.0.25   first: 01:27:16.078347 vif9.0 In  IP 10.137.0.23.55290 > <public-ip>.distinct: UDP, length 28
### 01:27:35 STEP 1: qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm
    exit code 1
  01:27:35 qvm-prefs test-hvm netvm = [test-fwa]
    guest vif   (xl network-list test-hvm):    backend-domid=9 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=9 state=4 
## 01:27:35 capture window B-after-netvm-fwb: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa  166 packets,  83 from/to the HVM address 10.137.0.25   first: 01:27:37.489374 vif26.0 In  IP 10.137.0.25.42809 > <public-ip>.distinct: UDP, length 28
   test-fwb    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
   sys-net       165 packets,   0 from/to the HVM address 10.137.0.25   first: 01:27:37.563195 vif9.0 In  IP 10.137.0.23.42809 > <public-ip>.distinct: UDP, length 28
### 01:27:59 STEP 2: qvm-prefs test-hvm netvm '' (disconnect)
qvm-prefs: error: Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm
    exit code 1
  01:27:59 qvm-prefs test-hvm netvm = [test-fwa]
    guest vif   (xl network-list test-hvm):    backend-domid=9 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=9 state=4 
## 01:27:59 capture window C-after-netvm-none: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa  214 packets, 107 from/to the HVM address 10.137.0.25   first: 01:28:02.132146 vif26.0 In  IP 10.137.0.25.53418 > <public-ip>.distinct: UDP, length 28
   test-fwb    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
   sys-net       214 packets,   0 from/to the HVM address 10.137.0.25   first: 01:28:02.205436 vif9.0 In  IP 10.137.0.23.53418 > <public-ip>.distinct: UDP, length 28
## 01:28:22 guest: last curl results and routes
    guest: 01:28:06 seq=68 http=301
    guest: 01:28:09 seq=70 http=301
    guest: 01:28:11 seq=72 http=301
    guest: 01:28:14 seq=74 http=301
    guest: 01:28:16 seq=76 http=301
    guest: 01:28:18 seq=78 http=301
    guest: 01:28:20 seq=80 http=301
    guest: 01:28:23 seq=82 http=301
    guest: lo               UNKNOWN        127.0.0.1/8 ::1/128 
    guest: eth0             UP             10.137.0.25/32 
    guest: default via 10.137.0.23 dev eth0 
    guest: 10.137.0.23 dev eth0 scope link 
## 01:28:23 net qube state for 10.137.0.25
-- test-fwa (domid 9)
  /connected-ips=[10.137.0.25 10.137.0.26 10.137.0.27]
  antispoof allowed:  "vif12.0" . 10.137.0.25,     "vif14.0" . 10.137.0.25,     "vif15.0" . 10.137.0.25,     "vif25.0" . 10.137.0.25,     "vif26.0" . 10.137.0.25,     "vif18.0" . 10.137.0.25,     "vif21.0" . 10.137.0.26 }
  qubes-forward: ip saddr 10.137.0.25 jump qbs-10-137-0-25
  route: 10.137.0.25 dev vif26.0 scope link metric 32726 
10.137.0.25 dev vif25.0 scope link metric 32727 linkdown 
-- test-fwb (domid 10)
  /connected-ips=[]
  antispoof allowed:  "vif19.0" . 10.137.0.25 }
  qubes-forward: ip saddr 10.137.0.25 jump qbs-10-137-0-25
  route: 
### 01:28:24 STEP 3: shut down, set netvm test-fwb, start again
    exit code 0
  01:29:34 test-hvm started: domid 27, stubdomain test-hvm-dm domid 28
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 01:29:43 seq=4 http=301
  01:30:14 settle check: qvm-run to test-fwa took 1 s
  01:30:14 qvm-prefs test-hvm netvm = [test-fwb]
    guest vif   (xl network-list test-hvm):    backend-domid=10 state=1 
    stubdom vif (xl network-list test-hvm-dm): backend-domid=10 state=4 
## 01:30:14 capture window D-restarted-on-fwb: 20 s of tcpdump in test-fwa, test-fwb and sys-net, started after the step above
   test-fwa    0 packets,   0 from/to the HVM address 10.137.0.25   first: 
   test-fwb  234 packets, 117 from/to the HVM address 10.137.0.25   first: 01:30:23.518032 vif28.0 In  IP 10.137.0.25.48826 > <public-ip>.distinct: UDP, length 28
   sys-net       234 packets,   0 from/to the HVM address 10.137.0.25   first: 01:30:23.673296 vif10.0 In  IP 10.137.0.24.48826 > <public-ip>.distinct: UDP, length 28
    guest: 01:30:38 seq=48 http=301
    guest: 01:30:40 seq=50 http=301
    guest: 01:30:42 seq=52 http=301
== run-after end 2026-12-13T01:31:02Z
```

</details>

<details><summary>Regression: PVH qube and PV-driver HVM change netvm while running; global default_netvm and same-value set (stock and patched)</summary>

```
### 06-regress.sh, stock 4.3.53-1
== regress-before start 2026-12-13T01:19:59Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-1.fc41.noarch
#### test-hvmpv (hvm)
  01:20:48 started, domid 21
  stubdomain test-hvmpv-dm domid 22, its device/vif: [] (empty = emulated NIC unplugged by the guest's PV driver)
  guest uses: eth0=vif 
  01:20:50 netvm=test-fwa curl http://<public-ip>/ -> 301
  01:20:51 qvm-prefs test-hvmpv netvm test-fwb
    exit code 0
    xl network-list: backend-domid=10 state=1 
    UDP packets in 15 s after the change: test-fwa=0 test-fwb=30
  01:21:08 netvm=test-fwb curl -> 301
  01:21:09 qvm-prefs test-hvmpv netvm ''
    exit code 0
  01:21:09 netvm=none curl -> 000
  01:21:10 qvm-prefs test-hvmpv netvm test-fwa
    exit code 0
  01:21:13 netvm=test-fwa curl -> 301
#### test-pvh (pvh)
  01:22:03 started, domid 23
  01:22:03 netvm=test-fwa curl http://<public-ip>/ -> 301
  01:22:05 qvm-prefs test-pvh netvm test-fwb
    exit code 0
    xl network-list: backend-domid=10 state=1 
    UDP packets in 15 s after the change: test-fwa=0 test-fwb=30
  01:22:22 netvm=test-fwb curl -> 301
  01:22:23 qvm-prefs test-pvh netvm ''
    exit code 0
  01:22:23 netvm=none curl -> 000
  01:22:24 qvm-prefs test-pvh netvm test-fwa
    exit code 0
  01:22:27 netvm=test-fwa curl -> 301
== regress-before end 2026-12-13T01:22:33Z

### 06-regress.sh, with this change
== regress-after start 2026-12-13T01:31:02Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-2.if10.fc41.noarch
#### test-hvmpv (hvm)
  01:32:06 started, domid 29
  stubdomain test-hvmpv-dm domid 30, its device/vif: [] (empty = emulated NIC unplugged by the guest's PV driver)
  guest uses: eth0=vif 
  01:32:08 netvm=test-fwa curl http://<public-ip>/ -> 301
  01:32:09 qvm-prefs test-hvmpv netvm test-fwb
    exit code 0
    xl network-list: backend-domid=10 state=1 
    UDP packets in 15 s after the change: test-fwa=0 test-fwb=0
  01:32:27 netvm=test-fwb curl -> 301
  01:32:28 qvm-prefs test-hvmpv netvm ''
    exit code 0
  01:32:29 netvm=none curl -> 000
  01:32:30 qvm-prefs test-hvmpv netvm test-fwa
    exit code 0
  01:32:33 netvm=test-fwa curl -> 301
#### test-pvh (pvh)
  01:33:53 started, domid 31
  01:33:53 netvm=test-fwa curl http://<public-ip>/ -> 301
  01:33:55 qvm-prefs test-pvh netvm test-fwb
    exit code 0
    xl network-list: backend-domid=10 state=1 
    UDP packets in 15 s after the change: test-fwa=0 test-fwb=30
  01:34:13 netvm=test-fwb curl -> 301
  01:34:14 qvm-prefs test-pvh netvm ''
    exit code 0
  01:34:16 netvm=none curl -> 000
  01:34:17 qvm-prefs test-pvh netvm test-fwa
    exit code 0
  01:34:21 netvm=test-fwa curl -> 301
== regress-after end 2026-12-13T01:34:38Z

### 06b-regress-hvmpv.sh (traffic loop started before the change), stock
== regress-hvmpv-before start 2026-12-13T01:40:25Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-1.fc41.noarch
  01:41:10 started, domid 36, stubdomain domid 37
  stubdomain device/vif: []; guest NICs: eth0=vif 
  UDP loop processes: 1
    01:41:29 UDP packets in the 15 s window (1-netvm-fwa): test-fwa=30 test-fwb=0
### 01:41:29 qvm-prefs test-hvmpv netvm test-fwb
    exit code 0
    xl network-list test-hvmpv: backend-domid=10 state=4 
    01:41:53 UDP packets in the 15 s window (2-after-netvm-fwb): test-fwa=0 test-fwb=30
### 01:41:53 qvm-prefs test-hvmpv netvm ''
    exit code 0
    01:42:12 UDP packets in the 15 s window (3-after-netvm-none): test-fwa=0 test-fwb=0
### 01:42:12 qvm-prefs test-hvmpv netvm test-fwa
    exit code 0
    01:42:36 UDP packets in the 15 s window (4-after-netvm-fwa): test-fwa=28 test-fwb=0
== regress-hvmpv-before end 2026-12-13T01:43:02Z

### 06b-regress-hvmpv.sh, with this change
== regress-hvmpv-after start 2026-12-13T01:37:25Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-2.if10.fc41.noarch
  01:38:18 started, domid 34, stubdomain domid 35
  stubdomain device/vif: []; guest NICs: eth0=vif 
  UDP loop processes: 1
    01:38:38 UDP packets in the 15 s window (1-netvm-fwa): test-fwa=30 test-fwb=0
### 01:38:38 qvm-prefs test-hvmpv netvm test-fwb
    exit code 0
    xl network-list test-hvmpv: backend-domid=10 state=4 
    01:39:09 UDP packets in the 15 s window (2-after-netvm-fwb): test-fwa=0 test-fwb=30
### 01:39:09 qvm-prefs test-hvmpv netvm ''
    exit code 0
    01:39:28 UDP packets in the 15 s window (3-after-netvm-none): test-fwa=0 test-fwb=0
### 01:39:28 qvm-prefs test-hvmpv netvm test-fwa
    exit code 0
    01:39:52 UDP packets in the 15 s window (4-after-netvm-fwa): test-fwa=30 test-fwb=0
== regress-hvmpv-after end 2026-12-13T01:40:03Z

### 09-extra.sh, stock
== extra-before start 2026-12-13T01:43:02Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-1.fc41.noarch
default_netvm=sys-firewall; qvm-prefs line for netvm (D = default value): netvm                 D  sys-firewall
  01:44:40 test-hvm started
  stubdom vif: backend-domid=7 state=4  (sys-firewall is domid 7)
### 01:44:40 qvm-prefs test-hvm netvm sys-firewall   (the netvm it already uses, set explicitly)
    exit code 0
    reset to default: exit code 0
### 01:44:52 qubes-prefs default_netvm test-fwb   (test-hvm runs with the default netvm)
    exit code 0
    default_netvm now: test-fwb; test-hvm netvm: test-fwb
    stubdom vif: backend-domid=7 state=4; guest vif: backend-domid=10 state=1
    cleanup: test-hvm halted, default_netvm is sys-firewall
== extra-before end 2026-12-13T01:46:04Z

### 09-extra.sh, with this change
== extra-after start 2026-12-13T01:35:35Z host=dom0 boot_id=b4929fd1-61e5-4453-8f30-363265249253
qubes-core-dom0-4.3.53-2.if10.fc41.noarch
default_netvm=sys-firewall; qvm-prefs line for netvm (D = default value): netvm                 D  sys-firewall
  01:36:28 test-hvm started
  stubdom vif: backend-domid=7 state=4  (sys-firewall is domid 7)
### 01:36:28 qvm-prefs test-hvm netvm sys-firewall   (the netvm it already uses, set explicitly)
    exit code 0
    reset to default: exit code 0
### 01:36:40 qubes-prefs default_netvm test-fwb   (test-hvm runs with the default netvm)
qubes-prefs: error: Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm
    exit code 1
    default_netvm now: sys-firewall; test-hvm netvm: sys-firewall
    stubdom vif: backend-domid=7 state=4; guest vif: backend-domid=7 state=1
qubes-prefs: error: Failed to access 'default_netvm' property
    default_netvm restored to sys-firewall
== extra-after end 2026-12-13T01:37:23Z
```

</details>

<details><summary>Unit tests (pytest, Fedora 41 container)</summary>

```
== unit 2026-12-13T01:08:14Z python=Python 3.13.9 pytest=pytest 8.3.4
### 1. upstream main d6f47cb4 with only the new test (no fix): expect test_147 to fail
        vm = self.get_vm()
        self.setup_netvms(vm)
        vm._stubdom_xid = 5
        with (
            patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            patch("qubes.vm.mix.net.NetVMMixin.attach_network") as mock_attach,
            patch("qubes.vm.mix.net.NetVMMixin.detach_network") as mock_detach,
            patch("qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries"),
        ):
    
            with self.subTest("emulated network card in use"):
                self.app.vmm.xs.ls.return_value = ["0"]
>               with self.assertRaises(qubes.exc.QubesVMNotHaltedError):
E               AssertionError: QubesVMNotHaltedError not raised

qubes/tests/vm/mix/net.py:173: AssertionError
=============================== warnings summary ===============================
qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
  /w/wt-main/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
1 failed, 14 deselected, 1 warning in 0.24s
### 2. fix branch 4d7b3a58: net mixin tests
s..............                                                          [100%]
=============================== warnings summary ===============================
qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_141_netvm_invalid
  /w/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
14 passed, 1 skipped, 1 warning in 0.62s
### 3. fix branch: qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
qubes/tests/firewall.py:39
  /w/qubes-core-admin/qubes/tests/firewall.py:39: PytestCollectionWarning: cannot collect test class 'TestVMM' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestVMM(object):

qubes/tests/firewall.py:44
  /w/qubes-core-admin/qubes/tests/firewall.py:44: PytestCollectionWarning: cannot collect test class 'TestApp' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestApp(object):

qubes/tests/firewall.py:49
  /w/qubes-core-admin/qubes/tests/firewall.py:49: PytestCollectionWarning: cannot collect test class 'TestVM' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestVM(object):

qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_000_init
  /w/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/qubesvm.py::TC_90_QubesVM::test_264_kernelopts_common_gpu
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
6 failed, 616 passed, 16 skipped, 2 xfailed, 26 warnings in 52.17s
### 4. upstream main, same wider suites (baseline for comparison)
qubes/tests/firewall.py:39
  /w/wt-main/qubes/tests/firewall.py:39: PytestCollectionWarning: cannot collect test class 'TestVMM' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestVMM(object):

qubes/tests/firewall.py:44
  /w/wt-main/qubes/tests/firewall.py:44: PytestCollectionWarning: cannot collect test class 'TestApp' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestApp(object):

qubes/tests/firewall.py:49
  /w/wt-main/qubes/tests/firewall.py:49: PytestCollectionWarning: cannot collect test class 'TestVM' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestVM(object):

qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_000_init
  /w/wt-main/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/qubesvm.py::TC_90_QubesVM::test_264_kernelopts_common_gpu
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
6 failed, 615 passed, 16 skipped, 2 xfailed, 26 warnings in 52.58s
== unit end 2026-12-13T01:10:03Z
```

</details>

Related to QubesOS/qubes-issues#6829

Written with AI assistance.
