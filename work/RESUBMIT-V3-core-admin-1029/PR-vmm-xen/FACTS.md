# Facts for the new PR on QubesOS/qubes-vmm-xen (the libxl part of the proper fix behind QubesOS/qubes-core-admin#1029)

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Fable 5.1 from the branch `fix/stubdom-nic-hotplug` of qubes-vmm-xen (one commit on `main` 9b0525df, patch file `0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch` plus its `Patch0631:` line in `xen.spec.in`), the Xen commit it carries (xen RELEASE-4.19.6 plus the patch), the councils' records and the live runs on a bare-metal Qubes OS 4.3.2 host. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The body of a new pull request. Title: `Add and remove the stubdomain's vif on NIC hotplug [sec:mid]` (the commit subject plus the tag; the same tag as #1029). Base `main`; the patch also applies to `release4.3`. Write the trailer lines last: `QubesOS/qubes-issues#6829` (bare: the companion is needed too), `Requires: <stubdom PR url>` written as the literal placeholder STUBDOM_PR_URL, and no AI-disclosure line (that sentence is added after the text is written). Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker", says what it controls and which boundary it crosses. The same paragraph says what was shown with the word "shown" or "showed". Don't open with code names. Don't make the PR or the patch the subject of a sentence.

## Security grounds (V, first)

- Attacker: untrusted software in a running HVM whose guest drives the emulated network card, because it has no Xen PV network driver (Windows without the Qubes Windows Tools network driver is the common case). It controls only its own traffic.
- Boundary: the user's choice of net qube. After the user sets the qube's netvm to another qube or to none while it runs, `qvm-prefs` and Qube Manager show the new value, but the traffic keeps leaving through the old net qube. That matters when the change is meant to cut the qube off or to route it through sys-whonix or a VPN qube.
- Precondition: an HVM without a PV network driver and a change of net qube while it runs; default settings otherwise. Users reported it (QubesOS/qubes-issues#6829, labelled `security` by the maintainers).
- Shown on Qubes OS 4.3.2 (bare metal, Xen 4.19.6-7, Linux stubdomain 4.3.4-1) with the issue's Linux reproducer (`xen_emul_unplug=ide-disks module_blacklist=xen_netfront`): after `qvm-prefs <hvm> netvm <other>` exited 0, 20 of its packets in 20 s still arrived in the old net qube and none in the new one, the guest could not reach the new net qube, and with netvm set to none the packets kept arriving. With this patch and the companion stubdomain change, the packets arrive in the new net qube and none in the old one, and with netvm none they stop.

## Cause and the change (V)

- Cause: an HVM with a stubdomain has two vifs per NIC: its own and the stubdomain's, which carries the emulated NIC's traffic. libxl creates the stubdomain's vif only when it starts the stubdomain (`libxl__spawn_stub_dm()`), and NIC hot-plug (`libxl_device_nic_add()`/`_remove()`, which libvirt calls for qubesd) updates only the guest's vif.
- Change (one Xen patch, carried as `0631` in the upstreamable 600 band): on a hot-remove, libxl removes the stubdomain's vif of the same devid (looked up in xenstore) before the guest's; on a hot-add, it gives the stubdomain the same copy of the NIC as at creation, with the guest's devid, replacing a vif an older toolstack left at that devid; if the stubdomain's add fails, it removes the vifs the operation created again and returns the error. Domain creation and destruction are unchanged; PV, PVH and HVMs without a stubdomain take the old path.
- Why this design (one clause): the same shape as libxl's PCI hot-plug, which already chains the guest's and the stubdomain's operations; marmarek pointed at the device removal callbacks on #10459 and asked for a proper fix on #1029.
- Companion (V, one sentence): the Linux stubdomain image needs STUBDOM_PR_URL to bridge the vif that arrives after boot; with this patch alone, a change of net qube cuts the emulated NIC off (fail closed) instead of leaving it on the old net qube.
- Upstream (V, one sentence): the patch is written for upstream Xen (it applies to 4.22.0 and master without conflict) and carries no Signed-off-by, because the author cannot certify the DCO under a pseudonym; a maintainer who takes it upstream needs to sign it off, as said on #1029.
- Behaviour beyond the symptom a reviewer must know (V, one sentence each): a running HVM whose stubdomain booted from the old image is cut off by a change of net qube until the qube restarts (its stubdomain has no hotplug handler); a MiniOS stubdomain cannot hot-plug, so there the old vif is removed and the new one stays unused until the qube restarts (not tested, the legacy image is opt-in).

## Testing and verification (T: at most six plain sentences; the proof page has the rest)

- Where: a bare-metal Qubes OS 4.3.2 host (KSM off; functional test), Xen 4.19.6-7 built from the signed source package with and without the patch, the Linux stubdomain 4.3.4-1 built from its signed sources with the companion change (both images); the stock packages are the signed ones. Three arms: stock, both changes, the stock packages again; a fourth arm with this patch and the stock stubdomain image.
- Before (stock): after `qvm-prefs test-hvm netvm net-b` (exit 0) the stubdomain's vif stays on net-a: 20 packets in 20 s still arrive in net-a, none in net-b, and the guest cannot reach net-b; after netvm none they keep arriving.
- After (both changes): the stubdomain's vif moves to net-b: 0 packets in net-a, 20 in net-b, the guest fetches a page from net-b's gateway and from the uplink qube two hops away (HTTP 200), also after an ARP flush and a DHCP renewal; netvm none removes both vifs and 0 packets arrive anywhere; back to net-a: 21 in net-a. Stock again: 21 in net-a after the change, as before.
- This patch with the stock stubdomain image: the stubdomain's vif moves but the old image does not bridge it: 0 packets anywhere and HTTP 000 until the qube restarts (fail closed, as the body says).
- Normal use with both changes: PV, PVH and PV-driver HVM qubes still change net qubes while running (packets follow, HTTP 200; the PV-driver HVM's stubdomain drops the new vif and the route stays on the guest's vif); an HVM left running from the stock packages has both vifs removed on netvm none, and one left on netvm none has its stale stubdomain vif replaced (libxl logs "stubdomain already has vif 0, replacing it"); an HVM on the full stubdomain image behaves like the standard one; the qubesd journal had no unhandled exception.
- Not tested: a Windows guest, the MiniOS stubdomain, a failed stubdomain add (rollback reviewed, not run). Full logs, scripts and package hashes: PROOF_URL

## Decisive lines (F: quote exactly; net-a is domid 4290, net-b 4291)

Stock Xen 4.19.6-7 and stubdomain 4.3.4-1:

```
### 20:05:05 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.2 s
    test-hvm-dm   stubdomain domid 4309 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:05:37 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

With this patch and the stubdomain change:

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

PV-driver HVM with both changes (its stubdomain drops the new vif; the route in net-b is on the guest's vif):

```
### 20:28:02 qvm-prefs test-hvm-pv netvm net-b
    test-hvm-pv-dm stubdomain domid 4331 vif: backend-domid=4291 state=-1   device/vif: []
    net-b: route for 10.137.0.21 (test-hvm-pv): 10.137.0.21 dev vif4330.0 scope link metric 28422 ;
  20:28:23 capture hvmpv-2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 15 s, by sending qube
    in net-a    hvmpv=0
    in net-b    hvmpv=15
```

Stock packages again:

```
### 20:36:51 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4343 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:37:23 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=21
    in net-b    hvm=0
```

## Leave out (X)

How the bug was found, lab host names, lane and council names, the test scripts' names, model names (they go in the disclosure sentence and on the proof page).
