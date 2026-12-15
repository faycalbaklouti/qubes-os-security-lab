# Xen: MSI enable during MSI-X use leaves the next guest without MSI-X

An HVM guest can leave its passed-through device without MSI-X for the next guest that gets it. The guest sets the MSI enable bit while an MSI-X vector is mapped. After the guest is shut down, Xen refuses every MSI-X mapping that the device model of the next guest asks for (`-ENODATA`), and the next guest gets no interrupts from the device.

Under Xen's own security rules this is a guest denying service to another domain. It needs nothing beyond the stock device model and a device with both MSI and MSI-X. dom0 as the next owner wasn't affected. The device worked for guests again after dom0 had handed it back to pciback, so the priority is low. The report to the Xen Project describes the bug, the reproducer and what a fix has to do, without a patch.

## Results

| Hypervisor | What it is | Control (no MSI enable) | Attack (MSI enable in the first guest) | Logs |
|---|---|---|---|---|
| shipped | the hypervisor of `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2, sha256 `03dbf51f24df...` | next guest works | next guest: `err: 61` for every vector, no interrupts, tablet not seen | `logs/shipped-build-*.log`, `logs/shipped-build-stock-stubdom-*.log` |
| 02 only | the same source with one change: `__pci_enable_msi()` returns `-EBUSY` while MSI-X entries are mapped; sha256 `c82f87228246...` | next guest works | next guest works | `logs/test-build-02-only-*.log` |
| all seven | the 02 change plus six test changes for other bugs; sha256 `5cc46915c939...` | next guest works | next guest works | `logs/test-build-all-seven-*.log` |
| reverted | the same source without any change, same compiler; sha256 `b026ff7dab26...` | not run | next guest: no interrupts, tablet not seen | `logs/reverted-build-*.log` |

Two more runs on the shipped package, after an attack:

- dom0 as the next owner: dom0 bound `xhci_hcd`, got MSI-X interrupts and saw the tablet (`logs/dom0-as-next-owner.log`). When dom0 took the device, pciback logged `MSI-X release failed (-16)`, which shows in the dom0 kernel log printed in `logs/recovery-through-pciback.log`.
- Recovery: after dom0 unbound its driver and handed the device back to pciback, `sys-usb` started with the device, got MSI-X interrupts and saw the tablet (`logs/recovery-through-pciback.log`).

## Why it happens

Xen counts the MSI-X users of a device: one reference that pciback takes when it binds the device, plus one per mapped MSI-X entry (`used_entries` in `xen/arch/x86/msi.c`). The MSI enable disables MSI-X for the mapped entry and drops the count, but the entry stays mapped. The teardown of the guest drops the count again for the same entry. So the count reaches 0 while pciback still holds its reference, and Xen forgets where the MSI-X table is. Only the prepare call of pciback, or dom0 while the device belongs to dom0, can set it up again. The device now belongs to the next guest, so the device model of that guest gets `-ENODATA`. By reading, a device model in dom0 would get it too. The report has the lines at staging `217b999d4264`.

## Setup

- Qubes OS 4.3.2 nested under KVM with emulated Intel VT-d and interrupt remapping. KSM was on in the outer host, which can change timing. Bare metal wasn't tested.
- Xen with the Qubes OS default options plus `console=vga,com1 com1=115200,8n1 noreboot`. All four hypervisors are release builds (`debug=n`) of Xen 4.19.6 with the 80 Qubes patches and the Qubes configuration. The three rebuilds used gcc 13.3.
- The run logs of the companion report on the MSI-X table race show this package with `rpm -V` clean and the same hash ([`run01-sys-usb.log`](../xenproject__xen__msix-desc-free-race/earlier-runs/logs/run01-sys-usb.log)). They also name the stub domain package, `xen-hvm-stubdom-linux-4.3.4-1.fc41`. Its source tag builds QEMU 9.0.2 ([`.qubesbuilder` at v4.3.4, line 11](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/blob/v4.3.4/.qubesbuilder#L11)).
- The first guest is the default `sys-usb` (HVM, two vCPUs). The next guest is a test qube called `next-owner` in the logs (HVM, two vCPUs). Both have their device model in a Linux stub domain. The device is the emulated NEC uPD720200 xHCI of the outer host (MSI and 16 MSI-X vectors). It has no reset method, so it is assigned with `no-strict-reset`.
- Stub domain images: the runs with `stock-stubdom` in the log name and the 02-only runs used the original images, which `scripts/restore-stubdom.sh` put back from the copies kept at setup. That script also runs `rpm -V`, but its output isn't in these logs. The other runs used images with an added test program for other bugs, which stayed idle in these runs.

## Reproduce

`scripts/run02c.sh <tag> control|attack` runs one sequence from the lab host. `scripts/run02d.sh` and `scripts/run02e.sh` are the dom0 and recovery checks. `poc/msix-stale.c` is the helper that maps one MSI-X vector in the first guest: build it with `gcc -O2 -Wall -Wextra -Werror -static -o msix-stale msix-stale.c`. The MSI enable is `setpci -s <BDF> 72.w=0001:0001`, then `72.w=0000:0001`, since the MSI capability of this xHCI is at 0x70.

## Code history

Checked by reading, in xen.git and in the Qubes OS patch queue:

- Commit `a66e3fc8aacb` from 2010 added the MSI-X disable in the MSI enable path. Its subject is `msi: Avoid uninitialized msi descriptors`.
- Commit `b5aadd4248d6` from 2010 added the count and the table protection. Its subject is `x86: protect MSI-X table and pending bit array from guest writes`. Both 2010 commits are first in 4.1.
- Commit `4245d331e0e7` from 2013, first in 4.3.0-rc1, added the call with which pciback takes its reference. Its subject is `x86/MSI: add mechanism to fully protect MSI-X table from PV guest accesses`.
- Commit `beb54596cfda` from 2020, first in 4.15.0-rc1, added the `-ENODATA` return. Its subject is `x86/MSI-X: restrict reading of table/PBA bases from BARs`. Its message says "This is part of XSA-337", and that the prepare call of pciback "counts as a 'pseudo' entry".
- The cleanup function is the same, byte for byte, in `staging` `217b999d4264` and in `stable-4.19` to `stable-4.22`. The MSI enable path and the MSI-X set-up differ between these branches only in changes that don't touch this logic. These are a dropped NULL check on `staging`, the reading of VF BARs and a cached capability offset.
- None of the 80 patches of the Qubes OS package `xen-4.19.6-7` touches the files involved, `msi.c` and `irq.c` under `xen/arch/x86/`.

## Must keep working

- Without the MSI enable, the next guest gets MSI-X interrupts and sees the tablet, on every hypervisor that ran the control.
- dom0 can still use the device.

## Not covered

- A device with a reset method. This one has none. So right after an attack, `sys-usb` couldn't start with it, because the MSI-X mask-all bit was still set and the assignment returned `-EBUSY`. A device that libxl can reset may behave differently there. The `-ENODATA` effect on the next guest doesn't depend on the device.
- A second MSI enable while the entry is still mapped: read in the source only. The count would drop to 0 at once and take the table protection away while the entry is still mapped, and the teardown would wrap the count. After that, rebinding the device to pciback wouldn't recover it either.

## Notes on the logs

- The lab's own paths are shortened to `<lab>`, and the test qube is called `next-owner`. The helper got a plain name for publication (`msix-stale`), and its output tags start with `MSIX_`. The binary hashes in the logs are those of the lab builds.
- The device model log of the next guest is a file that keeps its old lines. Each run prints its tail, so lines with an earlier time stamp come from earlier runs.
- `logs/lab-setup-errors.log` holds two first attempts that failed on a lab setup error (a duplicate device assignment), before the bug was reached.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.
