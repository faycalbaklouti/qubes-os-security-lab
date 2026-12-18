# Xen: a compromised qube can leave its PCI device without MSI-X for the next qube

Security grounds: an attacker with root in an HVM qube that holds a PCI device with both MSI and MSI-X can break MSI-X for the next qube that gets the device. The kernel of the qube sets the MSI enable bit of its own device while an MSI-X vector is mapped, and the stock device model passes this on to Xen. After the qube shuts down, Xen refuses every MSI-X mapping for the device, so the next qube gets no interrupts from it. This happened on the shipped Qubes OS 4.3.2 hypervisor with the default `sys-usb` as the first owner.

Qubes OS excludes denial of service from its threat model, so this gets no Qubes OS issue. Xen treats a guest that denies service to another domain as a security issue. Dom0 could still use the device. After dom0 handed it back to pciback, a qube got working MSI-X again.

No Xen release has a fix. See the [one observed recovery](#workaround).

| | |
|---|---|
| **Classification** | Folder `02`, LOW. Xen: `sec:low`, a guest denies service to the next owner of its device. Qubes OS: `bug:low`, a denial of service, which is below the QSB bar. |
| **Affected version** | Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41`, tested. Upstream `staging` at `217b999d4264` (15 December 2026) and the branches `stable-4.19` to `stable-4.22` have the same logic, by source reading. |
| **How it was proven** | Live on a Qubes OS 4.3.2 test system nested under KVM with emulated VT-d: attack runs on the shipped hypervisor, on a rebuild of the same source and on two test builds, and control runs on three of them. Bare metal wasn't tested. |
| **Verified fix** | None released. In a test build, refusing MSI while MSI-X entries are mapped kept the next qube working. |
| **Upstream** | Bug report without a patch, sent to the Xen security team on 17 December 2026. No reply yet. |

See the [proof][proof], the [earlier runs from a device model][wp] and the [audit notes][notes].

## Impact

Only the attacking qube's device is affected, and only if it supports both MSI and MSI-X.

| Hypervisor | Control (no MSI enable) | Attack (MSI enable in the first qube) |
|---|---|---|
| Shipped `xen-hypervisor-4.19.6-7.fc41` | next qube works | next qube: `err: 61` for every vector, no interrupts, USB tablet not seen |
| Test build with only the change below | next qube works | next qube works |
| Test build with that change and six others | next qube works | next qube works |
| Rebuild of the same source without changes | not run | next qube: no interrupts, USB tablet not seen |

Error 61 is `ENODATA`. The tested device, the emulated NEC xHCI of the outer host, has MSI and 16 MSI-X vectors.

## Am I affected?

In dom0:

```sh
rpm -q xen-hypervisor
qvm-pci
```

On Qubes OS 4.3.2, `xen-hypervisor-4.19.6-7.fc41.x86_64` is affected. `qvm-pci` lists devices and the qubes that hold them. Use the address from that list. For example, `dom0:00_14.0` in the list is `00:14.0` here:

```sh
sudo lspci -vv -s 00:14.0 | grep -E 'MSI:|MSI-X:'
```

Look for both `MSI:` and `MSI-X:`. The tested qubes were HVM, like the default `sys-usb` and `sys-net`. Check yours with `qvm-prefs <qube> virt_mode`.

## Workaround

No workaround prevents the bug. In one recovery after an attack, dom0 took the device and handed it back to pciback. `sys-usb` then started with the device and got MSI-X interrupts ([`logs/recovery-through-pciback.log`][recovery]). A host reboot should also reset the device, since Xen keeps this state only in memory.

## Verify the fix

When a fixed Xen package is released, `rpm -q xen-hypervisor` in dom0 shows whether it is installed. The reproducer in the [proof folder][proof] breaks the device for its next owner, so run it only on a test system.

## Fix state

The single-change build made `__pci_enable_msi()` return `-EBUSY` while MSI-X entries were mapped.

The [earlier runs][wp] showed a second effect of the same bug: Xen takes the MSI-X table page off its read-only list. With interrupt remapping on, MSIs from rewritten table entries still pass the source-ID check, so that effect gives no reach into other qubes.

## Technical details

| What happens | Code at `staging` `217b999d4264` |
|---|---|
| Xen counts the MSI-X users of a device: one reference that pciback takes when it binds the device, plus one per mapped MSI-X entry | `used_entries` in `xen/arch/x86/msi.c` |
| The stock device model forwards the MSI enable of the guest as a request for MSI, without checking for active MSI-X | QEMU `xen_pt_msgctrl_reg_write()` |
| `__pci_enable_msi()` turns MSI-X off for an entry that stays mapped, which drops the count once | `xen/arch/x86/msi.c`, lines 1014-1019 and 1082 |
| The teardown of that entry drops the count again | `unmap_domain_pirq()`, `xen/arch/x86/irq.c` line 2456 |
| At 0, the cleanup takes the table and PBA off the read-only list and forgets their addresses, while pciback still holds its reference | `xen/arch/x86/msi.c`, lines 1082-1105 |
| From then on, MSI-X setup returns `-ENODATA` for every request that doesn't come from the hardware domain while it owns the device | `msix_capability_init()`, lines 800-803 and 853-857 |

The `-ENODATA` return came with commit `beb54596cfda` (2020, first in 4.15). The cleanup is byte for byte the same on `staging` and on the stable branches from 4.19 to 4.22. None of the 80 Qubes OS patches of `xen-4.19.6-7` touches these two files.

## What was not tested

- Real hardware. The device was emulated, behind emulated VT-d.
- A device with a reset method. The tested device has none. So right after an attack, `sys-usb` itself couldn't start with the device again, because the mask-all bit was still set and the assignment returned `-EBUSY`. By source reading, the `-ENODATA` effect on the next qube doesn't depend on the device.
- A second MSI enable while the entry is still mapped. By source reading, it drops the count to 0 at once, and the recovery through pciback would then fail.
- Any effect beyond the lost interrupts.

[proof]: ../../proofs/xenproject__xen__msi-enable-breaks-msix-for-next-owner/README.md
[wp]: ../../proofs/xenproject__xen__msi-enable-breaks-msix-for-next-owner/write-protection-runs/README.md
[recovery]: ../../proofs/xenproject__xen__msi-enable-breaks-msix-for-next-owner/logs/recovery-through-pciback.log
[notes]: ../../docs/audits/exp-u39-2026-12-14.md

Models used: first found in an earlier audit (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2), verification of that finding by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, the effect on the next qube, the runs on the shipped hypervisor and the reproducer by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
