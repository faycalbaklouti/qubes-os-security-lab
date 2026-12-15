# Finding 02: how-to-use-usb-devices.rst: the "Finding the right USB controller" method gives the USB qube's own PCI address, so the page's `qvm-pci` command attaches an unrelated dom0 device

**Page:** `user/how-to-guides/how-to-use-usb-devices.rst`, section "Finding the right USB controller" (QubesOS/qubes-doc `main` at `43dfee9c`, 2026-12-09).
**Tested on:** private nested Qubes OS 4.3.2 lab with an emulated VT-d IOMMU so that PCI passthrough works, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, Xen 4.19.6-7; `sys-usb` is HVM (the default) with a QEMU xHCI controller at dom0 `00:04.0` and an emulated USB stick (`46f4:0001`) on it. Nested lab, KSM on at L0.

No security impact is claimed. This is a functional documentation bug whose wrong result can take a device away from dom0.

## What the page says

"First, find out which USB bus the device is connected to (note that these steps need to be run from a terminal inside your USB qube)", then `readlink /sys/bus/usb/devices/usb3`, "the text between `/pci0000:00/0000:` and `/usb3` i.e. `00:1a.0` is the BDF address. Strip the address and pass it to the qvm-pci tool": `qvm-pci attach --persistent personal dom0:00_1a.0`.

## What happens on 4.3.2

Inside an HVM qube, passed-through devices get the qube's own PCI addresses: the xHCI controller that dom0 calls `00:04.0` is `00:06.0` inside `sys-usb` (SeaBIOS log: `(d3) PCI: XHCI at 00:06.0`). The page's method yields `00:06.0`, and in dom0 `00:06.0` is a different device, here dom0's virtio console. `qvm-pci attach --persistent` accepts it without a warning.

| Arm | Address the method yields | `qvm-pci attach --persistent <target> dom0:...` | dom0 device at that address |
|---|---|---|---|
| 1: page as written | `00:06.0` | rc=0 | `00:06.0 Communication controller [0780]: Red Hat, Inc. Virtio console [1af4:1003]` |
| 2: patched page (qube address -> vendor:device ID -> dom0 address) | `00:04.0` (one match for `1b36:000d` in dom0) | rc=0 | `00:04.0 USB controller [0c03]: Red Hat, Inc. QEMU XHCI Host Controller [1b36:000d]`, the controller holding the stick |
| 3: page as written again | `00:06.0` | rc=0 | the virtio console again |

Verbatim (`logs/32-usb-arms.log`):

```
USB stick on bus 3; readlink /sys/bus/usb/devices/usb3 -> ../../../devices/pci0000:00/0000:00:06.0/usb3
page: text between /pci0000:00/0000: and /usb3 -> 00:06.0
+ qvm-pci attach --persistent test-usbtarget dom0:00_06.0
rc=0
that dom0 address is:
00:06.0 Communication controller [0780]: Red Hat, Inc. Virtio console [1af4:1003]
...
+ (USB qube) lspci -n -s 00:06.0
00:06.0 0c03: 1b36:000d (rev 01)
+ (dom0) lspci -nn -d 1b36:000d
00:04.0 USB controller [0c03]: Red Hat, Inc. QEMU XHCI Host Controller [1b36:000d] (rev 01)
```

## What starting the target did (unplanned, first attempt)

In the first attempt of this run, the cleanup after arm 1 used `qvm-pci detach`, which on 4.3 does not remove a persistent assignment, and the script's next step started the target qube. Starting it took the virtio console away from dom0: dom0's serial log shows `pciback 0000:00:06.0: xen_pciback: seizing device` at uptime 2200.42 s, and in the same second every SSH session over that device and the root login on `/dev/hvc1` closed (`logs/incident-com1-excerpt.txt`). The target's start then failed, but the device stayed bound to pciback; `xl pci-assignable-remove -r 00:06.0` failed with `failed to de-quarantine`, and dom0 only got the device back after `echo 1 > .../0000:00:06.0/remove; echo 1 > /sys/bus/pci/rescan` typed on dom0's VGA console. On real hardware the dom0 device at the qube's address differs from machine to machine (for example a PCIe root port, an audio or storage controller, or nothing). The user either gets an error, attaches a device they did not want to give to the qube, or loses a device dom0 needs, which is how qubes-issues#7711 (same section, a PCI-bridge case, closed) ended in a lockout.

## Fix

Patch `patch/0001-how-to-use-usb-devices-map-the-USB-qube-s-controller.patch` (qubes-doc branch `usb-controller-address`, commit `3229db7a`, author faycalbaklouti, unsigned), 13 insertions, 2 deletions: say that the address is the one inside the USB qube, and map it to dom0's address through the controller's vendor and device ID (`lspci -n -s <address>` in the USB qube, `lspci -n -d <vendor>:<device>` in dom0), falling back to the Qube Manager section when dom0 lists more than one controller with that ID. Arm 2 ran exactly these steps. The example IDs in the patch (`8086:1e31`, dom0 `00:14.0`) are illustrative; the lab's were `1b36:000d` and `00:04.0`.

Must keep working (checked): the page's main flow with the stick (`qvm-usb`, `qvm-usb attach`, use in the target, `qvm-usb detach`; `logs/37-usb-flow.log`), and `qvm-pci attach --persistent` with the correct dom0 address (arm 2, rc=0). `xl pci-list` does not give the mapping either: for `sys-usb` it prints nothing (`logs/32-usb-arms.log`), and for the stubdomain `sys-usb-dm` it lists dom0's `0000:00:04.0` at slot `00.0`, which doesn't match the `00:06.0` the qube sees (`logs/31-usb-bdf.log`).

## Evidence

- `poc/32-usb-arms.sh` and `logs/32-usb-arms.log`: the three arms, assignment only, target never started, assignments removed with `qvm-device pci unassign`.
- `logs/31-usb-bdf.log` and `logs/incident-com1-excerpt.txt`: the first attempt and dom0's serial log at the moment the device was seized.
- Evidence tier: live nested Qubes OS 4.3.2 run with real PCI passthrough through an emulated IOMMU. Not run on bare metal; the address mismatch is a property of HVM passthrough in Xen, so it also applies there, but which dom0 device sits at the qube's address is machine-specific.

## Duplicate check

qubes-issues#7711 ("Got locked out ... because method of finding usb controller address in documentation was wrong", closed) is the user report for this section; its case was the PCI-bridge path, which the page now covers, and it ran `readlink` in dom0. Nothing reports the HVM address mismatch: GitHub search `usb controller address sys-usb qvm-pci wrong device` found 6 unrelated issues; no open qubes-doc PR touches this section (#1782 changes the block-device and USB-troubleshooting pages). Tracker: no file mentions `readlink /sys/bus/usb`.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
