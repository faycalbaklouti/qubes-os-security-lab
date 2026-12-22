# FACTS-V-016-02: a passthrough guest can leave its device masked for the next owner through an MSI-X disable race

Approved by XEN-WAVE-TRIAGE-B4-20261221 (Claude Opus 5.5), 21 Dec 2026. Writers use only the facts on this sheet. Each fact is checked against the code or the lab verdict lines named next to it. The names under "Internal notes" never go into a mail or an issue.

Route: one bug report to security@xenproject.org, with the fix described in words, no patch and no exploit code. Under Xen's policy a guest that denies service to another domain is a security issue. Remind the team in the first lines that the report is public from the start and that no embargo applies.

No QubesOS/qubes-issues issue: the effect is a denial of service, which the Qubes threat model excludes, and the user's 21 Dec rule keeps DoS-only items off qubes-issues. This matches how our advisory 87 (the MSI enable path to the same symptom) was handled.

## Summary

When a guest's MSI-X vector is unmapped, `__pci_disable_msix()` reads, changes and writes back the device's `host_maskall` flag and its MSI-X control register without the lock that guest MSI-X table writes take. If the guest writes a vector mask bit on another vCPU at that moment, the flag can end up stuck at 1. Xen then forces MASKALL on the device and refuses to assign it to another domain until the host reboots.

## The code

| What | r44 (Xen 4.22.0 + qubes-vmm-xen main 9b0525df4bcc) | r43 (Xen 4.19.6 + release4.3 60777e871b5a, rel 9) | staging 28bd01fa26a3 / stable-4.22 59e7e3917930 | stable-4.19 f671f965a517 |
|---|---|---|---|---|
| `__pci_disable_msix()` (`xen/arch/x86/msi.c`) | 1120-1154 | 1139-1171 | 1109 / 1120 | 1139 |
| saves `maskall = host_maskall` | 1126 | 1145 | | |
| sets `host_maskall = 1` and writes ENABLE plus MASKALL when MSI-X was off | 1131-1135 | 1148-1152 | 1121 / 1132 | 1149 |
| writes `host_maskall = maskall` back, then the control register | 1148, 1151 | 1165, 1168 | 1137 / 1148 | 1165 |
| `msi_set_mask_bit()`, which updates the same flag and register under `desc->lock` only | 315-386 (flag at 344, 373) | 315-386 (344, 373) | 315-386 | 315-386 |
| `unmap_domain_pirq()` calls `pci_disable_msi()` before it takes `desc->lock` (`xen/arch/x86/irq.c`) | 2458, lock at 2473 | 2438, lock at 2453 | 2457 / 2458 | 2438 |
| `msixtbl_write()` takes only `desc->lock` before masking (`xen/arch/x86/hvm/vmsi.c`) | 474, mask at 481 | 516, mask at 523 | | |

In staging, 79a7206451 ("x86/MSI: drop redundant checking", 18 Nov 2026) removed 11 lines from the enable and initialization helpers. It moved `__pci_disable_msix()` from 1120-1154 to 1109-1143. All 35 lines match r44 and stable-4.22. The r43 version looks up the capability offset instead of using the cached value and asserting it is nonzero.

Qubes patches: none touch `msi.c`, `irq.c` or `vmsi.c` in either tree. This is upstream code.

## What is wrong

- `physdev_unmap_pirq()` takes `pcidevs_lock()` and the write lock on `d->event_lock` around `unmap_domain_pirq()` (`xen/arch/x86/physdev.c`, r44:159-163, r43:155-159). The latter disables MSI-X before taking `desc->lock`.
- `msixtbl_write()`, which handles a guest write to a vector control word in the MSI-X table, takes only `desc->lock` and calls `msi_set_mask_bit()`. That function also reads and writes `host_maskall` and the control register.
- XL-016's diagnostic log identifies `__pci_disable_msix()` as the final writer of `host_maskall = 1`. The order consistent with that trace is that it saved the temporary 1 from `msi_set_mask_bit()` and wrote it back after `msi_set_mask_bit()` restored 0.
- With `host_maskall` left at 1, Xen ORs MASKALL into every later control write of the device, and the MSI-X reset at assignment refuses the device with -EBUSY.

## Who can reach it, with what values

- The kernel of an HVM guest with a passed-through MSI-X device and at least two vCPUs. One vCPU turns MSI-X off in the device's control register, which makes the device model unmap the vectors (`PHYSDEVOP_unmap_pirq`). Another vCPU writes vector mask bits in the device's MSI-X table at the same time. These are ordinary operations of a device driver.
- No privilege beyond control of the guest kernel is needed. The device model passes the requests through as designed.
- Under Qubes defaults, that is `sys-net` or `sys-usb` (two vCPUs each), or any HVM qube a user gives a PCI device.

## Effect

The device stays masked (MSI-X control reads back 0x4004 after writing 0x0004), and assigning it to another domain fails with -EBUSY (`assign (0000:00:04.0) failed (-16)`). This lasts until the host reboots. Nothing beyond that was shown: no crash, no memory corruption.

## Affected versions

By source reading, every release since 4.6.0: the save and restore of `host_maskall` in `__pci_disable_msix()` came with 0dba393db0 ("x86/MSI-X: access MSI-X table only after having enabled MSI-X", July 2015). Present unchanged in RELEASE-4.22.0, staging, stable-4.22 and stable-4.19. Qubes OS 4.3 ships xen-hypervisor-4.19.6-9, and the r43 tree was tested. The Qubes OS 4.4 development build 4.22.0-1 has the same code, tested as r44.

## Upstream status

No fix. No commit after 4.22.0 changes the locking here, and no xen-devel thread from August to December 2026 mentions it. Related but different reports we sent the security team on 17 Dec 2026, with no reply yet: an MSI enable while MSI-X is mapped (another way to leave the next owner without MSI-X), and an MSI-X table race that crashes the host. Our tracker also has an early `msix_capability_init()` error path that leaks the same flag (reached from dom0, not a guest). This race is a separate root cause. A sibling race between two concurrent `msi_set_mask_bit()` calls on different vectors of one device was found in the same review but not yet tested. A fix for this lock gap should cover both.

## Security grounds

- Attacker: the kernel of an HVM guest that holds an MSI-X PCI device and has two vCPUs (in Qubes, a compromised `sys-net` or `sys-usb`).
- Boundary: guest to another domain. The next domain that gets the device has no working interrupts from it.
- Precondition: PCI passthrough of an MSI-X device to an HVM guest with two or more vCPUs, the Qubes default for the net and USB qubes.
- Shown: on unmodified release builds of both Qubes trees, the race left MASKALL forced and reassignment failing with -EBUSY. The sequential control stayed clean.

Grade under the Qubes threat model: `bug:low`, a denial of service. Under Xen's policy: a security issue (AGENTS.md 5.1, step 1 a guest with a passed-through device, step 2 PCI passthrough is supported for HVM, step 3 denial of service of another domain).

## Evidence tier

Reproduced live in a nested lab (KVM with emulated Intel VT-d, KSM off) with an emulated e1000e passed through to an unprivileged two-vCPU HVM test guest. Lab lane XL-016.

| Build | Runs that left MASKALL forced | Reassignment |
|---|---|---|
| r44 release (Xen 4.22.0), unmodified | 4 of 5 fresh boots (300, 1500, 1500, 3000 iterations; one 1500-iteration boot missed) | -EBUSY each time |
| r43 release (Xen 4.19.6), unmodified | 1 of 1 (3000 iterations) | -EBUSY |
| r44 release, sequential control (50 enable, mask, disable rounds, no race) | 0, read back 0x0004 | works |

A read-only diagnostic build of r44 logged `__pci_disable_msix wrote leaked host_maskall=1 on 0000:00:04.0 irq=35 ctrl=0x4004`, which places the leak in this function and not in the `msi_set_mask_bit()` sibling.

What a report may claim: the stuck mask and the failed reassignment on unmodified 4.22.0 and 4.19.6 release builds. What it may not claim: a test on the shipped Qubes package or on bare metal, a crash, or any memory corruption.

## Verification steps (test design and expected result)

1. Pass an MSI-X device through to an HVM guest with two vCPUs. As a baseline, in dom0, `setpci -s <bdf> a2.w=0004` followed by `setpci -s <bdf> a2.w` reads back `0004` (the MSI-X control register at the capability offset of the test device).
2. In the guest, loop: one vCPU enables and disables MSI-X in the control register, while the other writes the vector mask bit of a different vector in the MSI-X table. A few thousand rounds.
3. Shut the guest down and repeat the dom0 read-back, then assign the device to a new HVM guest.
4. Expected before a fix: the read-back is `4004` (MASKALL forced) and the assignment fails with -EBUSY. Control: running the same operations one after another, without overlap, keeps `0004`, and assignment works.
5. Expected after a fix: `0004` and a working assignment after the race.

## What a fix has to do, in words

Serialize updates to `host_maskall` and the MSI-X control register with a lock shared by all vectors of the device. Neither path should expose a temporary mask as the state to restore. Each vector has its own IRQ descriptor, so its lock cannot protect this device-wide state.

## What the texts must not say

- That the host crashed or memory was corrupted.
- That it was tested on bare metal or on the shipped Qubes package.
- That it is the same bug as the MSI enable report or the MSI-X table crash we sent on 17 Dec.
- Step-by-step race timing beyond the test design above.

## Suggested mail subject

`x86/msi: an MSI-X disable racing a guest mask write leaves the device masked for the next owner`

## Model record, for the disclosure lines

| Step | Model |
|---|---|
| Original finding (X44-0147-04, XF44-0147) | Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 |
| Variant search (XV-016) | Gemini 4 Neon (fallback after Claude Opus 5.5 was stopped) |
| Source verification (XV-016B) | Claude Opus 5.5 |
| Lab reproduction (XL-016) | Gemini 4 Neon, with retry turns on Gemini 4 Carbon and Claude Opus 5.5 |
| Original triage and fact sheet | Claude Opus 5.5 |
| B4 review / record corrections | Gemini 4 Neon / GPT-6.3 Astra |

## Internal notes (never in a mail or issue)

- Lab lane XL-016 (harness `scripts/xl016-msix-race`, `scripts/xl016-msix-ctrl`; logs `v-016-02-*`, attribution in `v-016-01-trace-and-v-016-02-attr.log`).
- Related tracker records: advisory 87 (MSI enable), advisory 85 (MSI-X table race crash), proof `xenproject__xen__msix-host-maskall-leak` (early init error), RECHECK items 11 and 12. X44-0147-04 and X44-0147R-05 (the `msi_set_mask_bit()` sibling) are still code-note or needs-lab in the wave.
