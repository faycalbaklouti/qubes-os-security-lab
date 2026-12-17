Untrusted software in a running HVM that drives the emulated network card can bypass the user's choice of net qube by controlling only its own traffic. After a live switch, traffic still leaves through the old net qube while `qvm-prefs` shows the new one. Windows without the Qubes Windows Tools network driver is the common case (no Xen PV network driver). Users reported it in QubesOS/qubes-issues#6829. The issue's Linux reproducer showed this on Qubes OS 4.3.2. With the libxl patch and this change, the packets arrive in the new net qube and none in the old, and the guest reaches the new net qube.

The stubdomain bridges its vif (`eth0`) into `br0` only at boot, leaving later vifs unused. An mdev rule repeats this setup for later vifs, so the emulated NIC follows the guest to the new net qube. `mdev` now also runs in the standard image used by HVMs without audio or `stubdom-qrexec`. If the guest's PV driver unplugged the emulated NIC at boot or the qube started without a net qube, the handler drops the new vif as `qemu-ifdown` does on unplug. Otherwise the net qube may prefer the route through the stubdomain over the guest's own vif. Boot and hotplug share a script limited to `nic0`'s vif and existing BusyBox applets.

The separate libxl patch in QubesOS/qubes-vmm-xen adds a stubdomain vif on each net qube change. Without it, the switch doesn't trigger the handler.

The guest keeps using the original gateway address that DHCP still offers. The net qube answers ARP for it, so traffic flows, but pinging that address isn't expected to work. An HVM using the old image gets the handler only on restart. Until then, switching net qubes under the new packages cuts it off.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a bare-metal Qubes OS 4.3.2 host with the stubdomain 4.3.4-1 built from its signed sources with these two commits (both images) and Xen 4.19.6-7 built from the signed source package with the companion libxl patch, against the signed stock packages. Stock: after `qvm-prefs test-hvm netvm net-b` the stubdomain's vif stays on net-a, and 21 packets in 20 s still arrive there and none in net-b. With both changes the vif moves to net-b and is bridged: 0 packets in net-a, 21 in net-b, HTTP 200 from the guest to net-b's gateway and to the uplink qube two hops away, also after an ARP flush and a DHCP renewal. The full image gives the same result, netvm none removes both vifs, and the libxl patch with the stock image cuts the qube off until it restarts. With a PV driver, the stubdomain drops the new vif at once and the net qube keeps routing through the guest's vif; PV and PVH qubes change net qubes as before, and the qubesd journal had no unhandled exception. I didn't test a Windows guest, the MiniOS stubdomain, or USB passthrough with the patched full image. Full logs, scripts and package hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1dd6aa83f6a7f39b863eb9708542c4014b0813d4/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md

</details>

<details><summary>Both changes, standard image: the stubdomain's vif follows the guest</summary>

```
### 20:58:14 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4354 vif: backend-domid=4348 state=4   device/vif: [0 ]
  20:58:46 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=21
    curl http://10.137.0.14:8000/ (net-b gateway): 200; http://10.137.0.12:8000/ (uplink qube, two hops): 200
    guest DHCP renewal: udhcpc: lease of 10.137.0.16 obtained from 10.137.0.13, lease time 864000;DHCP bound iface=ens6 ip=10.137.0.16 router=10.137.0.13;
    curl again: 200; two hops: 200
```

</details>

<details><summary>PV-driver HVM: the handler drops the vif, the route stays on the guest's vif</summary>

```
### 21:04:28 qvm-prefs test-hvm-pv netvm net-b
    test-hvm-pv-dm stubdomain domid 4360 vif: backend-domid=4348 state=-1   device/vif: []
    net-b: route for 10.137.0.21 (test-hvm-pv): 10.137.0.21 dev vif4359.0 scope link metric 28393 ;
  21:04:48 capture hvmpv-2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 15 s, by sending qube
    in net-a    hvmpv=0
    in net-b    hvmpv=16
```

</details>

<details><summary>Stock stubdomain image with the libxl patch: cut off until restart</summary>

```
### 21:08:57 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4368 vif: backend-domid=4348 state=4   device/vif: [0 ]
  21:09:30 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
    curl http://10.137.0.14:8000/ (net-b gateway): 000; http://10.137.0.12:8000/ (uplink qube, two hops): 000
```

</details>

<details><summary>Stock packages</summary>

```
### 20:54:09 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.4 s
    test-hvm-dm   stubdomain domid 4350 vif: backend-domid=4347 state=4   device/vif: [0 ]
  20:54:42 capture 1-stock-hvm-on-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=21
    in net-b    hvm=0
```

</details>

QubesOS/qubes-issues#6829
Requires: the libxl change in QubesOS/qubes-vmm-xen

Written with AI assistance: Claude Fable 5.1 wrote the two commits and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the commits and trimmed the text, the images were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.
