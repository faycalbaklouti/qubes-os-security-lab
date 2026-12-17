# Xen: old owner keeps access to MSI-X mask bits after a forced PCI detach

An HVM guest can read and set the MSI-X mask bits of its former device after a forced PCI detach, even once the device belongs to another domain. The guest needs one of its MSI-X vectors to be still bound at the detach (`xl pci-detach -f`). With dom0 as the new owner, the old guest masked the interrupt that dom0 used for the device. dom0 then got no interrupts from the device and didn't see a USB tablet until the old guest unmasked the interrupt.

Under Xen's own security rules this is a guest acting on another domain: it masks the interrupts of that domain from the device and reads part of its interrupt state. The attack needs an administrator to force the detach while a vector is still bound. The Qubes OS workflows checked here don't do that, so the priority is low. The report to the Xen Project describes the bug, the reproducer and what a fix has to do, without a patch.

## Results

| Hypervisor | What it is | Result | Log |
|---|---|---|---|
| shipped | the hypervisor of `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2, sha256 `03dbf51f24df...` | the old guest reads dom0's mask bits (`entry0=0x0 entry1=0x1 entry2=0x1`) and masks the interrupt that dom0 uses (`mask=1/  /0` to `mask=1/ G/1`); the tablet isn't seen until the guest unmasks | `logs/shipped-build.log` |
| 09 only | the same source with one change: `deassign_device()` unbinds and unmaps the MSI pirqs of the old owner for the device, which also drops its table entry; sha256 `b78c3b546b7f...` | the old guest reads all three entries as masked (`0x1 0x1 0x1`), dom0's interrupt stays `mask=1/  /0`, and the tablet is seen | `logs/test-build-09-only.log` |
| all seven | the 09 change plus six test changes for other bugs; sha256 `5cc46915c939...` | as with 09 only | `logs/test-build-all-seven.log` |
| reverted | the same source without any change, same compiler; sha256 `b026ff7dab26...` | the masking again; the tablet isn't seen while masked | `logs/reverted-build.log` |

An earlier verification in a separate lab used the same shipped package and the same helper. Its log shows the package with `rpm -V` clean (`RPM_V_XEN_HYPERVISOR_CLEAN`). That verification also ran a negative control, where the guest disabled MSI-X itself before the forced detach. Then the mask state in dom0 didn't change, and dom0 saw the tablet. Its logs are in `earlier-runs/logs/`.

## Setup

- Qubes OS 4.3.2 nested under KVM with emulated Intel VT-d and interrupt remapping. KSM was on in the outer host, which can change timing. I didn't test bare metal.
- Xen with the Qubes OS default options plus `console=vga,com1 com1=115200,8n1 noreboot`. All four hypervisors are release builds (`debug=n`) of Xen 4.19.6 with the 80 Qubes patches and the Qubes configuration. The three rebuilds used gcc 13.3.
- The old owner is the default `sys-usb` (HVM, two vCPUs). Its device model runs in a Linux stub domain from the package `xen-hvm-stubdom-linux-4.3.4-1.fc41`, named in `earlier-runs/logs/run02-stale-entry.log`. Tag `v4.3.4` of QubesOS/qubes-vmm-xen-stubdom-linux builds QEMU 9.0.2 ([`.qubesbuilder`, line 11](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/blob/v4.3.4/.qubesbuilder#L11)).
- The new owner is dom0. The device is the emulated NEC uPD720200 xHCI of the outer host, with 16 MSI-X vectors.

## Reproduce

`scripts/run09.sh` runs the whole sequence from the lab host. `scripts/qmp_cmd.py` plugs the USB tablet in through the QMP socket of the outer host. The helper is `poc/msix-stale.c`: build it with `gcc -O2 -Wall -Wextra -Werror -static -o msix-stale msix-stale.c` and copy it into the old guest. The steps are the five in the report. Bind one vector in the guest, force the detach and give the device to dom0. Then read and set the mask bits through the old table address, and plug in a tablet after each step.

## Code history

Checked by reading, in xen.git and in the Qubes OS patch queue:

- Commit `34097f0d3080` from 2009 added the table lookup with its match on the guest address only, first in 3.4.0-rc1 by `git tag --contains`. Its subject is `hvm: passthrough MSI-X mask bit acceleration`.
- The table lookup, the descriptor walk and the deassignment are the same, byte for byte, in `staging` `217b999d4264` and in `stable-4.19` to `stable-4.22`.
- None of the 80 patches of the Qubes OS package `xen-4.19.6-7` touches the files involved, `arch/x86/hvm/vmsi.c` and `drivers/passthrough/pci.c` under `xen/`.

## Must keep working

- dom0 sees a USB tablet on the controller before the stale write, on all four hypervisors (`TABLET_SEEN_BASELINE=yes`).
- After the test, the device goes back to a restarted `sys-usb`. On all four hypervisors the qube starts and binds its USB driver (step 9 of the script).

## Not covered

- A guest as the new owner: I tried only dom0.
- A guest with its device model in dom0. By reading libxl, `xl pci-detach -f` then asks that device model to unplug the device from the guest and goes on after the QMP timeout. So a vector stays bound only if the guest doesn't finish the unplug in time. For a guest with a stub domain, as tested here, libxl finds no PCI backend entry for the guest itself and goes straight to the deassignment.
- A device that libxl can reset. libxl couldn't reset this one ("The kernel doesn't support reset from sysfs"), and the detach still went through. The stale entry is state in Xen, not in the device.
- `pci_remove_device()` with a stale table entry left behind: read in the source only.

## Notes on the logs

- I shortened the lab's own paths to `<lab>`. The helper got a plain name for publication (`msix-stale`), and its output tags start with `MSIX_`. The binary hashes in the logs are those of the lab builds.
- `xl debug-key Q` lists the MSI IRQs of each device. `xl debug-key i` shows which domain each IRQ is bound to. `xl debug-key M` shows the mask state of each MSI-X entry.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.
Written with AI assistance.
