Untrusted software in a running HVM using the emulated network card controls only its own traffic, but that traffic still leaves through the old net qube after the user switches net qubes or selects none. `qvm-prefs` and Qube Manager show the new value, so a change meant to cut the qube off or to route it through sys-whonix or a VPN qube silently does nothing until the qube restarts. Windows without the Qubes Windows Tools network driver is the common case. Users reported it in QubesOS/qubes-issues#6829. The issue's Linux reproducer showed both failures on Qubes OS 4.3.2.

libxl creates the stubdomain's vif, which carries the emulated NIC's traffic, only at startup. When qubesd changes the net qube through libvirt, only the guest's vif changes.

On hot-remove, libxl removes the matching stubdomain vif before the guest's. On hot-add, it copies the NIC to the stubdomain as at creation, replacing any vif an older toolstack left at that devid. If the stubdomain's add fails, libxl tries to remove the vifs the operation created and returns the error. This follows libxl's PCI hot-plug sequence for the guest and stubdomain. marmarek asked for this fix on QubesOS/qubes-core-admin#1029.

The Linux stubdomain image needs https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78 to bridge the vif that arrives after boot. With this patch alone, changing net qubes cuts off the emulated NIC until the qube restarts if the stubdomain is running the old image. MiniOS stubdomains cannot hot-plug, so the old vif is removed and the new one stays unused until the qube restarts (not tested).

0631 is in the upstreamable 600 band and applies cleanly to Xen 4.22.0 and master. I cannot certify the DCO under a pseudonym, so a maintainer must add the missing Signed-off-by to take it upstream. Please review rollback in `nic_add_undo()`.

<details><summary><strong>Testing and verification</strong></summary>

I ran it on a bare-metal Qubes OS 4.3.2 host with Xen 4.19.6-7 built from the signed source package with and without the patch, and the Linux stubdomain 4.3.4-1 built from its signed sources with the companion change, in four runs: stock, both changes, stock again, and this patch with the stock stubdomain image. With the stock packages, after `qvm-prefs test-hvm netvm net-b` exited 0, 21 packets in 20 s still arrived in net-a and none in net-b, the guest could not reach net-b, and after netvm none they kept arriving. With both changes, 0 packets arrived in net-a and 21 in net-b, the guest fetched a page from net-b's gateway and from the uplink qube two hops away, also after an ARP flush and a DHCP renewal; netvm none removed both vifs and no packets arrived anywhere, and the repeat stock run delivered 20 packets to net-a. With this patch alone, the stock image didn't bridge the moved vif, so no packets arrived until the qube restarted. PV, PVH and PV-driver HVM qubes still changed net qubes while running; an HVM left running from the stock packages had both vifs removed on netvm none, one left on netvm none had its stale stubdomain vif replaced, and the qubesd journal had no unhandled exception. Not tested: a Windows guest, the MiniOS stubdomain, and a failed stubdomain add. Full logs, scripts and package hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1dd6aa83f6a7f39b863eb9708542c4014b0813d4/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md

</details>

<details><summary>Stock packages: the stubdomain's vif stays on net-a (domid 4347)</summary>

```
### 20:54:09 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.4 s
    test-hvm-dm   stubdomain domid 4350 vif: backend-domid=4347 state=4   device/vif: [0 ]
  20:54:42 capture 1-stock-hvm-on-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=21
    in net-b    hvm=0
```

Stock packages again, after the patched runs:

```
### 21:12:50 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4372 vif: backend-domid=4347 state=4   device/vif: [0 ]
  21:13:23 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

</details>

<details><summary>With this patch and the stubdomain change: the vif moves to net-b (domid 4348), and netvm none removes it</summary>

```
### 20:58:14 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4354 vif: backend-domid=4348 state=4   device/vif: [0 ]
  20:58:46 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=21
    curl http://10.137.0.14:8000/ (net-b gateway): 200; http://10.137.0.12:8000/ (uplink qube, two hops): 200
### 20:58:49 qvm-prefs test-hvm netvm ''
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4354 vif:  device/vif: []
  20:59:21 capture 3-after-netvm-none: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
```

</details>

<details><summary>PV-driver HVM with both changes: its stubdomain drops the new vif, the route stays on the guest's vif</summary>

```
### 21:04:28 qvm-prefs test-hvm-pv netvm net-b
    test-hvm-pv-dm stubdomain domid 4360 vif: backend-domid=4348 state=-1   device/vif: []
    net-b: route for 10.137.0.21 (test-hvm-pv): 10.137.0.21 dev vif4359.0 scope link metric 28393 ;
  21:04:48 capture hvmpv-2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 15 s, by sending qube
    in net-a    hvmpv=0
    in net-b    hvmpv=16
```

</details>

QubesOS/qubes-issues#6829
Requires: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78

Written with AI assistance: Claude Fable 5.1 wrote the patch and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the patch and trimmed the text, the packages were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.
