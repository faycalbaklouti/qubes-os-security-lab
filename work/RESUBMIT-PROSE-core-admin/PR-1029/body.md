A running HVM keeps sending traffic through its old net qube after the user switches its net qube, even to none, if it uses the emulated network card.

Security grounds: a compromised HVM can keep sending its own traffic through the old net qube after the user moves it behind a VPN qube or cuts it off, while `qvm-prefs` shows the new setting. The problem affects running HVMs that still use the emulated network card, and switches made while they run. The reports describe Windows guests. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.55-1 and the [Linux reproducer marmarek described](https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3649631895). Both switches succeeded. The guest sends one UDP packet per second, and after each switch the old net qube still received 19 of them in 20 seconds.

Changing the net qube moves the interface of the guest but leaves the interface of the stubdomain, which backs the emulated card, connected to the old net qube. The cause is [most likely in libxl](https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3649631895). Until that is fixed, qubesd refuses the switch while the stubdomain has a network interface, as [proposed on QubesOS/qubes-issues#10459](https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171):

```
$ qvm-prefs test-hvm netvm ''
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
```

qubesd checks xenstore for a network interface of the stubdomain, because [the virtualization mode alone isn't enough](https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181). The Linux stubdomain removes that interface when the PV driver of the guest unplugs the emulated card, so such an HVM can still switch. Changing or resetting `default_netvm` fails before any qube is detached if an affected HVM uses the default. For a paused affected HVM, qubesd now refuses the switch at once instead of deferring it until the HVM resumes. I read this from the code.

With a package built from `release4.3` plus this change, qubesd refused both switches of the affected HVM, and the change and the reset of `default_netvm`. Running PV and PVH qubes, an HVM with PV networking and the halted affected HVM could still switch. The two new unit tests fail without the change and pass with it. Qubes OS 4.3 is affected, and the commit cherry-picks onto that branch without conflict. I didn't run a paused HVM or a Windows guest. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/README.md) has the scripts, the logs and the tcpdump output of every capture.

<details>
<summary>Unmodified 4.3.55-1: every switch succeeds, and the traffic stays with the old net qube</summary>

Each log was made in dom0 by [the test script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/scripts/s1029.sh), started from [the run script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/scripts/chainA2.sh), which also swapped the packages, as [its log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/chainA2.log) shows. Each qube sends one UDP packet per second. A count is the number of its packets that tcpdump saw arriving in a net qube during the capture, and the tcpdump output of every capture is in the test record. The test record says the package is 4.3.55-1 from `current-testing`. The run log shows `rpm -K` reporting its signature as OK. These two logs are [repro-stock](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-repro-stock/dom0.log) (`bash s1029.sh repro stock`) and [default-stock](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-default-stock/dom0.log) (`PARTS="2" bash s1029.sh default stock`). The qubes were set up by `bash s1029.sh setup x` ([its log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-setup-x/dom0.log)).

```
== repro-stock start 2026-12-14T19:37:46Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 acc94d96324dba11fdf2259cf05b152760d4dfe29899cecb22df75096052573a: 0 new check, 0 refusal message
  19:39:36 test-hvm started: domid 116, stubdomain test-hvm-dm domid 117
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 19:39:41 seq=4 http=301
  19:40:02 domids: sys-firewall=4 test-fwa=114 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa   ip=10.137.0.25  running  vif: backend-domid=114 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  stubdomain device/vif: [0 ]
  19:40:23 capture 1-netvm-fwa: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
### 19:40:23 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  19:40:34 domids: sys-firewall=4 test-fwa=114 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  19:40:55 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
### 19:40:55 qvm-prefs test-hvm netvm ''
    exit code 0
  19:41:06 domids: sys-firewall=4 test-fwa=114 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=               ip=10.137.0.25  running  vif: 
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  19:41:27 capture 3-after-netvm-none: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
  19:41:27 guest: last results of its traffic loop
    guest: 19:41:22 seq=100 http=301
    guest: 19:41:24 seq=102 http=301
    guest: 19:41:26 seq=104 http=301
#### 19:41:28 netvm change while the HVM is halted
  19:41:38 test-hvm halted
### 19:41:38 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  19:42:18 test-hvm started: domid 118, stubdomain test-hvm-dm domid 119
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 19:42:22 seq=4 http=301
  19:42:43 domids: sys-firewall=4 test-fwa=114 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=115 state=4  
  19:43:04 capture 4-restarted-on-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=0
    in test-fwb   hvm=19
== repro-stock end 2026-12-14T19:43:17Z
```

```
== default-stock start 2026-12-14T19:43:17Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 acc94d96324dba11fdf2259cf05b152760d4dfe29899cecb22df75096052573a: 0 new check, 0 refusal message
#### part 2: the same change, and a reset of default_netvm, while an HVM that uses its emulated network card also runs on it
  19:45:21 test-hvm started: domid 123, stubdomain test-hvm-dm domid 124
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 19:45:26 seq=4 http=301
  19:45:47 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-apvh    netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=4 state=4  
    test-bpv     netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=4 state=4  
    test-zpvh    netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=4 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=4 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  19:46:09 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=19 bpv=20 zpvh=20 hvm=18
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
### 19:46:09 qubes-prefs default_netvm test-fwb
    exit code 0
    default_netvm is now test-fwb
  19:46:22 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=test-fwb
    test-apvh    netvm=test-fwb   ip=10.137.0.27  running  vif: backend-domid=115 state=4  
    test-bpv     netvm=test-fwb   ip=10.137.0.28  running  vif: backend-domid=115 state=4  
    test-zpvh    netvm=test-fwb   ip=10.137.0.29  running  vif: backend-domid=115 state=4  
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  19:46:45 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=0 bpv=0 zpvh=0 hvm=19
    in test-fwb   apvh=20 bpv=20 zpvh=20 hvm=0
### 19:46:45 qubes-prefs default_netvm sys-firewall
    exit code 0
### 19:46:56 qubes-prefs --default default_netvm
    exit code 0
    default_netvm is now []
  19:47:08 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=
    test-apvh    netvm=               ip=10.137.0.27  running  vif: 
    test-bpv     netvm=               ip=10.137.0.28  running  vif: 
    test-zpvh    netvm=               ip=10.137.0.29  running  vif: 
    test-hvm     netvm=               ip=10.137.0.25  running  vif: 
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  19:47:31 capture p2-3-after-reset-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=0 bpv=0 zpvh=0 hvm=19
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
### 19:47:31 qubes-prefs default_netvm sys-firewall
    exit code 0
  19:47:45 test qubes halted, default_netvm=sys-firewall
== default-stock end 2026-12-14T19:47:45Z
```

</details>

<details>
<summary>With this change: both switches and both default_netvm operations are refused, and the halted HVM still switches</summary>

[repro-fix](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-repro-fix/dom0.log) (`bash s1029.sh repro fix`) and [default-fix](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-default-fix/dom0.log) (`PARTS="1 2 3" bash s1029.sh default fix`). The package is the 4.3 branch (4.3.55) plus this change. It was built with `rpmbuild` from the spec file of the repository, as the [build log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/build-rpm.log) shows. It was built from the commit as it was before its last edit, which changed one line of a unit test and one sentence of the commit message. The two files outside the tests are identical in both ([comparison](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/tested-tree-vs-final.txt)). A paused HVM wasn't run. The new check comes before the part of the handler that defers a change for a paused qube.

```
== repro-fix start 2026-12-14T19:47:51Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.rcca1029.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 a45086768043b8109a929ca0e8f6a788806e74eee694e0d78e97ffc4ac7a0dfe: 1 new check, 1 refusal message
  19:49:05 test-hvm started: domid 126, stubdomain test-hvm-dm domid 127
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 19:49:10 seq=4 http=301
  19:49:31 domids: sys-firewall=4 test-fwa=125 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa   ip=10.137.0.25  running  vif: backend-domid=125 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=125 state=4  
  stubdomain device/vif: [0 ]
  19:49:52 capture 1-netvm-fwa: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=18
    in test-fwb   hvm=0
### 19:49:52 qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
  19:49:52 domids: sys-firewall=4 test-fwa=125 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa   ip=10.137.0.25  running  vif: backend-domid=125 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=125 state=4  
  19:50:13 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
### 19:50:13 qvm-prefs test-hvm netvm ''
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
  19:50:14 domids: sys-firewall=4 test-fwa=125 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa   ip=10.137.0.25  running  vif: backend-domid=125 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=125 state=4  
  19:50:35 capture 3-after-netvm-none: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
  19:50:35 guest: last results of its traffic loop
    guest: 19:50:30 seq=80 http=301
    guest: 19:50:32 seq=82 http=301
    guest: 19:50:34 seq=84 http=301
#### 19:50:35 netvm change while the HVM is halted
  19:50:47 test-hvm halted
### 19:50:47 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  19:51:31 test-hvm started: domid 128, stubdomain test-hvm-dm domid 129
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 19:51:36 seq=4 http=301
  19:51:57 domids: sys-firewall=4 test-fwa=125 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=115 state=4  
  19:52:18 capture 4-restarted-on-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=0
    in test-fwb   hvm=19
== repro-fix end 2026-12-14T19:52:29Z
```

```
== default-fix start 2026-12-14T19:58:24Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.rcca1029.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 a45086768043b8109a929ca0e8f6a788806e74eee694e0d78e97ffc4ac7a0dfe: 1 new check, 1 refusal message
#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)
  20:00:30 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-apvh    netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=4 state=4  
    test-bpv     netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=4 state=4  
    test-zpvh    netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=4 state=4  
    test-hvmpv   netvm=sys-firewall   ip=10.137.0.26  running  vif: backend-domid=4 state=4  
    test-hvmpv-dm stubdomain vif: backend-domid=4 state=-1  
### 20:00:32 qubes-prefs default_netvm test-fwb
    exit code 0
  20:00:56 capture p1-after-change: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   apvh=0 bpv=0 zpvh=0 hvmpv=0
    in test-fwb   apvh=15 bpv=15 zpvh=14 hvmpv=14
### 20:00:56 qubes-prefs default_netvm sys-firewall
    exit code 0
  20:01:18 capture p1-after-change-back: UDP packets arriving in each net qube during 15 s, by sending qube
    in sys-firewall   apvh=15 bpv=14 zpvh=15 hvmpv=14
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvmpv=0
#### part 2: the same change, and a reset of default_netvm, while an HVM that uses its emulated network card also runs on it
  20:02:12 test-hvm started: domid 139, stubdomain test-hvm-dm domid 140
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 20:02:17 seq=4 http=301
  20:02:38 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-apvh    netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=4 state=4  
    test-bpv     netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=4 state=4  
    test-zpvh    netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=4 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=4 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:03:01 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=19 bpv=20 zpvh=20 hvm=18
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
### 20:03:01 qubes-prefs default_netvm test-fwb
qubes-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
    default_netvm is now sys-firewall
  20:03:01 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-apvh    netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=4 state=4  
    test-bpv     netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=4 state=4  
    test-zpvh    netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=4 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=4 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:03:23 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=20 bpv=20 zpvh=19 hvm=19
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
### 20:03:23 qubes-prefs --default default_netvm
qubes-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
    default_netvm is now [sys-firewall]
  20:03:23 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-apvh    netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=4 state=4  
    test-bpv     netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=4 state=4  
    test-zpvh    netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=4 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=4 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:03:46 capture p2-3-after-reset-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=20 bpv=19 zpvh=20 hvm=19
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default
### 20:03:46 qvm-prefs test-hvm netvm sys-firewall
    exit code 0
### 20:03:57 qvm-prefs --default test-hvm netvm
    exit code 0
  20:03:57 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=4 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:04:12 test qubes halted, default_netvm=sys-firewall
== default-fix end 2026-12-14T20:04:12Z
```

</details>

<details>
<summary>With this change: running PV, PVH and PV-driver HVM qubes still switch</summary>

[regress-fix](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-regress-fix/dom0.log) (`bash s1029.sh regress fix`). The stubdomain of the HVM with the PV network driver has no interface left, so its switch goes through. The MiniOS stubdomain wasn't tested.

```
== regress-fix start 2026-12-14T19:52:29Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.rcca1029.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 a45086768043b8109a929ca0e8f6a788806e74eee694e0d78e97ffc4ac7a0dfe: 1 new check, 1 refusal message
#### test-bpv (pv)
  19:52:38 started, domid 130
  19:52:58 capture bpv-1-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   bpv=15
    in test-fwb   bpv=0
### 19:52:58 qvm-prefs test-bpv netvm test-fwb
    exit code 0
  19:53:20 capture bpv-2-after-netvm-fwb: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   bpv=0
    in test-fwb   bpv=15
    curl http://1.1.1.1/: 301
### 19:53:20 qvm-prefs test-bpv netvm ''
    exit code 0
  19:53:39 capture bpv-3-after-netvm-none: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   bpv=0
    in test-fwb   bpv=0
### 19:53:39 qvm-prefs test-bpv netvm test-fwa
    exit code 0
  19:54:00 capture bpv-4-after-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   bpv=15
    in test-fwb   bpv=0
    curl http://1.1.1.1/: 301
#### test-apvh (pvh)
  19:54:35 started, domid 131
  19:54:55 capture apvh-1-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   apvh=15
    in test-fwb   apvh=0
### 19:54:55 qvm-prefs test-apvh netvm test-fwb
    exit code 0
  19:55:16 capture apvh-2-after-netvm-fwb: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   apvh=0
    in test-fwb   apvh=14
    curl http://1.1.1.1/: 301
### 19:55:16 qvm-prefs test-apvh netvm ''
    exit code 0
  19:55:35 capture apvh-3-after-netvm-none: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   apvh=0
    in test-fwb   apvh=0
### 19:55:35 qvm-prefs test-apvh netvm test-fwa
    exit code 0
  19:55:56 capture apvh-4-after-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   apvh=14
    in test-fwb   apvh=0
    curl http://1.1.1.1/: 301
#### test-hvmpv (hvm)
  19:56:51 started, domid 132
  stubdomain device/vif: [] (empty: the guest's PV driver unplugged the emulated card)
  19:57:11 capture hvmpv-1-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   hvmpv=15
    in test-fwb   hvmpv=0
### 19:57:11 qvm-prefs test-hvmpv netvm test-fwb
    exit code 0
  19:57:32 capture hvmpv-2-after-netvm-fwb: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   hvmpv=0
    in test-fwb   hvmpv=15
    curl http://1.1.1.1/: 301
### 19:57:33 qvm-prefs test-hvmpv netvm ''
    exit code 0
  19:57:52 capture hvmpv-3-after-netvm-none: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   hvmpv=0
    in test-fwb   hvmpv=0
### 19:57:52 qvm-prefs test-hvmpv netvm test-fwa
    exit code 0
  19:58:13 capture hvmpv-4-after-netvm-fwa: UDP packets arriving in each net qube during 15 s, by sending qube
    in test-fwa   hvmpv=15
    in test-fwb   hvmpv=0
    curl http://1.1.1.1/: 301
== regress-fix end 2026-12-14T19:58:24Z
```

</details>

<details>
<summary>After 4.3.55-1 is installed again: every switch succeeds, and the traffic stays with the old net qube</summary>

[repro-revert](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-repro-revert/dom0.log) (`bash s1029.sh repro revert`) and [default-revert](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/logs/run2/s1029-default-revert/dom0.log) (`PARTS="2" bash s1029.sh default revert`).

```
== repro-revert start 2026-12-14T20:04:18Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 acc94d96324dba11fdf2259cf05b152760d4dfe29899cecb22df75096052573a: 0 new check, 0 refusal message
  20:05:30 test-hvm started: domid 142, stubdomain test-hvm-dm domid 143
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.23, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.23
    guest: traffic: 20:05:35 seq=4 http=301
  20:05:56 domids: sys-firewall=4 test-fwa=141 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwa   ip=10.137.0.25  running  vif: backend-domid=141 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=141 state=4  
  stubdomain device/vif: [0 ]
  20:06:17 capture 1-netvm-fwa: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
### 20:06:17 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  20:06:28 domids: sys-firewall=4 test-fwa=141 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=141 state=4  
  20:06:49 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=17
    in test-fwb   hvm=0
### 20:06:49 qvm-prefs test-hvm netvm ''
    exit code 0
  20:07:00 domids: sys-firewall=4 test-fwa=141 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=               ip=10.137.0.25  running  vif: 
    test-hvm-dm  stubdomain vif: backend-domid=141 state=4  
  20:07:21 capture 3-after-netvm-none: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
  20:07:21 guest: last results of its traffic loop
    guest: 20:07:17 seq=98 http=301
    guest: 20:07:19 seq=100 http=301
    guest: 20:07:21 seq=102 http=301
#### 20:07:21 netvm change while the HVM is halted
  20:07:31 test-hvm halted
### 20:07:31 qvm-prefs test-hvm netvm test-fwb
    exit code 0
  20:08:10 test-hvm started: domid 144, stubdomain test-hvm-dm domid 145
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.137.0.24, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.137.0.24
    guest: traffic: 20:08:14 seq=4 http=301
  20:08:35 domids: sys-firewall=4 test-fwa=141 test-fwb=115; default_netvm=sys-firewall
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=115 state=4  
  20:08:56 capture 4-restarted-on-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=0
    in test-fwb   hvm=20
== repro-revert end 2026-12-14T20:09:07Z
```

```
== default-revert start 2026-12-14T20:09:07Z host=dom0 boot_id=ad2c0b25-3d68-41b2-aed9-295fd7370e9e
qubes-core-dom0-4.3.55-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
dom0 kernel 6.18.66-2.qubes.fc41.x86_64; default_kernel for qubes 6.18.66-2.fc41
installed net.py sha256 acc94d96324dba11fdf2259cf05b152760d4dfe29899cecb22df75096052573a: 0 new check, 0 refusal message
#### part 2: the same change, and a reset of default_netvm, while an HVM that uses its emulated network card also runs on it
  20:11:09 test-hvm started: domid 149, stubdomain test-hvm-dm domid 150
    guest: xen_netfront loaded: 0
    guest: emulated NIC: eth0 (8139cp)
    guest: udhcpc: lease of 10.137.0.25 obtained from 10.138.18.33, lease time 864000
    guest: DHCP bound iface=eth0 ip=10.137.0.25 router=10.138.18.33
    guest: traffic: 20:11:14 seq=4 http=301
  20:11:35 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=sys-firewall
    test-apvh    netvm=sys-firewall   ip=10.137.0.27  running  vif: backend-domid=4 state=4  
    test-bpv     netvm=sys-firewall   ip=10.137.0.28  running  vif: backend-domid=4 state=4  
    test-zpvh    netvm=sys-firewall   ip=10.137.0.29  running  vif: backend-domid=4 state=4  
    test-hvm     netvm=sys-firewall   ip=10.137.0.25  running  vif: backend-domid=4 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:11:57 capture p2-1-before: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=19 bpv=20 zpvh=19 hvm=19
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
### 20:11:57 qubes-prefs default_netvm test-fwb
    exit code 0
    default_netvm is now test-fwb
  20:12:10 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=test-fwb
    test-apvh    netvm=test-fwb   ip=10.137.0.27  running  vif: backend-domid=115 state=4  
    test-bpv     netvm=test-fwb   ip=10.137.0.28  running  vif: backend-domid=115 state=4  
    test-zpvh    netvm=test-fwb   ip=10.137.0.29  running  vif: backend-domid=115 state=4  
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:12:32 capture p2-2-after-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=0 bpv=0 zpvh=0 hvm=19
    in test-fwb   apvh=19 bpv=20 zpvh=20 hvm=0
### 20:12:32 qubes-prefs default_netvm sys-firewall
    exit code 0
### 20:12:45 qubes-prefs --default default_netvm
    exit code 0
    default_netvm is now []
  20:12:57 domids: sys-firewall=4 test-fwa= test-fwb=115; default_netvm=
    test-apvh    netvm=               ip=10.137.0.27  running  vif: 
    test-bpv     netvm=               ip=10.137.0.28  running  vif: 
    test-zpvh    netvm=               ip=10.137.0.29  running  vif: 
    test-hvm     netvm=               ip=10.137.0.25  running  vif: 
    test-hvm-dm  stubdomain vif: backend-domid=4 state=4  
  20:13:20 capture p2-3-after-reset-attempt: UDP packets arriving in each net qube during 20 s, by sending qube
    in sys-firewall   apvh=0 bpv=0 zpvh=0 hvm=19
    in test-fwb   apvh=0 bpv=0 zpvh=0 hvm=0
### 20:13:20 qubes-prefs default_netvm sys-firewall
    exit code 0
  20:13:33 test qubes halted, default_netvm=sys-firewall
== default-revert end 2026-12-14T20:13:34Z
```

</details>

<details>
<summary>Unit tests</summary>

[checks/unit-arms.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/unit-arms.txt), made by [arms.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/scripts/arms.sh). `arm1` is the base with only the new tests added, `arm2` is this commit, and `arm3` is this commit with `qubes/app.py` and `qubes/vm/mix/net.py` reverted. The four `TC_80_QubesInitialPools` tests fail in all three, because the container has no loop devices. The script prints only the last six matching lines of each arm, so arms 1 and 3 show five of their six failing ids. The complete failing ids of each arm, from the files that the script wrote next to it, follow the file. Those per-arm files are not in the test record.

```
base 54618967645f712a6cab3f412b29584d8a2a75d1
head bb91b99fe13b995c6ddff41e3ebbc2a924550fec tree 655b64f80aa12ca887177435cf811490ce41c748
test files: qubes/tests/app.py qubes/tests/vm/mix/net.py
non-test files: qubes/app.py qubes/vm/mix/net.py
arm1 tree 13994ec52774642199febf35c43ea35aa4ba1288
arm3 tree 13994ec52774642199febf35c43ea35aa4ba1288
== arm1 (6be6b3ad92fd4e9ca0b8deb2aa91f31827d0762f): ./run-tests qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
6 failed, 67 passed, 3 skipped, 3 warnings in 8.16s
failed-or-error ids: 6
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
6 failed, 67 passed, 3 skipped, 3 warnings in 8.16s
== arm2 (bb91b99fe13b995c6ddff41e3ebbc2a924550fec): ./run-tests qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
4 failed, 69 passed, 3 skipped, 3 warnings in 6.65s
failed-or-error ids: 4
losetup: /tmp/tmp.DP8PXaSxo9: failed to set up loop device: No such file or directory
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
4 failed, 69 passed, 3 skipped, 3 warnings in 6.65s
== arm3 (e69d370134f819aceb91dad94b17c6fe779de860): ./run-tests qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
6 failed, 67 passed, 3 skipped, 3 warnings in 7.77s
failed-or-error ids: 6
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
6 failed, 67 passed, 3 skipped, 3 warnings in 7.77s
```

```
arm1
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
arm2
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
arm3
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic
```

</details>

<details>
<summary>Tests and lint in a Fedora 41 container, on this commit and on main</summary>

I ran these commands on this commit and on `main` 54618967 with [the container script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/scripts/ci-run.sh). The test record has the [versions](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-head/versions.txt), the [environment of this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-head/env.txt) and the [environment of main](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-main/env.txt).

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

Exit codes and last lines on this commit, from [exit-codes.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-head/exit-codes.txt) and [summary-line.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-head/summary-line.txt):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
14 failed, 1074 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 322.94s (0:05:22)
------------------------------------
Your code has been rated at 10.00/10

Success: no issues found in 63 source files
All done! ✨ 🍰 ✨
134 files would be left unchanged.
```

On `main` 54618967, from [exit-codes.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-main/exit-codes.txt) and [summary-line.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-main/summary-line.txt):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 367.94s (0:06:07)
```

The 14 failed and 36 erroring tests are storage and pool tests that the container can't run. Their ids are the same on both trees, byte for byte, in [the list for this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-head/failed-ids.txt) and [the list for main](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/checks/ci-main/failed-ids.txt). The test record keeps the exit codes, the last lines and the failing ids of each run. The complete output of the test-suite runs wasn't kept.

```
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_210_eq_files_by_attrs
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_001_snapshot_volume
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_005_appvm_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_006_template_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_007_resize_running
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_012_import_data_empty
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_100_remove_stale_precache_ok
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_101_remove_stale_precache_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_110_remove_stale_precache_stale
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_111_remove_stale_precache_stale_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_120_private_snapshots_disabled
```

</details>

QubesOS/qubes-issues#6829

Models used: verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
