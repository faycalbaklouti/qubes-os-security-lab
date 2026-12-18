# Xen: after a forced PCI detach, the old guest can still mask the device's interrupts

Security grounds: an attacker with root in an HVM guest that owns an MSI-X device can keep control of the interrupt masks of that device after it moves to another domain. An administrator must run `xl pci-detach -f` on the running guest while it still has a vector bound. They must then reassign the device while the guest keeps running. The old guest can then read one mask bit per vector of the new owner and mask or unmask those vectors in hardware. On the shipped Qubes OS 4.3.2 hypervisor, the old guest (the default `sys-usb`) masked an interrupt of the dom0 USB controller, and dom0 missed a USB device until the guest unmasked it.

Qubes OS 4.3.2 doesn't reach this with its own tools. [`qvm-pci detach` leaves the device of a running HVM qube in place][livedetach], and a qube that shuts down leaves no stale entry. Qubes OS needs no action. The Xen Project counts a guest that acts on another domain as a security issue, so the bug goes to Xen.

| | |
|---|---|
| **Classification** | Folder `02`, LOW. Xen: `sec:low`, a guest acts on the interrupts of another domain after a forced detach by an administrator. Qubes OS: not reachable with the Qubes OS tools. |
| **Affected version** | Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41`, tested with `xl` by hand. Xen 4.22.0 and upstream `staging` at `e1b61f9f54f7` (14 December 2026) have the same code, by source reading. |
| **How it was proven** | Live on a Qubes OS 4.3.2 test system nested under KVM with emulated VT-d, with `sys-usb` as the old owner and dom0 as the new one, plus a negative control. Source builds reproduced it with two HVM guests. |
| **Verified fix** | None released. A prototype fix stopped the effect in a debug and a release build. |
| **Upstream** | Bug report without a patch, sent to the Xen security team on 17 December 2026. No reply yet. |

See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes].

## Impact

In the test, dom0 detected the USB tablet only after the old guest unmasked the interrupt. Nothing beyond the mask bits was shown.

| Run | Old owner at the forced detach | The old guest reads | After its mask write | dom0 sees the tablet |
|---|---|---|---|---|
| Stale entry | one vector bound | `entry0=0x0 entry1=0x1 entry2=0x1`, the dom0 state | dom0 IRQ 40 at `mask=1/ G/1` | only after the unmask |
| Negative control | MSI-X turned off by the guest | `entry0=0x1 entry1=0x1 entry2=0x1`, its own values | dom0 vector unchanged at `mask=1/  /0` | at once |

## Am I affected?

You are affected only if you run `xl pci-detach -f` yourself on a running HVM domain whose device still has MSI-X vectors bound. The domain must keep running during reassignment to dom0 or another domain. The Qubes OS tools never do this.

To see whether a device still carries vectors of an old owner, run this in dom0 after the detach and before you give the device away, with the address of your device:

```sh
sudo xl debug-key Q
sudo xl dmesg | grep '0000:00:11.0'
```

A line like `0000:00:11.0 - DomIO:8005 - node -1  - MSIs < 39 >` means that vectors of the old owner are still on the device. Without an `MSIs` list, as in `0000:00:11.0 - DomIO:8005 - node -1`, none are left.

## Workaround

Don't force a detach from a running HVM domain. Shut down the domain before reassigning the device. Source review shows that Xen removes all the domain's MSI-X table entries on shutdown.

## Verify

After a shutdown, the `xl debug-key Q` check above should show the device without an `MSIs` list. This wasn't tested live.

## Fix state

The prototype fix of the [source builds][src] drops the table entries of the old owner when a device is deassigned, and makes the table lookup check that the device still belongs to the domain. It leaves the vectors of the old owner on the device. With this fix, the second guest was unaffected in both debug and release builds.

If Qubes OS later adds a live detach for HVM qubes, that detach must not be forced while the device model still has vectors bound.

## Technical details

| What happens | Code, the same in Xen 4.19.6, 4.22.0 and `staging` |
|---|---|
| `deassign_device()` moves the device to the quarantine domain or to dom0. It leaves the MSI-X table entry of the old owner, and the MSI descriptors and pirqs of the old owner stay on the device | `xen/drivers/passthrough/pci.c`, lines 894-959 on `staging` |
| `msixtbl_find_entry()` matches only the guest address, and doesn't check that the device still belongs to the domain | `xen/arch/x86/hvm/vmsi.c`, lines 187-199 |
| With `-f`, libxl deassigns the device after the unplug timeout, even when the device model didn't unbind its vectors. On Qubes OS HVM qubes it does so at once, because libxl finds no PCI backend for them | `tools/libs/light/libxl_pci.c` |
| When a domain is destroyed, `msixtbl_pt_cleanup()` removes every table entry of the domain | called from `hvm_domain_destroy()` in `xen/arch/x86/hvm/hvm.c` |

## What was not tested

- Hot removal of the device. `pci_remove_device()` frees the device structure while the stale entry still points at it, which the source suggests is a use-after-free.
- Whether the leftover descriptor can redirect interrupts of the new owner.
- Real hardware. The device was emulated, behind emulated VT-d.

[proof]: ../../proofs/xenproject__xen__msix-stale-entry-after-forced-detach/README.md
[src]: ../../proofs/xenproject__xen__msix-stale-entry-after-forced-detach/source-build-runs/README.md
[notes]: ../../docs/audits/exp-u55-2026-12-15.md
[livedetach]: ../../proofs/QubesOS__qubes-core-admin__pci-live-detach/README.md

Models used: first found in an earlier audit (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2), runs on Xen built from source by Gemini 4 Neon, runs on the shipped hypervisor and the helper by Claude Opus 5.5, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
