<details><summary>Issue scenario, stock 4.3.53-1</summary>

```
$ cat logs/repro-stock/dom0.log
== repro-stock start 2026-12-13T16:35:21Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 0 check_netvm_change, 0 emulated-card refusal; qubesd active
  16:36:33 test-hvm started: domid 15, stubdomain test-hvm-dm domid 16
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 16:36:39 seq=4 http=301
  16:37:00 domids: sys-firewall=7 test-fwa=9 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa ip=10.137.0.25  running  vif: backend-domid=9 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=9 state=4  
  16:37:21 capture 1-netvm-fwa: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=19
    in test-fwb hvm=0
### 16:37:21 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  16:37:32 domids: sys-firewall=7 test-fwa=9 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=9 state=4  
  16:37:54 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=19
    in test-fwb hvm=0
### 16:37:54 qvm-prefs test-hvm netvm ''
    exit code 0
  16:38:05 domids: sys-firewall=7 test-fwa=9 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=               ip=10.137.0.25  running  vif: 
    test-hvm-dm  stubdomain vif: backend-domid=9 state=4  
  16:38:26 capture 3-after-netvm-none: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=18
    in test-fwb hvm=0
  16:38:26 guest: last results of its traffic loop, its addresses and routes
    guest: 16:38:18 seq=96 http=301
    guest: 16:38:20 seq=98 http=301
    guest: 16:38:23 seq=100 http=301
    guest: 16:38:25 seq=102 http=301
    guest: lo               UNKNOWN        127.0.0.1/8 ::1/128 
    guest: eth0             UP             10.137.0.25/32 
    guest: default via 10.137.0.23 dev eth0 
    guest: 10.137.0.23 dev eth0 scope link 
#### 16:38:27 netvm change while the HVM is halted
  16:38:43 test-hvm halted
### 16:38:43 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  16:39:29 test-hvm started: domid 17, stubdomain test-hvm-dm domid 18
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 16:39:35 seq=4 http=301
  16:39:56 domids: sys-firewall=7 test-fwa=9 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=10 state=4  
  16:40:18 capture 4-restarted-on-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=0
    in test-fwb hvm=17
== repro-stock end 2026-12-13T16:40:34Z
```

</details>

<details><summary>Issue scenario, with the change</summary>

```
$ cat logs/repro-fix/dom0.log
== repro-fix start 2026-12-13T17:27:38Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 1 check_netvm_change, 1 emulated-card refusal; qubesd active
  17:29:26 test-hvm started: domid 53, stubdomain test-hvm-dm domid 54
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 17:29:31 seq=4 http=301
  17:29:52 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa ip=10.137.0.25  running  vif: backend-domid=52 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=52 state=4  
  17:30:14 capture 1-netvm-fwa: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=18
    in test-fwb hvm=0
### 17:30:14 qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of running qube test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
  17:30:14 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa ip=10.137.0.25  running  vif: backend-domid=52 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=52 state=4  
  17:30:35 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=19
    in test-fwb hvm=0
### 17:30:35 qvm-prefs test-hvm netvm ''
qvm-prefs: error: Cannot change netvm of running qube test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
  17:30:35 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa ip=10.137.0.25  running  vif: backend-domid=52 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=52 state=4  
  17:30:56 capture 3-after-netvm-none: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=19
    in test-fwb hvm=0
  17:30:56 guest: last results of its traffic loop, its addresses and routes
    guest: 17:30:50 seq=78 http=301
    guest: 17:30:52 seq=80 http=301
    guest: 17:30:54 seq=82 http=301
    guest: 17:30:56 seq=84 http=301
    guest: lo               UNKNOWN        127.0.0.1/8 ::1/128 
    guest: eth0             UP             10.137.0.25/32 
    guest: default via 10.137.0.23 dev eth0 
    guest: 10.137.0.23 dev eth0 scope link 
#### 17:30:57 netvm change while the HVM is halted
  17:31:08 test-hvm halted
### 17:31:08 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  17:31:51 test-hvm started: domid 55, stubdomain test-hvm-dm domid 56
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 17:31:56 seq=4 http=301
  17:32:17 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=10 state=4  
  17:32:39 capture 4-restarted-on-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=0
    in test-fwb hvm=19
== repro-fix end 2026-12-13T17:32:50Z
```

</details>

<details><summary>Issue scenario, change reverted</summary>

```
$ cat logs/repro-revert/dom0.log
== repro-revert start 2026-12-13T17:46:40Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-3.if10rwrevert.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 0 check_netvm_change, 0 emulated-card refusal; qubesd active
  17:48:01 test-hvm started: domid 71, stubdomain test-hvm-dm domid 72
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 17:48:07 seq=4 http=301
  17:48:28 domids: sys-firewall=26 test-fwa=70 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa ip=10.137.0.25  running  vif: backend-domid=70 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=70 state=4  
  17:48:49 capture 1-netvm-fwa: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=19
    in test-fwb hvm=0
### 17:48:49 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  17:49:00 domids: sys-firewall=26 test-fwa=70 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=70 state=4  
  17:49:21 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=19
    in test-fwb hvm=0
### 17:49:21 qvm-prefs test-hvm netvm ''
    exit code 0
  17:49:32 domids: sys-firewall=26 test-fwa=70 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=               ip=10.137.0.25  running  vif: 
    test-hvm-dm  stubdomain vif: backend-domid=70 state=4  
  17:49:53 capture 3-after-netvm-none: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=18
    in test-fwb hvm=0
  17:49:53 guest: last results of its traffic loop, its addresses and routes
    guest: 17:49:45 seq=96 http=301
    guest: 17:49:48 seq=98 http=301
    guest: 17:49:50 seq=100 http=301
    guest: 17:49:52 seq=102 http=301
    guest: lo               UNKNOWN        127.0.0.1/8 ::1/128 
    guest: eth0             UP             10.137.0.25/32 
    guest: default via 10.137.0.23 dev eth0 
    guest: 10.137.0.23 dev eth0 scope link 
#### 17:49:54 netvm change while the HVM is halted
  17:50:05 test-hvm halted
### 17:50:05 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  17:50:46 test-hvm started: domid 73, stubdomain test-hvm-dm domid 74
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 17:50:51 seq=4 http=301
  17:51:11 domids: sys-firewall=26 test-fwa=70 test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=10 state=4  
  17:51:33 capture 4-restarted-on-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa hvm=0
    in test-fwb hvm=19
== repro-revert end 2026-12-13T17:51:43Z
```

</details>

<details><summary>default_netvm, stock 4.3.53-1</summary>

```
$ cat logs/default-stock/dom0.log
== default-stock start 2026-12-13T17:11:19Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 0 check_netvm_change, 0 emulated-card refusal; qubesd active
lab only: test-fwa is not used here, stopped to save CPU in the nested lab
#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)
  17:13:40 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:13:58 capture p1-1-before: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=14 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
### 17:13:58 qubes-prefs default_netvm test-fwb
    exit code 0
  17:14:06 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
    test-z-pvh   netvm=test-fwb ip=10.137.0.29  running  vif: backend-domid=10 state=4  
    test-hvmpv   netvm=test-fwb ip=10.137.0.26  running  vif: backend-domid=10 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=test-fwb ip=10.137.0.25  halted   vif: 
  17:14:24 capture p1-2-after-change: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    in test-fwb a-pvh=15 b-pv=14 z-pvh=14 hvmpv=14 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
### 17:14:26 qubes-prefs default_netvm sys-firewall
    exit code 0
  17:14:33 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:14:51 capture p1-3-after-change-back: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=14 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 2: the same change while an HVM that uses its emulated network card also runs on the default netvm
lab only: test-hvmpv stopped before part 2 to save CPU and memory in the nested lab
  17:15:44 test-hvm started: domid 39, stubdomain test-hvm-dm domid 40
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 17:15:50 seq=4 http=301
  17:16:10 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:16:33 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=20 b-pv=20 z-pvh=19 hvm=19
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvm=0
### 17:16:33 qubes-prefs default_netvm test-fwb
    exit code 0
    default_netvm is now test-fwb
  17:16:46 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
    test-z-pvh   netvm=test-fwb ip=10.137.0.29  running  vif: backend-domid=10 state=4  
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:17:08 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=0 hvm=19
    in test-fwb a-pvh=20 b-pv=20 z-pvh=19 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default
### 17:18:03 qvm-prefs test-hvm netvm test-fwb
    exit code 0
### 17:18:18 qvm-prefs --default test-hvm netvm
    exit code 0
  17:18:18 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
#### cleanup
  17:19:46 test qubes halted, default_netvm=sys-firewall
== default-stock end 2026-12-13T17:19:47Z
```

</details>

<details><summary>default_netvm, earlier version 4d7b3a58</summary>

```
$ cat logs/default-held/dom0.log
== default-held start 2026-12-13T17:19:57Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-4.if10rwheld.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 0 check_netvm_change, 1 emulated-card refusal; qubesd active
lab only: test-fwa is not used here, stopped to save CPU in the nested lab
#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)
  17:22:36 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:22:54 capture p1-1-before: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=15 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
### 17:22:54 qubes-prefs default_netvm test-fwb
    exit code 0
  17:23:02 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
    test-z-pvh   netvm=test-fwb ip=10.137.0.29  running  vif: backend-domid=10 state=4  
    test-hvmpv   netvm=test-fwb ip=10.137.0.26  running  vif: backend-domid=10 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=test-fwb ip=10.137.0.25  halted   vif: 
  17:23:20 capture p1-2-after-change: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    in test-fwb a-pvh=15 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
### 17:23:23 qubes-prefs default_netvm sys-firewall
    exit code 0
  17:23:30 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:23:47 capture p1-3-after-change-back: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=14 b-pv=15 z-pvh=14 hvmpv=15 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 2: the same change while an HVM that uses its emulated network card also runs on the default netvm
lab only: test-hvmpv stopped before part 2 to save CPU and memory in the nested lab
  17:24:38 test-hvm started: domid 48, stubdomain test-hvm-dm domid 49
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 17:24:43 seq=4 http=301
  17:25:04 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:25:27 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=19 b-pv=20 z-pvh=19 hvm=19
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvm=0
### 17:25:27 qubes-prefs default_netvm test-fwb
qubes-prefs: error: Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm
    exit code 1
    default_netvm is now sys-firewall
  17:25:28 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: 
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: 
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:25:51 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=19 hvm=18
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvm=0
    curl http://<public-ip>/: a-pvh=000 b-pv=000 z-pvh=301 hvmpv=301 
#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default
### 17:26:59 qvm-prefs test-hvm netvm sys-firewall
    exit code 0
### 17:27:12 qvm-prefs --default test-hvm netvm
    exit code 0
  17:27:12 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
#### cleanup
  17:27:32 test qubes halted, default_netvm=sys-firewall
== default-held end 2026-12-13T17:27:32Z
```

</details>

<details><summary>default_netvm, with the change</summary>

```
$ cat logs/default-fix/dom0.log
== default-fix start 2026-12-13T17:39:06Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 1 check_netvm_change, 1 emulated-card refusal; qubesd active
lab only: test-fwa is not used here, stopped to save CPU in the nested lab
#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)
  17:41:26 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:41:44 capture p1-1-before: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=15 b-pv=15 z-pvh=14 hvmpv=14 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
### 17:41:44 qubes-prefs default_netvm test-fwb
    exit code 0
  17:41:52 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
    test-z-pvh   netvm=test-fwb ip=10.137.0.29  running  vif: backend-domid=10 state=4  
    test-hvmpv   netvm=test-fwb ip=10.137.0.26  running  vif: backend-domid=10 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=test-fwb ip=10.137.0.25  halted   vif: 
  17:42:10 capture p1-2-after-change: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    in test-fwb a-pvh=14 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
### 17:42:12 qubes-prefs default_netvm sys-firewall
    exit code 0
  17:42:19 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:42:37 capture p1-3-after-change-back: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=15 b-pv=15 z-pvh=14 hvmpv=14 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 2: the same change while an HVM that uses its emulated network card also runs on the default netvm
lab only: test-hvmpv stopped before part 2 to save CPU and memory in the nested lab
  17:43:31 test-hvm started: domid 66, stubdomain test-hvm-dm domid 67
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 17:43:39 seq=4 http=301
  17:44:00 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:44:22 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=19 b-pv=20 z-pvh=20 hvm=19
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvm=0
### 17:44:22 qubes-prefs default_netvm test-fwb
qubes-prefs: error: Cannot change netvm of running qube test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
    default_netvm is now sys-firewall
  17:44:23 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:44:47 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=19 b-pv=20 z-pvh=19 hvm=18
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default
### 17:46:00 qvm-prefs test-hvm netvm sys-firewall
    exit code 0
### 17:46:12 qvm-prefs --default test-hvm netvm
    exit code 0
  17:46:12 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
#### cleanup
  17:46:33 test qubes halted, default_netvm=sys-firewall
== default-fix end 2026-12-13T17:46:33Z
```

</details>

<details><summary>default_netvm, change reverted</summary>

```
$ cat logs/default-revert/dom0.log
== default-revert start 2026-12-13T17:51:43Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-3.if10rwrevert.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 0 check_netvm_change, 0 emulated-card refusal; qubesd active
lab only: test-fwa is not used here, stopped to save CPU in the nested lab
#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)
  17:54:20 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:54:40 capture p1-1-before: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=15 b-pv=15 z-pvh=14 hvmpv=15 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
### 17:54:40 qubes-prefs default_netvm test-fwb
    exit code 0
  17:54:48 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
    test-z-pvh   netvm=test-fwb ip=10.137.0.29  running  vif: backend-domid=10 state=4  
    test-hvmpv   netvm=test-fwb ip=10.137.0.26  running  vif: backend-domid=10 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=test-fwb ip=10.137.0.25  halted   vif: 
  17:55:08 capture p1-2-after-change: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    in test-fwb a-pvh=15 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
### 17:55:10 qubes-prefs default_netvm sys-firewall
    exit code 0
  17:55:17 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=26 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=26 state=-1  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  halted   vif: 
  17:55:35 capture p1-3-after-change-back: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   a-pvh=15 b-pv=15 z-pvh=15 hvmpv=15 hvm=0
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvmpv=0 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 2: the same change while an HVM that uses its emulated network card also runs on the default netvm
lab only: test-hvmpv stopped before part 2 to save CPU and memory in the nested lab
  17:56:27 test-hvm started: domid 80, stubdomain test-hvm-dm domid 81
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 17:56:32 seq=4 http=301
  17:56:52 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=26 state=4  
    test-b-pv    netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=26 state=4  
    test-z-pvh   netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=26 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=26 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:57:15 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=20 b-pv=20 z-pvh=20 hvm=19
    in test-fwb a-pvh=0 b-pv=0 z-pvh=0 hvm=0
### 17:57:15 qubes-prefs default_netvm test-fwb
    exit code 0
    default_netvm is now test-fwb
  17:57:28 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
    test-z-pvh   netvm=test-fwb ip=10.137.0.29  running  vif: backend-domid=10 state=4  
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
  17:57:51 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   a-pvh=0 b-pv=0 z-pvh=0 hvm=19
    in test-fwb a-pvh=20 b-pv=20 z-pvh=20 hvm=0
    curl http://<public-ip>/: a-pvh=301 b-pv=301 z-pvh=301 hvmpv=301 
#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default
### 17:58:59 qvm-prefs test-hvm netvm test-fwb
    exit code 0
### 17:59:10 qvm-prefs --default test-hvm netvm
    exit code 0
  17:59:10 domids: sys-firewall=26 test-fwa= test-fwb=10; default_netvm=test-fwb
    test-hvm     netvm=test-fwb ip=10.137.0.25  running  vif: backend-domid=10 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=26 state=4  
#### cleanup
  17:59:29 test qubes halted, default_netvm=sys-firewall
== default-revert end 2026-12-13T17:59:29Z
```

</details>

<details><summary>Must keep working: PV, PVH and PV-driver HVM qubes switching netvm, with the change</summary>

```
$ cat logs/regress-fix/dom0.log
== regress-fix start 2026-12-13T17:32:50Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py: 1 check_netvm_change, 1 emulated-card refusal; qubesd active
#### test-b-pv (pv)
  17:33:02 started, domid 57
  17:33:05 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-b-pv    netvm=test-fwa ip=10.137.0.28  running  vif: backend-domid=52 state=4  
  17:33:21 capture b-pv-1-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa b-pv=14
    in test-fwb b-pv=0
    curl http://<public-ip>/: 301
### 17:33:22 qvm-prefs test-b-pv netvm test-fwb
    exit code 0
  17:33:27 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-b-pv    netvm=test-fwb ip=10.137.0.28  running  vif: backend-domid=10 state=4  
  17:33:43 capture b-pv-2-after-netvm-fwb: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa b-pv=0
    in test-fwb b-pv=15
    curl http://<public-ip>/: 301
### 17:33:43 qvm-prefs test-b-pv netvm ''
    exit code 0
  17:33:47 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-b-pv    netvm=               ip=10.137.0.28  running  vif: 
  17:34:03 capture b-pv-3-after-netvm-none: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa b-pv=0
    in test-fwb b-pv=0
    curl http://<public-ip>/: 000
### 17:34:03 qvm-prefs test-b-pv netvm test-fwa
    exit code 0
  17:34:08 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-b-pv    netvm=test-fwa ip=10.137.0.28  running  vif: backend-domid=52 state=4  
  17:34:25 capture b-pv-4-after-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa b-pv=15
    in test-fwb b-pv=0
    curl http://<public-ip>/: 301
#### test-a-pvh (pvh)
  17:35:06 started, domid 58
  17:35:10 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=test-fwa ip=10.137.0.27  running  vif: backend-domid=52 state=4  
  17:35:26 capture a-pvh-1-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa a-pvh=15
    in test-fwb a-pvh=0
    curl http://<public-ip>/: 301
### 17:35:27 qvm-prefs test-a-pvh netvm test-fwb
    exit code 0
  17:35:32 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=test-fwb ip=10.137.0.27  running  vif: backend-domid=10 state=4  
  17:35:48 capture a-pvh-2-after-netvm-fwb: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa a-pvh=0
    in test-fwb a-pvh=15
    curl http://<public-ip>/: 301
### 17:35:48 qvm-prefs test-a-pvh netvm ''
    exit code 0
  17:35:52 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=               ip=10.137.0.27  running  vif: 
  17:36:08 capture a-pvh-3-after-netvm-none: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa a-pvh=0
    in test-fwb a-pvh=0
    curl http://<public-ip>/: 000
### 17:36:08 qvm-prefs test-a-pvh netvm test-fwa
    exit code 0
  17:36:13 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-a-pvh   netvm=test-fwa ip=10.137.0.27  running  vif: backend-domid=52 state=4  
  17:36:29 capture a-pvh-4-after-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa a-pvh=15
    in test-fwb a-pvh=0
    curl http://<public-ip>/: 301
#### test-hvmpv (hvm)
  17:37:28 started, domid 59
  stubdomain device/vif: [] (empty: the guest's PV driver unplugged the emulated card)
  guest NICs: eth0=vif 
  17:37:33 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvmpv   netvm=test-fwa ip=10.137.0.26  running  vif: backend-domid=52 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=52 state=-1  
  17:37:49 capture hvmpv-1-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa hvmpv=14
    in test-fwb hvmpv=0
    curl http://<public-ip>/: 301
### 17:37:50 qvm-prefs test-hvmpv netvm test-fwb
    exit code 0
  17:37:56 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvmpv   netvm=test-fwb ip=10.137.0.26  running  vif: backend-domid=10 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=52 state=-1  
  17:38:12 capture hvmpv-2-after-netvm-fwb: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa hvmpv=0
    in test-fwb hvmpv=14
    curl http://<public-ip>/: 301
### 17:38:12 qvm-prefs test-hvmpv netvm ''
    exit code 0
  17:38:16 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvmpv   netvm=               ip=10.137.0.26  running  vif: 
    test-hvmpv-dm stubdomain vif: backend-domid=52 state=-1  
  17:38:32 capture hvmpv-3-after-netvm-none: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa hvmpv=0
    in test-fwb hvmpv=0
    curl http://<public-ip>/: 000
### 17:38:32 qvm-prefs test-hvmpv netvm test-fwa
    exit code 0
  17:38:37 domids: sys-firewall=26 test-fwa=52 test-fwb=10; default_netvm=sys-firewall
    test-hvmpv   netvm=test-fwa ip=10.137.0.26  running  vif: backend-domid=52 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=52 state=-1  
  17:38:53 capture hvmpv-4-after-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa hvmpv=15
    in test-fwb hvmpv=0
    curl http://<public-ip>/: 301
== regress-fix end 2026-12-13T17:39:06Z
```

</details>

<details><summary>Unit tests</summary>

```
$ cat checks/unit.log
== unit 2026-12-13T16:02:19Z python=Python 3.13.9 pytest=pytest 8.3.4
main=d6f47cb426bfe65aff8cc444d37cde7e147d5c3d fix=bae015cc62fccab4b6c900d9cec39c4b637082c1 held=4d7b3a588eb5527d5f13a838d3d1e8e4a0cb9c4d
### ARM 1 upstream main, no fix (expect both new tests to fail): d6f47cb4 Merge remote-tracking branch 'origin/pr/925' + the new tests from the fix commit
    changed: M  qubes/tests/app.py
    changed: M  qubes/tests/vm/mix/net.py
FF                                                                       [100%]
=================================== FAILURES ===================================
/usr/lib64/python3.13/unittest/case.py:200: AssertionError: QubesVMNotHaltedError not raised
/usr/lib64/python3.13/unittest/case.py:200: AssertionError: QubesVMNotHaltedError not raised
=========================== short test summary info ============================
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
2 failed in 0.35s
### ARM 1b held commit 4d7b3a58 (expect test_210 to fail: qubes detached before the refusal): 4d7b3a58 vm/net: refuse netvm change while an HVM's emulated NIC is in use + the new tests from the fix commit
    changed: M  qubes/tests/app.py
    changed: M  qubes/tests/vm/mix/net.py
FF                                                                       [100%]
=================================== FAILURES ===================================
/w/wt-held/qubes/vm/mix/net.py:625: qubes.exc.QubesVMNotHaltedError: Cannot change netvm of running qube test-inst-test: its emulated network card would stay connected to the old netvm
/usr/lib64/python3.13/unittest/mock.py:940: AssertionError: Expected 'detach_network' to not have been called. Called 6 times.
=========================== short test summary info ============================
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
2 failed in 0.26s
### ARM 2 fix bae015cc vm/net: refuse netvm change while an HVM's emulated NIC is in use (expect both to pass)
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0
rootdir: /w/wt-fix
configfile: setup.cfg
collected 2 items
qubes/tests/vm/mix/net.py .                                              [ 50%]
qubes/tests/app.py .                                                     [100%]
============================== 2 passed in 0.26s ===============================
### ARM 3 fix reverted: git revert of the fix commit, new tests kept (expect both to fail)
    tree: 90a60747 Revert "vm/net: refuse netvm change while an HVM's emulated NIC is in use"; diff to main outside the tests: []
FF                                                                       [100%]
=================================== FAILURES ===================================
/usr/lib64/python3.13/unittest/case.py:200: AssertionError: QubesVMNotHaltedError not raised
/usr/lib64/python3.13/unittest/case.py:200: AssertionError: QubesVMNotHaltedError not raised
=========================== short test summary info ============================
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
2 failed in 0.18s
### fix: net mixin tests and the netvm tests in app.py
qubes/tests/app.py:42
  /w/wt-fix/qubes/tests/app.py:42: PytestCollectionWarning: cannot collect test class 'TestApp' because it has a __init__ constructor (from: qubes/tests/app.py)
    class TestApp(qubes.tests.TestEmitter):
qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_141_netvm_invalid
  /w/wt-fix/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()
-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
21 passed, 1 skipped, 53 deselected, 3 warnings in 1.13s
### fix: qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
  /w/wt-fix/qubes/tests/firewall.py:49: PytestCollectionWarning: cannot collect test class 'TestVM' because it has a __init__ constructor (from: qubes/tests/firewall.py)
    class TestVM(object):
qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_000_init
  /w/wt-fix/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()
-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/qubesvm.py::TC_90_QubesVM::test_264_kernelopts_common_gpu
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
6 failed, 617 passed, 16 skipped, 2 xfailed, 26 warnings in 60.39s (0:01:00)
### upstream main, same wider suites (baseline)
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
6 failed, 615 passed, 16 skipped, 2 xfailed, 26 warnings in 51.00s
== unit end 2026-12-13T16:04:19Z
```

</details>

<details><summary>Lint</summary>

```
$ cat checks/lint.log
== lint 2026-12-13T16:04:26Z pylint 4.2.0; black, 26.12.0 (compiled: yes); mypy 2.4.1 (compiled: yes)
######## origin/main (d6f47cb4)
### black -l80 --check on the four files the fix changes
All done! ✨ 🍰 ✨
4 files would be left unchanged.
### pylint, CI command: PYTHONPATH=test-packages:qubes-core-qrexec python3 -m pylint qubes
exit 2; 5 messages; Your code has been rated at 9.99/10 -- below fail-under threshold (10)
    qubes/dochelpers.py:37:0: E0401: [1;31mUnable to import 'sphinx'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:38:0: E0401: [1;31mUnable to import 'sphinx.errors'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:39:0: E0401: [1;31mUnable to import 'sphinx.locale'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:40:0: E0401: [1;31mUnable to import 'sphinx.util.docfields'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:41:0: E0401: [1;31mUnable to import 'sphinx.util'[0m ([1;31mimport-error[0m)
### mypy, CI arguments: --ignore-missing-imports --exclude tests/ qubes
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
qubes/tools/qubesd.py:33: error: Module has no attribute "tools"  [attr-defined]
Found 2 errors in 2 files (checked 63 source files)
######## fix/hvm-stubdom-netvm-change (bae015cc)
### black -l80 --check on the four files the fix changes
All done! ✨ 🍰 ✨
4 files would be left unchanged.
### pylint, CI command: PYTHONPATH=test-packages:qubes-core-qrexec python3 -m pylint qubes
exit 2; 5 messages; Your code has been rated at 9.99/10 -- below fail-under threshold (10)
    qubes/dochelpers.py:37:0: E0401: [1;31mUnable to import 'sphinx'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:38:0: E0401: [1;31mUnable to import 'sphinx.errors'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:39:0: E0401: [1;31mUnable to import 'sphinx.locale'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:40:0: E0401: [1;31mUnable to import 'sphinx.util.docfields'[0m ([1;31mimport-error[0m)
    qubes/dochelpers.py:41:0: E0401: [1;31mUnable to import 'sphinx.util'[0m ([1;31mimport-error[0m)
### mypy, CI arguments: --ignore-missing-imports --exclude tests/ qubes
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
qubes/tools/qubesd.py:33: error: Module has no attribute "tools"  [attr-defined]
Found 2 errors in 2 files (checked 63 source files)
### pylint messages that differ between main and the fix (file and message id)
none: same messages on main and with the fix
== lint end 2026-12-13T16:05:30Z
```

</details>

<details><summary>Package swaps</summary>

```
$ cat logs/swap.log
== swap to held 2026-12-13T17:19:47Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
before: qubes-core-dom0-4.3.53-1.fc41.noarch
d4cc24ca1a399904812f51525a84bbe84986314625593550b663bd836126def1  /root/test-6829/rpms/qubes-core-dom0-4.3.53-4.if10rwheld.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-4.if10rwheld.fc########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
rpm exit 0
qubesd active; after: qubes-core-dom0-4.3.53-4.if10rwheld.fc41.noarch
installed net.py: 0 check_netvm_change, 1 emulated-card refusal; app.py first pass: 0
rpm -V: 1 lines outside __pycache__: .M.......    /var/run/qubes 
== swap end 2026-12-13T17:19:57Z
== swap to fix 2026-12-13T17:27:32Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
before: qubes-core-dom0-4.3.53-4.if10rwheld.fc41.noarch
f15d41a6d21eb804d124e935dad2f06a0a0df604bad34801861b0f54dd4b9ca6  /root/test-6829/rpms/qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-2.if10rwfix.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-4.if10rwheld.fc########################################
rpm exit 0
qubesd active; after: qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch
installed net.py: 1 check_netvm_change, 1 emulated-card refusal; app.py first pass: 1
rpm -V: 1 lines outside __pycache__: .M.......    /var/run/qubes 
== swap end 2026-12-13T17:27:38Z
== swap to revert 2026-12-13T17:46:33Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
before: qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch
38fcf7748f8bd0daf8143e1aa8be2995561a05d3ba19b5f93cf73df7df33c205  /root/test-6829/rpms/qubes-core-dom0-4.3.53-3.if10rwrevert.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-3.if10rwrevert.########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-2.if10rwfix.fc4########################################
rpm exit 0
qubesd active; after: qubes-core-dom0-4.3.53-3.if10rwrevert.fc41.noarch
installed net.py: 0 check_netvm_change, 0 emulated-card refusal; app.py first pass: 0
rpm -V: 1 lines outside __pycache__: .M.......    /var/run/qubes 
== swap end 2026-12-13T17:46:40Z
== swap to stock 2026-12-13T17:59:29Z host=dom0 boot_id=f84f3606-23d9-4298-9799-d26ae361463e
before: qubes-core-dom0-4.3.53-3.if10rwrevert.fc41.noarch
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  /root/test-6829/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
/root/test-6829/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-3.if10rwrevert.########################################
rpm exit 0
qubesd active; after: qubes-core-dom0-4.3.53-1.fc41.noarch
installed net.py: 0 check_netvm_change, 0 emulated-card refusal; app.py first pass: 0
rpm -V: 1 lines outside __pycache__: .M.......    /var/run/qubes 
== swap end 2026-12-13T17:59:34Z
```

</details>
