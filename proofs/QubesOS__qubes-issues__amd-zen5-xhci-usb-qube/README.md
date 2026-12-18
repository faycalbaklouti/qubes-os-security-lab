# USB qube with an AMD Zen 5 xHCI controller: host resets when the controller comes from dom0's driver

On a bare-metal AMD Ryzen 7 9700X server with Qubes OS 4.3.2, the host reset itself twice while an HVM USB qube was being started with the CPU's USB 3.1 controller. Both times dom0's own USB driver had been using that controller earlier in the same boot. In a boot where dom0 never drove the controller, the same qube started normally. Its driver found the USB hubs of the board and used MSI-X. The BMC's virtual USB devices weren't present, so no USB device could go through `qvm-usb`.

This looks like the open [QubesOS/qubes-issues#8322](https://github.com/QubesOS/qubes-issues/issues/8322), hardware resets when sys-usb starts with a CPU USB controller on Ryzen 7000 desktops. Qubes OS hides USB controllers from dom0 at boot when it creates sys-usb (`rd.qubes.hide_all_usb`, set by the `qvm.hide-usb-from-dom0` salt state). With the USB keyboard option, the `qvm.usb-keyboard` state replaces that option by `usbcore.authorized_default=0`. Then dom0's driver runs the controllers until sys-usb takes them at its start, which is the case that reset this host. A host reset alone is a denial of service, which the Qubes OS threat model excludes from security issues.

## What ran

The controller is the USB 3.1 function at `08:00.3`, which carries the two Genesys Logic hubs of the board and can only be reset through its power state. The USB qube is a throwaway HVM qube from `fedora-44-xfce` with 2 vCPUs, 600 MiB and the `no-strict-reset` option, named usb-qube in the logs. Each stage of the second attempt wrote a marker to disk with `fsync`. A background loop saved the Xen and dom0 kernel logs every second, and the BMC watchdog was armed in case the host hung.

| Attempt | Boot | dom0's driver had the controller | Result |
|---|---|---|---|
| first USB qube start | `f8bc13c0` | yes | the host reset after the qube was created, before the check's own log reached the disk |
| stage 1: dom0 hands the controller to pciback | `269868f4` | yes | passed |
| stage 2: reset of the controller through sysfs | `269868f4` | yes | passed |
| stage 3: Xen assigns it to a PV test domain that never enables it | `269868f4` | yes | passed: created, destroyed, 5 s more |
| stage 4: USB qube start | `269868f4` | yes | the host reset about one second after the start |
| USB qube start in a boot with dom0's xHCI driver blocked | `91e190b2` | no | started in 8 s; the qube's driver enumerated both hubs over MSI-X; `qvm-usb list` ran; clean shutdown |

The last logs saved before the second reset end with pciback assigning the controller to the new domain and dom0 registering its interrupt line:

```text
[   67.537761] pciback 0000:08:00.3: resetting
[   67.561172] pciback 0000:08:00.3: reset done
[   67.564525] pciback 0000:08:00.3: xen_pciback: vpci: assign to virtual slot 0
[   67.564606] pciback 0000:08:00.3: registering for 3
[   67.668510] xen: registering gsi 41 triggering 0 polarity 1
[   67.668522] Already setup the GSI :41
```

Neither the Xen log nor the dom0 log has a message after that, and neither did the logs of the first reset. The BMC event log has only its clock-sync entries at each power-on self-test. So the cause isn't visible from here. The serial console of this server can't be read from the lab.

<details><summary>The USB qube in the boot where dom0 never drove the controller</summary>

```text
00:06.0 USB controller [0c03]: Advanced Micro Devices, Inc. [AMD] Raphael/Granite Ridge USB 3.1 xHCI [1022:15b6]
	Kernel driver in use: xhci_hcd
Bus 002 Device 002: ID 05e3:0610 Genesys Logic, Inc. Hub
Bus 003 Device 002: ID 05e3:0620 Genesys Logic, Inc. GL3523 Hub
 69:          0         92 PCI-MSIX-0000:00:06.0   0-edge      xhci_hcd
qubes-usb-proxy-4.3.6-1.fc44.noarch
```

Full log: [logs/hidden-20261217T233518Z.log](logs/hidden-20261217T233518Z.log)
</details>

## The BMC's virtual USB devices

The board's BMC can present a virtual keyboard, mouse and disk over USB, which would have been a test device for `qvm-usb`. None was present on any of the three USB controllers during this work, and every root port reports `hotplug`. The BMC connects those devices only while a remote console or virtual media session is open, and that needs the hosting account. The state is in [logs/usb-and-bmc-state.txt](logs/usb-and-bmc-state.txt).

## Setup

| Part | Details |
|---|---|
| Host | a rented bare-metal server with an AMD Ryzen 7 9700X (Zen 5) on an MSI S3991 board, BIOS ES399AOC.A18 of 19 November 2026, AMD-Vi on |
| Software | Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-9.fc41`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`, `xen-hvm-stubdom-linux-4.3.4-1` |
| USB controllers | `08:00.3` USB 3.1 with the two hubs, `08:00.4` USB 3.1 without devices, `09:00.0` USB 2.0 without devices |
| Blocked driver | a one-time boot with `rd.driver.blacklist=xhci_pci modprobe.blacklist=xhci_pci` on the dom0 kernel line. This lab image leaves the Qubes pciback hook out of its initramfs, so `rd.qubes.hide_all_usb` wouldn't have worked |

## Not tested

- The other two controllers, and any USB device through `qvm-usb`.
- A real sys-usb created by Qubes OS on this board, with `rd.qubes.hide_all_usb`.
- The firmware settings mentioned in #8322, such as "XHCI Hand-off". The firmware of this server wasn't changed.
- A second start of the USB qube in the boot where dom0 never drove the controller, after the qube's own driver had used it.
- Other boards and other AMD generations.

## Independent check

The 18 December 2026 check confirmed the reliability verdict with two corrections. First, the verdict rests on a host reset being a denial of service. The first write-up rested it on only dom0 being able to move a controller, which doesn't cover the untested second start listed above. Second, the stage log and the evidence of the second reset keep the audit records of the lab's SSH sessions, with addresses and key fingerprints replaced. The first write-up said they were removed.

## Files

- [logs/](logs/): the stage markers of each attempt, the log of the working start, the evidence saved after each reset, and the USB and BMC state.
- [scripts/](scripts/): the scripts of each attempt and of the one-time boot.
- [host-changes.txt](host-changes.txt): every change made to the host for this work, with the boot_id of each boot.

The test qubes and lab paths had other names on the host. The logs show role names and `<lab>` instead, and placeholders for public IP addresses and SSH key fingerprints.

Models used: the tests, the scripts and this text by Claude Opus 5.5, the independent check by Gemini 4 Neon, and the fixes after that check by Claude Opus 5.5.

Written with AI assistance: Claude Opus 5.5 ran the tests on the host and wrote this page, and the results are in the logs of this folder.
