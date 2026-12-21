# Xen XSA-538: on AMD hosts, a qube can make Xen's memory map and the IOMMU disagree

Security grounds: the attacker is a compromised HVM or PVH qube on a host with an AMD or Hygon CPU. Xen's advisory says any HVM or PVH guest can use the bug, and on such a host every default qube is one. The qube can hand Xen a guest frame number with bits set above bit 35, and Xen's nested-paging code for AMD doesn't check those bits. Xen's [advisory][x538] says this can leave a page mapped in the IOMMU after Xen freed it, and that privilege escalation, information leaks and a crash of the whole host are possible. That crosses the boundary between a qube and the rest of the system. [QSB-130][qsb130] is more careful: the impact on the Xen configuration of Qubes OS "is not fully clear", and if Qubes OS is affected, a malicious qube "might" be able to attempt an exploit. This audit showed that the shipped hypervisors lacked the check, in the source and in the binaries. It had no AMD host, and nothing was exploited.

The Xen Project found and published this bug, and Qubes OS covers it with [QSB-130][qsb130]. Folder `01` requires demonstrated impact, which this audit didn't show.

| | |
|---|---|
| **Classification** | Folder `02`, HIGH (`sec:high`), as the re-check rated it on 15 December, before QSB-130 called the impact on Qubes OS not fully clear. The rating rests on what Xen describes, privilege escalation from any HVM or PVH guest with no workaround, and on the Qubes bulletin. This audit didn't show that a qube can reach the missing check. |
| **Affected** | R4.3 with Xen older than 4.19.6-8, and R4.4 development builds up to at least 4.22.0-1.18, on AMD and Hygon hosts. Intel hosts are not affected. |
| **How it was proven** | The advisory patch applies to both Qubes source trees and fails in reverse. The shipped hypervisors 4.19.6-5, 4.19.6-7 and 4.22.0-1.18 have no bounds check in `p2m_pt_set_entry()`. Nothing ran on AMD hardware, and nothing was exploited. |
| **Verified fix** | Xen 4.19.6-8 and 4.19.6-9 for R4.3 have the check (binary check, 16 December 2026). |
| **Upstream** | Xen [XSA-538][x538], Qubes [QSB-130][qsb130] and commit [6891a9a][c6891a9]. No fix for R4.4 yet. |

See the [proof record][proof] for commands, logs and results for all eight advisories and the [audit notes][notes] for all findings.

## Impact

On AMD and Hygon CPUs, Xen uses nested paging for HVM and PVH qubes. Xen truncates the guest frame number while walking the nested page tables, assuming without checking that its upper bits are zero. The [fix][patch] describes the result: "A malicious domain could thus coerce Xen into corrupting its own p2m. Things are worse with passthrough." With a PCI device, a page that Xen freed can stay mapped in the IOMMU.

Intel CPUs are unaffected because Xen uses separate EPT code ([source][ept]). By default, application qubes and most system qubes are PVH. `sys-net` and `sys-usb` are HVM with PCI devices.

## Am I affected?

In dom0:

```sh
rpm -q xen-hypervisor
grep -m1 vendor_id /proc/cpuinfo
```

The host is affected only if the vendor line shows `AuthenticAMD` or `HygonGenuine`. On such a host, R4.3 packages older than 4.19.6-8 are affected, and so is every R4.4 development build up to at least 4.22.0-1.18. `GenuineIntel` means the host is unaffected.

## Workaround

Xen lists no mitigation. On R4.3, update dom0 and restart it. Xen 4.19.6-9 brought the fix to the stable current repository on 20 December 2026. If `rpm -q xen-hypervisor` still shows a version below 4.19.6-8, use the testing repository:

```sh
sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing
sudo reboot
```

See the [Qubes documentation on testing repositories][testing]. If you use Anti Evil Maid, reseal your secret afterwards, as QSB-130 says.

## Verify the fix

```sh
rpm -q --changelog xen-hypervisor | grep -m1 'XSA-538'
xl info | grep build_id
```

The first command prints `- Apply XSA-537 and XSA-538 patches` once a fixed package is installed. The second identifies the running hypervisor after restart. These build IDs come from the [binary check][fixedlog] of the shipped packages:

| Package | `build_id` | Fix |
|---|---|---|
| 4.19.6-7 | `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733` | no |
| 4.19.6-8 | `9cfd09b83a9f260b6399f475ff6f56caa1d72bd3` | yes |
| 4.19.6-9 | `893686539984cf2275dd415f89754cb2c87dede0` | yes |

On the bare-metal test host, an Intel machine that still ran 4.19.6-7 on 16 December, the first command printed nothing and the second printed `0a1946dd…` ([log][dom0log]).

## Fix state

For R4.3, Qubes OS added the advisory patch in commit [6891a9a][c6891a9] and released it in Xen 4.19.6-8, as QSB-130 says. On 16 December 2026 at 01:16 UTC, 4.19.6-8 and 4.19.6-9 were in the security-testing and current-testing repositories. The current repository still had 4.19.6-7 ([log][fixstate]). On 20 December 2026, 4.19.6-9 reached the current repository ([updates-status#7112][us7112]).

For R4.4, qubes-vmm-xen `main` hadn't changed since 8 December, and 4.22.0-1.18 was still the newest development build. Upstream has the fix on `staging-4.22`, and the maintainers take advisory fixes into `main` through Xen point releases ([earlier record][r44parent]), so the fix will probably come with the next one. The development repository is "strictly for testing, without any security or stability guarantee" ([QubesOS/qubes-issues#10478][i10478]), and the [R4.4 re-check][r44] has the details.

Nothing was sent upstream: Qubes OS applies Xen's advisory patches itself.

## What was not tested

- No AMD or Hygon host was available, so the affected code didn't run.
- Neither the audit nor QSB-130 establishes whether a qube can reach the missing check on Qubes OS.
- No exploit was run, and the audit has no proof of concept.
- The fixed packages 4.19.6-8 and 4.19.6-9 were inspected, not installed or booted.
- Only the R4.4 source, package and binary were checked.

[x538]: https://xenbits.xen.org/xsa/advisory-538.html
[patch]: https://xenbits.xen.org/xsa/xsa538.patch
[qsb130]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[c6891a9]: https://github.com/QubesOS/qubes-vmm-xen/commit/6891a9ae88b5d0a6bcb9499d7ec200b9ad457b25
[testing]: https://doc.qubes-os.org/en/latest/user/advanced-topics/how-to-install-software-in-dom0.html#testing-repositories
[i10478]: https://github.com/QubesOS/qubes-issues/issues/10478
[us7112]: https://github.com/QubesOS/updates-status/issues/7112
[proof]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md
[notes]: ../../docs/audits/exp-u60-2026-12-15.md
[ept]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/04-inspect-details.txt#L250-L253
[fixedlog]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fixed-build-check.log
[fixstate]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fix-state-check.log
[dom0log]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/dom0-commands.log

[r44parent]: ../../proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md
[r44]: ../../proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/recheck-2026-12-15/README.md

Models used: finding and first checks by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December checks and this text by Claude Opus 5.5. The 21 December fix state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance.
