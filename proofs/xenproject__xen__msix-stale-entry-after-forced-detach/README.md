# Xen: after a forced PCI detach, the old guest can still mask the device's interrupts

An HVM guest whose MSI-X device is taken away by a forced detach keeps access to the interrupt masks of that device. After `xl pci-detach -f`, Xen leaves the MSI-X table entry of the guest in place. So when the device goes to another domain, the old guest can read the mask bit of each vector of the new owner and set or clear it in hardware. While the old guest held the interrupt of the dom0 USB controller masked, dom0 didn't see a USB tablet being plugged in.

Under the security rules of the Xen Project this is a guest acting on the interrupts of another domain. It needs an administrator who force-detaches the device while the old guest still has a vector bound. The administrator must then give the device away while that guest keeps running. Qubes OS 4.3.2 doesn't do this with its own tools, because [`qvm-pci detach` leaves the device of a running HVM qube in place][livedetach]. Only the effect on interrupt delivery and the read of one mask bit per vector were shown.

## Results

The default `sys-usb` initially owned the USB controller. The table shows `xl debug-key Q` output and dom0 observations from `logs/run02-stale-entry.log`.

| Step | Xen's view of the device, or what dom0 saw |
|---|---|
| `sys-usb` binds one vector (entry 15) | `0000:00:11.0 - d1 - ... MSIs < 39 >`, and IRQ 39 is bound to `d1: 55` |
| `xl pci-detach -f sys-usb 0000:00:11.0`, while `sys-usb` keeps running | `0000:00:11.0 - DomIO:8005 - ... MSIs < 39 >` |
| dom0 takes the device and binds `xhci_hcd` | `MSIs < 39 40 41 48 ... 54 >`. IRQ 39 still belongs to `d1: 55`, and the live dom0 vector is IRQ 40 with `mask=1/  /0` |
| `sys-usb` reads entries 0-2 at its old table address | `entry0=0x0 entry1=0x1 entry2=0x1`, the mask state of the dom0 vectors |
| `sys-usb` writes mask=1 to entries 0-2 | IRQ 40 becomes `mask=1/ G/1`, masked in hardware |
| A USB tablet is plugged in | dom0 logs nothing for 10 seconds, and its xHCI interrupt count stays at 41 |
| `sys-usb` writes mask=0 to entries 0-2 | the count goes to 79, and dom0 logs `usb 1-2: Product: QEMU USB Tablet` |

Before masking, dom0 detected the tablet normally (`usb 1-1: Product: QEMU USB Tablet`).

In the negative control, `logs/run03-negative-control.log`, `sys-usb` turned MSI-X off itself before the forced detach. No vector stayed on the device (`0000:00:11.0 - DomIO:8005 -`). After dom0 took the device, the old guest read only the values of its own device model (`entry0=0x1 entry1=0x1 entry2=0x1`). Its write left the dom0 vector at `mask=1/  /0`, and dom0 saw the tablet at once (`usb 1-3`). So the access needs a vector that is still bound when the device is deassigned.

The [first-pass source builds](source-build-runs/README.md) reproduced the effect with a second HVM guest as the new owner. A prototype fix stopped it.

## Setup

- Qubes OS 4.3.2 nested under KVM, with emulated Intel VT-d and interrupt remapping (`scripts/start-lab.sh`). KSM was on in the outer host. No result here depends on timing, and bare metal wasn't tested.
- The shipped hypervisor of `xen-hypervisor-4.19.6-7.fc41`. Its files matched the package, as `RPM_V_XEN_HYPERVISOR_CLEAN` in the log shows. Xen ran with the Qubes OS default options plus `console=vga,com1 com1=115200,8n1 noreboot`.
- The default `sys-usb` had an emulated NEC xHCI controller with 16 vectors. It ran as an HVM qube with its device model in a stub domain.
- The tablet was plugged in and removed through the QMP socket of the outer QEMU (`scripts/qmp_cmd.py`).

## Reproduce

Build the helper with `gcc -O2 -Wall -Wextra -Werror -static -o msix-stale poc/msix-stale.c`. In the old owner, as root:

```sh
echo 0000:00:06.0 > /sys/bus/pci/drivers/xhci_hcd/unbind
./msix-stale setup 0000:00:06.0 15
```

In dom0:

```sh
xl pci-detach -f sys-usb 0000:00:11.0
xl pci-assignable-remove 0000:00:11.0
echo 0000:00:11.0 > /sys/bus/pci/drivers/xhci_hcd/bind
```

In the old owner again, with `xl debug-key M` and `xl dmesg` in dom0 after each step:

```sh
./msix-stale read  0000:00:06.0 0 0x3000 0 3
./msix-stale write 0000:00:06.0 0 0x3000 0 3 1
./msix-stale write 0000:00:06.0 0 0x3000 0 3 0
```

The controller is `0000:00:06.0` inside the qube and `0000:00:11.0` in dom0. `scripts/run_02.sh` is the exact script of the run, and `scripts/run_03.sh` is the negative control. `scripts/d0` runs a command in the dom0 of the test system.

## Where the bug is

Source review found both functions identical in Xen 4.19.6, 4.22.0 and `staging` at `e1b61f9f54f7` (14 December 2026).

`deassign_device()` moves the device to the quarantine domain or to dom0 (`xen/drivers/passthrough/pci.c`, lines 894-959 on the staging branch). It leaves the MSI-X table entry of the old owner, which points at the device, on the list of that owner. It also leaves the MSI descriptors and pirqs of the old owner on the device (`MSIs < 39 >` above).

`msixtbl_find_entry()` in `xen/arch/x86/hvm/vmsi.c` (lines 187-199) matches only the guest address. It never checks that the device still belongs to the domain. So the lookup for the old owner finds the descriptors of the new owner: reads return their mask bit, and writes reach the mask in hardware.

With upstream `xl`, `-f` reaches this state when the device model doesn't finish the unplug in time. On Qubes OS 4.3.2, `xl pci-detach -f` on an HVM qube goes straight to the forced path, because libxl finds no PCI backend for the HVM domain.

A fix has to drop the table entry of the old owner when the device leaves the domain. The table lookups need to check that the device still belongs to the domain that accesses the table. Xen also shouldn't leave the vectors of the old owner on the device. It could refuse the deassignment while vectors are bound, or tear them down.

## Not tested

- Hot removal of the device. `pci_remove_device()` frees the device structure while the stale entry still points at it. The source suggests a use-after-free.
- Whether the leftover descriptor of the old owner can redirect interrupts of the new owner when both use the same entry number.
- Real hardware. Only the emulated xHCI behind emulated VT-d was used.

## Notes on the logs

- Lab paths appear as `<lab>`. The helper got a plain name for publication (`msix-stale`), and its output tags start with `MSIX_`. The binary that ran has sha256 `577dd62f8d7e36a7ee7fae7c7fd99a0a73fb14fc46d5033107d06148179bd509`, from the lab build before the rename.
- The logs include full Xen debug output for keys Q, M and i at each step.

[livedetach]: ../QubesOS__qubes-core-admin__pci-live-detach/README.md

Models used: first found in an earlier audit (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2), runs on Xen built from source by Gemini 4 Neon, runs on the shipped hypervisor and the helper by Claude Opus 5.5, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
