# Facts for the new PR on QubesOS/qubes-vmm-xen-stubdom-linux (the stubdomain part of the proper fix behind QubesOS/qubes-core-admin#1029)

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Fable 5.1 from the branch `fix/vif-hotplug` (two commits on `main` 33cfacfd: `rootfs: run mdev in the standard image too`, `rootfs: bridge a vif that appears after boot`; tree fadc6a4f), the councils' records and the live runs on a bare-metal Qubes OS 4.3.2 host. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The body of a new pull request. Title: `rootfs: bridge a vif that appears after boot [sec:mid]` (the second commit's subject plus the tag; the same tag as #1029 and the libxl PR). Base `main`. Trailer lines last: `QubesOS/qubes-issues#6829` (bare), `Requires: <vmm-xen PR url>` written as the literal placeholder VMMXEN_PR_URL, and no AI-disclosure line (added after the text is written). Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

The first paragraph gives the security grounds in the project's form: the attacker named with "untrusted", "malicious" or "attacker", what it controls, the boundary, the precondition, and what was shown ("shown"/"showed"). Don't open with code names. Don't make the PR or the change the subject of a sentence.

## Security grounds (V, first; the same facts as the libxl PR, said once)

- Attacker: untrusted software in a running HVM whose guest drives the emulated network card (no Xen PV network driver; Windows without the Qubes Windows Tools network driver is the common case). It controls only its own traffic.
- Boundary: the user's choice of net qube: after a change of netvm while the qube runs, the traffic keeps leaving through the old net qube while `qvm-prefs` shows the new one. Users reported it (QubesOS/qubes-issues#6829, labelled `security`).
- Shown on Qubes OS 4.3.2 (bare metal) with the issue's Linux reproducer: 20 packets in 20 s kept arriving in the old net qube after the change; with the libxl patch and this change, they arrive in the new one and none in the old, and the guest reaches the new net qube.

## Cause and the change (V)

- Cause, one sentence: the stubdomain bridges its vif (`eth0`) into `br0` once, at boot, so a vif that the toolstack adds later (with VMMXEN_PR_URL, on every change of net qube) stays unused.
- Change, in behaviour terms: an mdev rule runs the same setup for a vif that appears after boot, so the emulated NIC follows the guest to the new net qube; `mdev` now runs in the standard image too, not only in the full one (an HVM without audio and without `stubdom-qrexec` uses the standard image). When no emulated NIC needs the uplink, because the guest's PV driver unplugged it at boot or the qube started without a net qube, the new vif is dropped the way `qemu-ifdown` drops it on unplug; otherwise the net qube may prefer the route through the stubdomain over the guest's own vif.
- Why this design (one clause): the boot-time and the hotplug path share one script, the handler acts only on the vif of `nic0` (`device/vif/0`), and the image keeps BusyBox-only shell with the applets it has.
- Companion (V, one sentence): needs VMMXEN_PR_URL; without it nothing adds a vif after boot and this change does nothing.
- Behaviour beyond the symptom a reviewer must know (V, one sentence each): the DHCP server keeps serving the gateway address the qube started with, and the guest keeps using it (the net qube answers ARP for it, so traffic flows; `ping` of the gateway address itself is not expected to work); a running HVM whose stubdomain booted from the old image gets the handler only after the qube restarts.

## Testing and verification (T: at most six plain sentences; the proof page has the rest)

- Where: a bare-metal Qubes OS 4.3.2 host (KSM off; functional test), the stubdomain 4.3.4-1 built from its signed sources with these two commits (both images), Xen 4.19.6-7 built from the signed source package with the companion libxl patch; the stock packages are the signed ones; arms: stock, both changes, the libxl patch with the stock stubdomain image, stock again.
- Before (stock): after `qvm-prefs test-hvm netvm net-b` (exit 0) the stubdomain's vif stays on net-a: 20 packets in 20 s still arrive there and none in net-b.
- After (both changes, standard image): the stubdomain's vif moves to net-b and is bridged: 0 packets in net-a, 20 in net-b, HTTP 200 from the guest to net-b's gateway and to the uplink qube two hops away, also after an ARP flush and a DHCP renewal; netvm none: both vifs gone, 0 packets; the full image gives the same result (20 in net-b, HTTP 200); with the libxl patch and the stock image the qube is cut off instead (0 packets, HTTP 000) until it restarts.
- Normal use: the PV-driver HVM's stubdomain drops the new vif at once and the net qube's route for the guest stays on the guest's own vif (15 packets per 15 s follow each change, HTTP 200); PV and PVH qubes change net qubes as before; the qubesd journal had no unhandled exception.
- A stubdomain that booted from the old image gets no handler until the qube restarts: such an HVM is cut off by a change of net qube under the new packages (shown).
- Not tested: a Windows guest, the MiniOS stubdomain, USB passthrough through the full image after the change (unchanged code). Full logs, scripts and package hashes: PROOF_URL

## Decisive lines (F: quote exactly; net-a is domid 4290, net-b 4291)

With both changes, standard image (the stubdomain's vif follows the guest):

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

PV-driver HVM (the handler drops the vif; the route stays on the guest's vif):

```
### 20:28:02 qvm-prefs test-hvm-pv netvm net-b
    test-hvm-pv-dm stubdomain domid 4331 vif: backend-domid=4291 state=-1   device/vif: []
    net-b: route for 10.137.0.21 (test-hvm-pv): 10.137.0.21 dev vif4330.0 scope link metric 28422 ;
  20:28:23 capture hvmpv-2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 15 s, by sending qube
    in net-a    hvmpv=0
    in net-b    hvmpv=15
```

Stock stubdomain image with the libxl patch (cut off until restart):

```
### 20:32:55 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4339 vif: backend-domid=4291 state=4   device/vif: [0 ]
  20:33:28 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
    curl http://10.137.0.14:8000/ (net-b gateway): 000; http://10.137.0.12:8000/ (uplink qube, two hops): 000
```

Stock packages (for contrast):

```
### 20:05:05 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.2 s
    test-hvm-dm   stubdomain domid 4309 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:05:37 capture 2-after-netvm-fwb: UDP packets to <public-ip>:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

## Leave out (X)

How the bug was found, lab host names, lane and council names, the test scripts' names, model names.
