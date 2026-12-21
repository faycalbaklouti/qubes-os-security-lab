# Xen XSA-537: a qube with a PCI device can keep access to memory it no longer owns

Security grounds: the attacker is a compromised HVM qube with a PCI device, or the device model in that qube's stub domain. On a default install these are `sys-net` and `sys-usb`, which hold the network and USB controllers. The qube can change its own memory map with `XENMEM_add_to_physmap`, and its device model can do the same with `XEN_DMOP_relocate_memory`. After such a change, Xen flushes the IOMMU too narrowly, so the qube can keep DMA access to memory that is no longer assigned to it. That crosses the boundary between a qube and the rest of the system. Xen's [advisory][x537] says this can lead to privilege escalation, a crash of the whole host and information leaks. [QSB-130][qsb130] says such a qube "can attempt to exploit this vulnerability in order to compromise Qubes OS". It affects default R4.3 and R4.4 installs on Intel and AMD hosts. This audit showed in the source and in the binaries that the shipped hypervisors lacked the fix. Nothing was exploited.

The Xen Project found and published this bug, and Qubes OS covers it with [QSB-130][qsb130]. Folder `01` requires demonstrated impact, which this audit didn't show.

| | |
|---|---|
| **Classification** | Folder `02`, HIGH (`sec:high`). Default system qubes, no workaround, and a Qubes bulletin. |
| **Affected** | R4.3 with Xen older than 4.19.6-8. R4.4 development builds up to at least 4.22.0-1.18. Intel and AMD hosts. |
| **How it was proven** | The advisory patch applies to both Qubes source trees and fails in reverse. The shipped hypervisors 4.19.6-5, 4.19.6-7 and 4.22.0-1.18 still make the two narrow flushes that the fix replaces. Read-only checks ran on a bare-metal R4.3.2 host with KSM off. Nothing was exploited. |
| **Verified fix** | Xen 4.19.6-8 and 4.19.6-9 for R4.3 make one full flush instead (binary check, 16 December 2026). |
| **Upstream** | Xen [XSA-537][x537], Qubes [QSB-130][qsb130] and commit [6891a9a][c6891a9]. No fix for R4.4 yet. |

See the [proof record][proof] for commands, logs and results for all eight advisories and the [audit notes][notes] for all findings.

## Impact

When a qube moves pages, Xen must update its own page tables and those of the IOMMU, then flush what the IOMMU cached. `xenmem_add_to_physmap()` delays those flushes and then makes two narrow ones. The [fix][patch] explains why the two flushes miss entries when the change also rearranged IOMMU page tables. If the batch fails after removing the old mapping, Xen skips the flush. The device keeps the stale translations, so the qube can still reach pages through DMA after Xen took them back.

On Qubes OS, only HVM qubes with a PCI device can use this. Qubes OS refuses PCI devices for PVH qubes with "Can't attach PCI device to VM in pvh mode" ([log][pvh]). The initial setup creates `sys-net` and `sys-usb` as HVM qubes with the host's network and USB controllers (Salt states for [sys-net][saltnet] and [sys-usb][saltusb]).

## Am I affected?

In dom0:

```sh
rpm -q xen-hypervisor
```

On R4.3, the system is affected with any version older than `xen-hypervisor-4.19.6-8` if at least one qube has a PCI device. On a default install, `sys-net` and `sys-usb` have one. `qvm-pci` lists PCI devices and the qubes using them. Every R4.4 development build up to at least 4.22.0-1.18 is affected.

## Workaround

Xen lists no mitigation, and the default system qubes need their PCI devices. On R4.3, update dom0 and restart it. Xen 4.19.6-9 brought the fix to the stable current repository on 20 December 2026. If `rpm -q xen-hypervisor` still shows a version below 4.19.6-8, use the testing repository:

```sh
sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing
sudo reboot
```

See the [Qubes documentation on testing repositories][testing]. If you use Anti Evil Maid, reseal your secret afterwards, as QSB-130 says.

## Verify the fix

```sh
rpm -q --changelog xen-hypervisor | grep -m1 'XSA-537'
xl info | grep build_id
```

The first command prints `- Apply XSA-537 and XSA-538 patches` once a fixed package is installed. The second identifies the running hypervisor after restart. These build IDs come from the [binary check][fixedlog] of the shipped packages:

| Package | `build_id` | Fix |
|---|---|---|
| 4.19.6-7 | `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733` | no |
| 4.19.6-8 | `9cfd09b83a9f260b6399f475ff6f56caa1d72bd3` | yes |
| 4.19.6-9 | `893686539984cf2275dd415f89754cb2c87dede0` | yes |

On the bare-metal test host, which still ran 4.19.6-7 on 16 December, the first command printed nothing and the second printed `0a1946dd…` ([log][dom0log]).

## Fix state

For R4.3, Qubes OS added the advisory patches in commit [6891a9a][c6891a9] and released them in Xen 4.19.6-8, as QSB-130 says. On 16 December 2026 at 01:16 UTC, 4.19.6-8 and 4.19.6-9 were in the security-testing and current-testing repositories. The current repository still had 4.19.6-7 ([log][fixstate]). On 20 December 2026, 4.19.6-9 reached the current repository ([updates-status#7112][us7112]).

For R4.4, qubes-vmm-xen `main` hadn't changed since 8 December, and 4.22.0-1.18 was still the newest development build. Upstream has the fix on `staging-4.22`, and the maintainers take advisory fixes into `main` through Xen point releases ([earlier record][r44parent]), so the fix will probably come with the next one. The development repository is "strictly for testing, without any security or stability guarantee" ([QubesOS/qubes-issues#10478][i10478]), and the [R4.4 re-check][r44] has the details.

Nothing was sent upstream: Qubes OS applies Xen's advisory patches itself.

## What was not tested

- No exploit was run, and the audit has no proof of concept. The impact is what the advisory and QSB-130 describe.
- `sys-net` and `sys-usb` with real PCI devices weren't seen running in this audit. Their default setup comes from the Salt states and from QSB-130.
- The bare-metal host has an Intel CPU with VT-d and shared EPT tables. No AMD IOMMU was tested.
- The fixed packages 4.19.6-8 and 4.19.6-9 were inspected, not installed or booted.
- Only the R4.4 source, package and binary were checked.

[x537]: https://xenbits.xen.org/xsa/advisory-537.html
[patch]: https://xenbits.xen.org/xsa/xsa537-4.19.patch
[qsb130]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[c6891a9]: https://github.com/QubesOS/qubes-vmm-xen/commit/6891a9ae88b5d0a6bcb9499d7ec200b9ad457b25
[testing]: https://doc.qubes-os.org/en/latest/user/advanced-topics/how-to-install-software-in-dom0.html#testing-repositories
[proof]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md
[notes]: ../../docs/audits/exp-u60-2026-12-15.md
[pvh]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/12-final-freshness-and-checks.txt#L196-L209
[saltnet]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/08-qubes-xml-and-defaults.txt#L346-L352
[saltusb]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/08-qubes-xml-and-defaults.txt#L430-L434
[r44parent]: ../../proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md
[i10478]: https://github.com/QubesOS/qubes-issues/issues/10478
[us7112]: https://github.com/QubesOS/updates-status/issues/7112

[fixedlog]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fixed-build-check.log
[fixstate]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fix-state-check.log
[dom0log]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/dom0-commands.log
[r44]: ../../proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/recheck-2026-12-15/README.md

Models used: finding and first checks by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December checks and this text by Claude Opus 5.5. The 21 December fix state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance.
