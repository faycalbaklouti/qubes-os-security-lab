Untrusted software in a running HVM whose guest drives the emulated network card controls only its own traffic, but after the user sets the qube's net qube to another qube or to none while it runs, that traffic keeps leaving through the old net qube. `qvm-prefs` and Qube Manager show the new value, so a change meant to cut the qube off or to route it through sys-whonix or a VPN qube silently does nothing until the qube restarts. Windows without the Qubes Windows Tools network driver is the common case; users reported it in QubesOS/qubes-issues#6829. I showed it on Qubes OS 4.3.2 with the issue's Linux reproducer: after `qvm-prefs test-hvm netvm net-b` exited 0, 20 of the guest's packets in 20 s still arrived in net-a and none in net-b, and with netvm set to none they kept arriving.

An HVM with a stubdomain has two vifs per NIC: its own and the stubdomain's, which carries the emulated NIC's traffic. libxl creates the stubdomain's vif only when it starts the stubdomain, and the NIC hot-plug that libvirt does for qubesd on a net qube change updates only the guest's vif.

With this patch, a hot-remove also removes the stubdomain's vif of the same devid before the guest's, and a hot-add gives the stubdomain the same copy of the NIC as at creation, replacing a vif an older toolstack left at that devid. If the stubdomain's add fails, the vifs the operation created are removed again and the error is returned. Domain creation and destruction are unchanged; PV, PVH and HVMs without a stubdomain take the old path. This is the shape of libxl's PCI hot-plug, which already chains the guest's and the stubdomain's operations, and the proper fix asked for on QubesOS/qubes-core-admin#1029.

The Linux stubdomain image needs STUBDOM_PR_URL to bridge the vif that arrives after boot; with this patch alone, a change of net qube cuts the emulated NIC off instead of leaving it on the old net qube. Two consequences a reviewer should know: a running HVM whose stubdomain booted from the old image is cut off by a change of net qube until the qube restarts, and a MiniOS stubdomain cannot hot-plug, so there the old vif is removed and the new one stays unused until the qube restarts (not tested).

The patch is written for upstream Xen and applies to 4.22.0 and master without conflict, so it sits in the 600 band. It carries no Signed-off-by, because I cannot certify the DCO under a pseudonym; a maintainer who takes it upstream needs to sign it off, as said on #1029. Please check the rollback in `nic_add_undo()`, which I reviewed but could not make fail.

<details><summary><strong>Testing and verification</strong></summary>

I ran it on a bare-metal Qubes OS 4.3.2 host with Xen 4.19.6-7 built from the signed source package with and without the patch, and the Linux stubdomain 4.3.4-1 built from its signed sources with the companion change, in four arms: stock, both changes, stock again, and this patch with the stock stubdomain image. With the stock packages, after `qvm-prefs test-hvm netvm net-b` exited 0, 20 packets in 20 s still arrived in net-a and none in net-b, the guest could not reach net-b, and after netvm none they kept arriving. With both changes, 0 packets arrived in net-a and 20 in net-b, the guest fetched a page from net-b's gateway and from the uplink qube two hops away, also after an ARP flush and a DHCP renewal; netvm none removed both vifs and no packets arrived anywhere, and the stock packages again gave 21 in net-a. With this patch and the stock stubdomain image, the stubdomain's vif moved but nothing bridged it, so no packets arrived anywhere until the qube restarted. PV, PVH and PV-driver HVM qubes still changed net qubes while running; an HVM left running from the stock packages had both vifs removed on netvm none, one left on netvm none had its stale stubdomain vif replaced (libxl logs "stubdomain already has vif 0, replacing it"), and the qubesd journal had no unhandled exception. Not tested: a Windows guest, the MiniOS stubdomain, and a failed stubdomain add. Full logs, scripts and package hashes: PROOF_URL

</details>

<details><summary>Stock packages: the stubdomain's vif stays on net-a (domid 4290)</summary>

```
### 20:05:05 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.2 s
    test-hvm-dm   stubdomain domid 4309 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:05:37 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

Stock packages again, after the patched runs:

```
### 20:36:51 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4343 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:37:23 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=21
    in net-b    hvm=0
```

</details>

<details><summary>With this patch and the stubdomain change: the vif moves to net-b (domid 4291), and netvm none removes it</summary>

```
### 20:21:45 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4323 vif: backend-domid=4291 state=4   device/vif: [0 ]
  20:22:17 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=20
    curl http://10.137.0.14:8000/ (net-b gateway): 200; http://10.137.0.12:8000/ (uplink qube, two hops): 200
### 20:22:20 qvm-prefs test-hvm netvm ''
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4323 vif:  device/vif: []
  20:22:53 capture 3-after-netvm-none: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
```

</details>

<details><summary>PV-driver HVM with both changes: its stubdomain drops the new vif, the route stays on the guest's vif</summary>

```
### 20:28:02 qvm-prefs test-hvm-pv netvm net-b
    test-hvm-pv-dm stubdomain domid 4331 vif: backend-domid=4291 state=-1   device/vif: []
    net-b: route for 10.137.0.21 (test-hvm-pv): 10.137.0.21 dev vif4330.0 scope link metric 28422 ;
  20:28:23 capture hvmpv-2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 15 s, by sending qube
    in net-a    hvmpv=0
    in net-b    hvmpv=15
```

</details>

QubesOS/qubes-issues#6829
Requires: STUBDOM_PR_URL
