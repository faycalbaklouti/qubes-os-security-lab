# R4.4 development Xen needs 4.22.1 and five later stable fixes [bug:low]

The Xen in the R4.4 development repository lacks fixes that upstream released after 4.22.0. The package, `xen-hypervisor-4.22.0-1.18`, is Xen 4.22.0 with the Qubes patch queue and three XSA patches (XSA-515 and the two XSA-523 patches). The Qubes Xen packaging still builds 4.22.0 on its `main` branch. Its last commit there is `9b0525d`, from 8 December. Moving the packaging to 4.22.1 brings in most of the missing fixes. Six XSA fixes and five other fixes are newer than 4.22.1, so they need the later stable branch or a backport.

I compared source trees on 15 December 2026, against `stable-4.22` at `0de4c39a86`. I didn't test anything on a running system.

| XSA fixes missing from 4.22.0-1.18 | In 4.22.1 | Rated as affecting Qubes on the Qubes XSA tracker |
|---|---|---|
| XSA-509, 510, 511, 516, 517, 518, 524, 525, 535 | yes | XSA-524 and 525 (QSB-123), XSA-535 (QSB-125) |
| XSA-542, 543, 548, 549, 550, 551 | no | XSA-543 (QSB-126) |

An earlier check already found XSA-524, 525, 535 and 543 missing from the R4.4 development build. The Qubes XSA tracker rates the other XSAs as not affecting Qubes, but the R4.4 build still needs them.

These five fixes have no advisory and are newer than 4.22.1:

| Commit on `stable-4.22` | What it fixes | Who can reach it | Same bug in 4.19.6 |
|---|---|---|---|
| `ab1acd95f4` | On Intel, a new HVM vCPU can get CR0.TS set in its host state, so Xen runs with TS set after that vCPU's VM exits. | Only if the dom0 vCPU that creates the HVM vCPU has CR0.TS set. A Linux dom0 keeps it clear. | No, the code is new in 4.22 |
| `00e7dfe520` | Xen can send requests to an ioreq server whose pages aren't mapped yet. | A stub domain, through its device-model calls | Yes, see the XSA-542 to 551 mapping in `verification/xen-recheck-2026-12-12/` |
| `2c73a56c35` | Emulated RDRAND and RDSEED don't write their result. | The qube itself | Yes |
| `8d6db324a9` | Emulated FEMMS runs without preparing the FPU state first. | The qube itself, on CPUs with 3DNow! | Yes |
| `0f978ed374` | XSAVES is now hidden from guests by default. | No bug for qubes; Hyper-V refused XSAVES without the matching VMX control. | n/a |

<details><summary>Non-advisory fixes that come with 4.22.1</summary>

| Commit | What it fixes |
|---|---|
| `161ee09903` | SVM: virtual NMI state written without clearing the VMCB clean bit (virtual NMI is on by default on Zen 4 and later) |
| `1ad773747d` | SVM: VMRUN can corrupt the interrupt shadow |
| `4976d036b8` | SVM: the virtual-8086 IOPL check also applied to INT1, INT3 and INTO |
| `a84650f195` | SVM: emulated CR2 writes never reached the VMCB |
| `8d8d8662dd` | special p2m entries could be replaced (see the same mapping) |
| `ff96796d2e` | PIRQ paths still open to HVM domains without PIRQ support |
| `1fd2880714` | runstate area written when no area is registered |
| `df16b967d4` | per-domain L3 table allocated too late for some toolstack call orders |
| `574bb7cc05` | AMD IOMMU: read and write permissions of IVMD unity ranges swapped (code from 2011) |
| `1014880cb6` | IOMMU mapping failure path in `_get_page_type()` can hit a BUG_ON (PV domains with IOMMU mappings, so dom0 only) |
| `52d71fc560` | VMX: TDX instruction exits crash the guest |
| `739dd1b824` | emulator: decode of the CR8 legacy encoding |

</details>

Models used: source comparison and text by Claude Opus 5.5, not yet checked by a second model.

Written with AI assistance.
