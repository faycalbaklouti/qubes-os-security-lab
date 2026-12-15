# Xen: after a forced PCI detach, the old guest can still mask the device's interrupts

A PCI device can be force-detached from a running HVM guest and then handed to another domain. The old guest keeps access to the MSI-X mask bits of that device. Through its old MSI-X table address it can read the mask state of each vector of the new owner, and it can mask or unmask those interrupts in hardware. In the test below the new owner was dom0. While the old guest held the interrupt of the dom0 USB controller masked, dom0 didn't notice a USB device being plugged in.

## Security grounds

The attacker is the kernel of an HVM guest that owns a passed-through MSI-X device. It refuses the hot-unplug request, so an administrator removes the device with `xl pci-detach -f` while the guest keeps running, and then gives the device to another domain. The guest controls only its own accesses to the MSI-X table address it used before.

The boundary is guest to the next owner of the device: dom0 in this test (an earlier run in this audit showed the same with a second HVM guest). The effect is on the integrity of the interrupt delivery of the new owner, which the old guest can stop and restart at will. It can also read one mask bit per vector.

The precondition is narrow. The device must be force-detached while the device model of the old guest still has at least one vector bound. Then the device must go to another domain while the old guest still runs. Qubes OS 4.3.2 doesn't reach this with its own tools: `qvm-pci detach` on a running HVM qube leaves the device where it is. With upstream `xl` it is a normal workflow, and the manual describes `-f` as removing the device "even without guest domain's collaboration".

## What was shown

I used the shipped `xen-hypervisor-4.19.6-7.fc41` in a Qubes OS 4.3.2 test system, nested under KVM with emulated Intel VT-d. The old owner was the real `sys-usb` (domain 1), and the device was the NEC xHCI that Qubes had given it.

| Step | Xen's view of the device (`xl debug-key Q`, `M`, `i`) or the observed effect |
|---|---|
| `sys-usb` binds one vector (entry 15) | `0000:00:11.0 - d1 - MSIs < 39 >`, IRQ 39 bound to `d1: 55` |
| `xl pci-detach -f sys-usb 0000:00:11.0`, `sys-usb` keeps running | `0000:00:11.0 - DomIO:8005 - MSIs < 39 >`: the vector of the old owner is still on the device |
| dom0 takes the device and binds `xhci_hcd` | `0000:00:11.0 - d0 - MSIs < 39 40 41 48 ... 54 >`; the live dom0 vector is IRQ 40, `mask=1/  /0` |
| `sys-usb` reads entries 0-2 at its old table address | `entry0=0x0 entry1=0x1 entry2=0x1`, which is the dom0 mask state |
| `sys-usb` writes mask=1 to entries 0-2 | IRQ 40 becomes `mask=1/ G/1`: masked in hardware |
| A USB tablet is plugged into the controller | dom0 logs nothing for 10 seconds, and its xHCI interrupt count stays at 41 |
| `sys-usb` writes mask=0 to entries 0-2 | the count goes to 79 and dom0 logs `usb 1-2: Product: QEMU USB Tablet` |

A plug before the masking (`usb 1-1: Product: QEMU USB Tablet`) shows that the controller worked normally in dom0.

I also ran a negative control on the same system. This time `sys-usb` disabled MSI-X itself before the forced detach, so no vector stayed bound and no MSI was left on the device (`0000:00:11.0 - DomIO:8005 -`). After dom0 took the device, the old guest read only the values of its own device model: `entry0=0x1 entry1=0x1 entry2=0x1`. Its mask write left the dom0 vector at `mask=1/  /0`, and dom0 saw the tablet at once (`usb 1-3: Product: QEMU USB Tablet`). So the access needs a vector that was still bound when the device was deassigned.

## Where the bug is

Both functions are the same in Xen 4.19.6, 4.22.0 and current `staging` (`e1b61f9f54f7`, 14 Dec 2026).

`deassign_device()` at `xen/drivers/passthrough/pci.c:894-959` moves the device to the quarantine domain or dom0. It leaves the MSI-X state of the old owner alone. The MSI-X table entry of the old owner, which points at the device, stays on its list. The MSI descriptors and pirqs of the old owner stay on the device (`MSIs < 39 >` above).

`msixtbl_find_entry()` at `xen/arch/x86/hvm/vmsi.c:187-199` matches only the guest address. It never checks that the device of the entry still belongs to the domain. So the descriptor lookup finds the descriptors of the new owner. Reads return their mask bit, and writes reach `guest_mask_msi_irq()` for them.

With upstream `xl`, `-f` reaches this state whenever the device model doesn't finish the unplug in time. The code for that is in `tools/libs/light/libxl_pci.c`. On Qubes OS 4.3.2, `xl pci-detach -f` on an HVM qube skips the unplug request entirely, because libxl finds no PCI backend for the HVM domain and goes straight to the forced path.

## What a fix has to do

When a device leaves a domain, Xen has to drop the MSI-X table entry of that domain for the device. Xen also shouldn't leave the vectors of the old owner mapped on a device that the domain no longer owns. It could refuse the deassignment while vectors are bound, or tear them down. The table lookups of the MMIO handlers also need to check that the device still belongs to the domain that accesses the table.

## Not tested

- What happens when the device is also hot-removed. `pci_remove_device()` frees the device structure while the stale entry still points at it. The source suggests a use-after-free, but I didn't run it.
- Whether the leftover descriptor of the old owner can redirect interrupts of the new owner when both use the same entry number.
- Real hardware. Only the emulated xHCI behind emulated VT-d was used.

## How to reproduce

In the old owner, as root, with `poc/u55v-stale.c` built as `gcc -O2 -Wall -Wextra -Werror -static -o u55v-stale u55v-stale.c`:

```
echo 0000:00:06.0 > /sys/bus/pci/drivers/xhci_hcd/unbind
./u55v-stale setup 0000:00:06.0 15
```

In dom0:

```
xl pci-detach -f sys-usb 0000:00:11.0
xl pci-assignable-remove 0000:00:11.0
echo 0000:00:11.0 > /sys/bus/pci/drivers/xhci_hcd/bind
```

In the old owner again, with `xl debug-key M` and `xl dmesg` in dom0 after each step:

```
./u55v-stale read  0000:00:06.0 0 0x3000 0 3
./u55v-stale write 0000:00:06.0 0 0x3000 0 3 1
./u55v-stale write 0000:00:06.0 0 0x3000 0 3 0
```

`scripts/run_02.sh` is the exact script of the run above. `scripts/run_03.sh` is the negative control. Both also plug the USB tablet through the QMP socket of the outer QEMU.

## Files

- `logs/run02-stale-entry.log`: the run above, with versions and the full debug-key output.
- `logs/run03-negative-control.log`: the negative control.
- `poc/u55v-stale.c`: the helper. The binary that ran has sha256 `577dd62f8d7e36a7ee7fae7c7fd99a0a73fb14fc46d5033107d06148179bd509`.
- `scripts/`: the run scripts and the QMP helper.

Models used: finding by Gemini 4 Neon, verification and reproduction by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
