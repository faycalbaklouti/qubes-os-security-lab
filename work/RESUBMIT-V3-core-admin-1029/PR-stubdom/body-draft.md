Untrusted software in a running HVM that drives the emulated network card (no Xen PV network driver; Windows without the Qubes Windows Tools network driver is the common case) controls only its own traffic, and that is enough to get past the user's choice of net qube: after the netvm is changed while the qube runs, the traffic keeps leaving through the old net qube while `qvm-prefs` shows the new one. Users reported it in QubesOS/qubes-issues#6829. On a bare-metal Qubes OS 4.3.2 host the issue's Linux reproducer showed 20 packets in 20 s still arriving in the old net qube after the change; with the libxl patch and this change they arrive in the new one and none in the old, and the guest reaches the new net qube.

The stubdomain bridges its vif (`eth0`) into `br0` once, at boot, so a vif the toolstack adds later stays unused. An mdev rule now runs the same setup for a vif that appears after boot, so the emulated NIC follows the guest to the new net qube. For that, `mdev` runs in the standard image too, not only in the full one; an HVM without audio and without `stubdom-qrexec` uses the standard image. When no emulated NIC needs the uplink, because the guest's PV driver unplugged it at boot or the qube started without a net qube, the new vif is dropped the way `qemu-ifdown` drops it on unplug; otherwise the net qube may prefer the route through the stubdomain over the guest's own vif. The boot-time and the hotplug path share one script, which acts only on the vif of `nic0`, and the image stays BusyBox-only with the applets it has.

This needs VMMXEN_PR_URL, which adds a vif to the stubdomain on every change of net qube; without it nothing adds a vif after boot and this change does nothing.

Two things to know beyond the symptom. The DHCP server keeps serving the gateway address the qube started with, and the guest keeps using it: the net qube answers ARP for it, so traffic flows, but `ping` of the gateway address itself is not expected to work. A running HVM whose stubdomain booted from the old image gets the handler only after the qube restarts; until then a change of net qube under the new packages cuts it off.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a bare-metal Qubes OS 4.3.2 host with the stubdomain 4.3.4-1 built from its signed sources with these two commits (both images) and Xen 4.19.6-7 built from the signed source package with the companion libxl patch, against the signed stock packages. Stock: after `qvm-prefs test-hvm netvm net-b` the stubdomain's vif stays on net-a, and 20 packets in 20 s still arrive there and none in net-b. With both changes the vif moves to net-b and is bridged: 0 packets in net-a, 20 in net-b, HTTP 200 from the guest to net-b's gateway and to the uplink qube two hops away, also after an ARP flush and a DHCP renewal; the full image gives the same result, netvm none removes both vifs, and the libxl patch with the stock image cuts the qube off until it restarts. An HVM with a PV driver drops the new vif at once and the net qube's route for the guest stays on the guest's own vif; PV and PVH qubes change net qubes as before, and the qubesd journal had no unhandled exception. I didn't test a Windows guest, the MiniOS stubdomain, or USB passthrough through the full image after the change. Full logs, scripts and package hashes: PROOF_URL

</details>

<details><summary>Both changes, standard image: the stubdomain's vif follows the guest</summary>

```
### 20:21:45 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4323 vif: backend-domid=4291 state=4   device/vif: [0 ]
  20:22:17 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=20
    curl http://10.137.0.14:8000/ (net-b gateway): 200; http://10.137.0.12:8000/ (uplink qube, two hops): 200
    guest DHCP renewal: udhcpc: lease of 10.137.0.16 obtained from 10.137.0.13, lease time 864000;DHCP bound iface=ens6 ip=10.137.0.16 router=10.137.0.13;
    curl again: 200; two hops: 200
```

</details>

<details><summary>PV-driver HVM: the handler drops the vif, the route stays on the guest's vif</summary>

```
### 20:28:02 qvm-prefs test-hvm-pv netvm net-b
    test-hvm-pv-dm stubdomain domid 4331 vif: backend-domid=4291 state=-1   device/vif: []
    net-b: route for 10.137.0.21 (test-hvm-pv): 10.137.0.21 dev vif4330.0 scope link metric 28422 ;
  20:28:23 capture hvmpv-2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 15 s, by sending qube
    in net-a    hvmpv=0
    in net-b    hvmpv=15
```

</details>

<details><summary>Stock stubdomain image with the libxl patch: cut off until restart</summary>

```
### 20:32:55 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4339 vif: backend-domid=4291 state=4   device/vif: [0 ]
  20:33:28 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
    curl http://10.137.0.14:8000/ (net-b gateway): 000; http://10.137.0.12:8000/ (uplink qube, two hops): 000
```

</details>

<details><summary>Stock packages, for contrast</summary>

```
### 20:05:05 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.2 s
    test-hvm-dm   stubdomain domid 4309 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:05:37 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

</details>

QubesOS/qubes-issues#6829
Requires: VMMXEN_PR_URL
