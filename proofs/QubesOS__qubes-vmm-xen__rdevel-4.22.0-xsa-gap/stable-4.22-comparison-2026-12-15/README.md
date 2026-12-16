# R4.4 development Xen: the fixes it lacks from 4.22.1 and later

The Qubes OS R4.4 development build lacks most upstream hypervisor fixes since Xen 4.22.0. Its package, `xen-hypervisor-4.22.0-1.18`, is Xen 4.22.0 with the Qubes patch queue and three XSA patches: XSA-515 and the two patches of XSA-523. Updating to 4.22.1 supplies most missing fixes. Six XSA fixes and five other fixes are newer than 4.22.1, so they need the later stable branch or a backport.

This development version has a non-security bug, rated `bug:low`. It stays in this tracker. [The parent record](../README.md) covers the four XSAs that the Qubes XSA tracker rates as affecting Qubes. It belongs to the [audit of 15 December 2026](../../../docs/audits/exp-u56-2026-12-15.md).

## What was compared

- The packaging: the `main` branch of qubes-vmm-xen at 9b0525d, of 8 December 2026. A clone fetched at 23:19 UTC on 15 December still had that head.
- The upstream branch: the 129 commits on `stable-4.22` from 4.22.0 to 0de4c39a865c, which was committed on 11 December. The release commit of 4.22.1 is row 105 of that list ([`stable-4.22-after-4.22.0.tsv`](stable-4.22-after-4.22.0.tsv)).

[`stable-4.22-detail.txt`](stable-4.22-detail.txt) has each commit's subject, XSA and CVE numbers, `Fixes:` tags and files. [A third list](fixes-new-code.tsv) holds the fixes whose `Fixes:` tag points at code that is new since 4.19.6, made by [a script](fixes-map.py). The comparison used only source trees, with no live tests.

## Missing XSA fixes

The x86 hypervisor list excludes XSA-512 and 514, which fix the xenstore daemons, and XSA-519 and 520, whose code x86 builds don't include.

| XSA fixes missing from 4.22.0-1.18 | In 4.22.1 | Rated as affecting Qubes on the Qubes XSA tracker |
|---|---|---|
| XSA-509, 510, 511, 516, 517, 518, 524, 525, 535 | yes | XSA-524 and 525 (QSB-123), XSA-535 (QSB-125) |
| XSA-542, 543, 548, 549, 550, 551 | no | XSA-543 (QSB-126) |

The Qubes XSA tracker rates the other XSAs as not affecting Qubes, but the R4.4 build still needs them.

## Non-advisory fixes newer than 4.22.1

These five commits came to `stable-4.22` on 10 December. "Same bug in 4.19.6" means that the commit named in the fix's `Fixes:` tag is part of 4.19.6.

| Commit | What it fixes | Who can reach it | Same bug in 4.19.6 |
|---|---|---|---|
| `ab1acd95f4` | On Intel, a new HVM vCPU can get CR0.TS set in its host state, so Xen runs with TS set after that vCPU's VM exits. | Only if the dom0 vCPU that creates the HVM vCPU has CR0.TS set. A Linux dom0 keeps it clear. | No, the code is new in 4.22 |
| `00e7dfe520` | Xen can send requests to an ioreq server whose pages aren't mapped yet. | A stub domain, through its device-model calls | Yes, see the [XSA-542 to 551 mapping][mapping] |
| `2c73a56c35` | Emulated RDRAND and RDSEED don't write their result. | The qube itself | Yes |
| `8d6db324a9` | Emulated FEMMS runs without preparing the FPU state first. | The qube itself, on CPUs with 3DNow! | Yes |
| `0f978ed374` | XSAVES is now hidden from guests by default. | No bug for qubes. Hyper-V refused XSAVES without the matching VMX control. | No `Fixes:` tag |

[mapping]: ../../../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md

<details><summary>Non-advisory x86 fixes that come with 4.22.1</summary>

| Commit | Subject on `stable-4.22` |
|---|---|
| `161ee09903` | x86/svm: Adjust vNMI handling to update the cleanbit |
| `1ad773747d` | x86/svm: Work around VMRUN's corruption of VMCB.INTR_SHADOW |
| `4976d036b8` | x86/svm: Apply the virtual-8086 IOPL check to INT n only |
| `a84650f195` | xen/x86/hvm: Propagate emulated CR2 writes to the VMCB |
| `8d8d8662dd` | x86/mm: prevent replacing special p2m entries |
| `ff96796d2e` | x86/irq: further gate PIRQ usage for HVM domains |
| `1fd2880714` | xen/vcpu: ensure no write when runstate handler is NULL |
| `df16b967d4` | x86/mm: allocate the per-domain L3 in arch_domain_create() |
| `574bb7cc05` | xen/amd/iommu: Don't swap the IVMD read and write permissions |
| `1014880cb6` | x86/mm: special-case IOMMU (un)mapping failure path in _get_page_type() |
| `52d71fc560` | vmx: Handle TDX instruction exit reasons |
| `739dd1b824` | x86/emul: Adjust handling of CR8_LEGACY |

</details>

## Fix state

R4.4 isn't released, and the development repository carries no security support. The Qubes maintainers take XSA fixes through upstream point releases, so the fix is a point release newer than 4.22.1, or the current `stable-4.22` branch.

## Files

| Path | What it is |
|---|---|
| [`stable-4.22-after-4.22.0.tsv`][f-list] | the commits on `stable-4.22` after 4.22.0, in branch order |
| [`stable-4.22-detail.txt`][f-detail] | subject, XSA, `Fixes:` tags and files of each of those commits |
| [`fixes-new-code.tsv`][f-new], [`fixes-map.py`][f-map] | the fixes for code that is new since 4.19.6, and the script that found them |

[f-list]: stable-4.22-after-4.22.0.tsv
[f-detail]: stable-4.22-detail.txt
[f-new]: fixes-new-code.tsv
[f-map]: fixes-map.py

Models used: source comparison by Claude Opus 5.5, check by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
