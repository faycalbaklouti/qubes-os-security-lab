# A passed-through MSI-X device can stay masked after guest teardown

An MSI-X device can stay masked after the HVM guest using it shuts down. In the affected runs, Xen refused to assign the passed-through device to another domain until the host rebooted.

## Affected code

Teardown and guest MSI-X table writes update the same device-wide `host_maskall` flag and MSI-X control register under different locks. An IRQ descriptor lock covers only one vector. Xen should serialize updates to both fields across all vectors so a temporary mask can't become the state another path restores.

The teardown path holds `pcidevs_lock()` and the write lock on `d->event_lock` when it disables MSI. It takes `desc->lock` afterward. The guest write path holds only `desc->lock`.

The source review traced the save and restore logic back to Xen 4.6.0. The same logic appears in the staging and 4.22 and 4.19 stable branch snapshots that the review checked. The tests ran only on the two release builds below.

| Source | Function | Xen 4.22.0 | Xen 4.19.6 |
| --- | --- | --- | --- |
| `xen/arch/x86/msi.c` | `__pci_disable_msix()` | 1120-1154 | 1139-1171 |
| `xen/arch/x86/msi.c` | `msi_set_mask_bit()` | 315-386 | 315-386 |
| `xen/arch/x86/irq.c` | `unmap_domain_pirq()` | 2458, 2473 | 2438, 2453 |
| `xen/arch/x86/hvm/vmsi.c` | `msixtbl_write()` | 474, 481 | 516, 523 |
| `xen/arch/x86/physdev.c` | `physdev_unmap_pirq()` | 159-163 | 155-159 |

## Recorded observations

The release tests ran under nested virtualization with an emulated PCI device passed through to an HVM guest.

| Unmodified build | Mask result | Device reassignment |
| --- | --- | --- |
| Xen 4.22.0 | MASKALL stuck on 4 of 5 boots | `-EBUSY` on all 4 affected boots |
| Xen 4.19.6 | MASKALL stuck on the one boot tested | `-EBUSY` |
| Xen 4.22.0, sequential control | MASKALL did not stick | Succeeded |

The stuck control register read back `0x4004`. The sequential control read back `0x0004`. A separate Xen 4.22.0 build with read-only diagnostics identified `__pci_disable_msix()` as the last writer of the stuck flag.

The tests showed loss of device availability, not a crash or memory corruption. They did not cover bare metal or the shipped Qubes OS packages. The source review also found a possible race between mask updates on different vectors of one device. That case and the proposed fix were not tested.

<details>
<summary>Model record</summary>

| Work | Models |
| --- | --- |
| Finding and test evidence | Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 |
| Source verification and fact sheet | Claude Opus 5.5 |
| Fact-sheet review and corrections | Gemini 4 Neon; GPT-6.3 Astra |
| Mail draft and review | GPT-6.2 Sol; Gemini 4 Neon reviewed the original draft |
| Mail revision and this page | GPT-6.2 Sol |

</details>

Written with AI assistance: Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, GPT-6.3 Astra, and GPT-6.2 Sol contributed as credited above, and no human checked it by hand.
