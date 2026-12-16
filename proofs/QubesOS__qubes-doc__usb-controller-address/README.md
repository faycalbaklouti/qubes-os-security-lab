# The USB controller address that the documentation finds belongs to another device in dom0

The section "Finding the right USB controller" of the USB devices page finds the controller's address inside the USB qube. When the USB qube runs in HVM mode, the default, dom0 knows the same controller under another address. So the page's `qvm-pci attach` command assigns whatever dom0 device has the address found inside the qube. In the test, `qvm-pci` accepted dom0's console device without warning. No security impact is claimed: no attacker is involved, but a reader can take a device away from dom0.

## What the page says

The page runs `readlink /sys/bus/usb/devices/usb3` in a terminal of the USB qube. It then takes the address from the printed path and passes it to `qvm-pci attach --persistent` ([section at qubes-doc `43dfee9c`](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/how-to-guides/how-to-use-usb-devices.rst#L119-L168)).

## Result

The lab's xHCI controller with a USB stick sat at `00:04.0` in dom0 and was attached to `sys-usb`. Inside `sys-usb` the same controller is `00:06.0`. Each arm assigned the device without starting the target, then removed the assignment with `qvm-device pci unassign`.

| Arm | Address the method gives | `qvm-pci attach --persistent` | dom0 device at that address |
|---|---|---|---|
| 1: the page as written | `00:06.0` | exit code 0 | virtio console `[1af4:1003]` |
| 2: the changed steps of the patch | `00:04.0` | exit code 0 | the xHCI controller `[1b36:000d]` |
| 3: the page as written again | `00:06.0` | exit code 0 | virtio console `[1af4:1003]` |

From [32-usb-arms.log](32-usb-arms.log):

```text
##### ARM 1: page as written
USB stick on bus 3; readlink /sys/bus/usb/devices/usb3 -> ../../../devices/pci0000:00/0000:00:06.0/usb3
page: text between /pci0000:00/0000: and /usb3 -> 00:06.0
+ qvm-pci attach --persistent test-usbtarget dom0:00_06.0
rc=0
that dom0 address is:
00:06.0 Communication controller [0780]: Red Hat, Inc. Virtio console [1af4:1003]
##### ARM 2: patched page (map the qube's address to dom0 by vendor:device ID)
+ (USB qube) lspci -n -s 00:06.0
00:06.0 0c03: 1b36:000d (rev 01)
+ (dom0) lspci -nn -d 1b36:000d
00:04.0 USB controller [0c03]: Red Hat, Inc. QEMU XHCI Host Controller [1b36:000d] (rev 01)
matches in dom0: 1
```

`xl pci-list` doesn't give the mapping either. For the USB qube it prints nothing, and for its stubdomain it lists the dom0 address of the controller at slot `00.0` ([31-usb-bdf.log](31-usb-bdf.log)).

## What a start of the target did

The first run cleaned up with `qvm-pci detach`, which leaves persistent assignments in place on Qubes OS 4.3, and then started the target qube. The start took the console device away from dom0. dom0's serial log shows `pciback 0000:00:06.0: xen_pciback: seizing device` at 2200.42 s of uptime. Within a second, every SSH session over that device and the root login on its console closed ([incident-com1-excerpt.txt](incident-com1-excerpt.txt)). According to the finder's notes, the target then failed to start, and the device stayed with pciback. dom0 got it back only after a PCI remove and rescan, typed on its VGA console. No published log shows these steps, because the screenshots of that console show lab names. The arms above were then run without starting the target.

On real hardware, the address may identify another dom0 device or none, depending on the machine.

## The patch

[0001-how-to-use-usb-devices-map-the-USB-qube-s-controller.patch](0001-how-to-use-usb-devices-map-the-USB-qube-s-controller.patch) updates the section. It says that the address is the one inside the USB qube. Then it maps that address to the one in dom0, through the vendor and device ID of the controller: `lspci -n -s <address>` in the USB qube, then `lspci -n -d <vendor>:<device>` in dom0. If dom0 lists more than one controller with that ID, it points to the Qube Manager method of the same page. Arm 2 ran these steps.

The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)). It stayed in the tracker because the documentation error has no security impact.

The main flow of the page still works: the stick was listed, attached, visible in the target and gone after detach ([37-usb-flow.log](37-usb-flow.log)).

## Setup

A private Qubes OS 4.3.2 system in a KVM virtual machine with an emulated VT-d IOMMU, so that PCI passthrough works. dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, Xen 4.19.6-7. The packages were `qubes-core-dom0` 4.3.53 and `qubes-core-admin-client` 4.3.36. `sys-usb` ran in HVM mode with a QEMU xHCI controller and an emulated USB stick (`46f4:0001`). KSM was on at the host, and nothing here depends on timing or memory. Whether dom0 had every update from `security-testing` was not checked.

## Not tested

- Real hardware, and a USB qube in PVH mode.
- A PCI bridge between the controller and the root bus. The page covers that case separately.
- Two controllers with the same vendor and device ID, the case for which the patch points to the Qube Manager.
- The verifier confirmed the logs against the page. Its look at another lab is not used here, because the USB qube there had only the emulated controller of QEMU, not a passed-through one ([source-and-repo-checks-excerpt.log](../QubesOS__qubes-doc__recipe-verification-runs/source-and-repo-checks-excerpt.log)).

## Files

- [31-usb-bdf.sh](31-usb-bdf.sh), [31-usb-bdf.log](31-usb-bdf.log): the first attempt, with the `xl pci-list` output.
- [incident-com1-excerpt.txt](incident-com1-excerpt.txt): dom0's serial log around the moment the device was taken.
- [32-usb-arms.sh](32-usb-arms.sh), [32-usb-arms.log](32-usb-arms.log): the three arms.
- [37-usb-flow.sh](37-usb-flow.sh), [37-usb-flow.log](37-usb-flow.log): the main flow of the page.

The scripts change dom0. Run them only on a scratch installation. Test qube names and work paths were replaced with neutral ones, such as `test-...` and `<workdir>`. Nothing else was changed.

Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
