# Xen leaves its boot CPU without the BHI mitigation

Xen reports that the Branch History Injection (BHI) mitigation is on, but the boot CPU uses a saved value from before Xen enabled it. Xen resumes on CPU 0 after a guest exit without the hardware mitigation or software branch history clearing. The tests confirmed the missing protection, not a leak of Xen data.

## Affected configurations and source

The gap applies with default `spec-ctrl` settings on Intel Family 6 CPUs with enhanced IBRS. The CPU must expose `BHI_CTRL` and not `BHI_NO`. The initialization order dates to Xen 4.19.0. Source review confirmed it in the tested 4.19.6 and 4.22.0 trees and in 4.22.1. Qubes OS 4.3 carries the affected code in `xen-hypervisor-4.19.6-9`. The Qubes OS 4.4 development build `4.22.0-1` carries it too.

| Source | Xen 4.22.0 | Xen 4.19.6 |
| --- | --- | --- |
| `xen/arch/x86/spec_ctrl.c`: save boot CPU state, then call `bhi_calculations()` | 2149, then 2413 | 2280, then 2546 |
| Same file: set `SPEC_CTRL_BHI_DIS_S`, then select `BHB_NONE` | 1713, then 1722 | 1844, then 1853 |
| `xen/arch/x86/include/asm/spec_ctrl.h`: write the saved `xen_spec_ctrl` | 104 | 107 |
| `xen/arch/x86/hvm/vmx/entry.S`: load saved state | 52 | 55 |
| `xen/arch/x86/hvm/svm/entry.S`: load saved state | 140 | 140 |
| `xen/arch/x86/include/asm/spec_ctrl_asm.h`: load saved state | 211 | 211 |

The secondary CPUs get the final value when they start. A fix should save CPU 0's state after Xen finalizes its mitigation settings. Keep that value in the copy onto the boot CPU's stack.

## Observed results

| Check | CPU 0 | CPUs 1-3 |
| --- | --- | --- |
| Read-only memory checks, unmodified Xen 4.22.0 and 4.19.6 | `0x00000003` | `0x00000403` |
| Read-only `MSR_SPEC_CTRL` probe after HVM, PVH and PV guest exits, instrumented Xen 4.22.0 only | `0x00000003` | `0x00000403` |

The boot log printed `SPEC_CTRL: IBRS+ STIBP+ SSBD- BHI_DIS_S+` and did not list `BHB-Seq`. The memory checks measured saved state, not the live register. The register result on 4.19.6 is an inference from the source and saved value.

The tests ran under nested KVM. The setup preserved the host's `BHI_CTRL` feature after QEMU 8.2.2 dropped it. It did not emulate that feature. The tests did not cover bare-metal Xen or the shipped Qubes packages. They did not test a fix or look for data leakage.

## Model record

Models used: Gemini 4 Neon found the bug, ran the nested diagnostics and reviewed the evidence and drafts. Claude Opus 5.5 verified the source, triaged the finding and wrote the fact sheet. GPT-6.3 Astra corrected the evidence record. GPT-6.2 Sol drafted and revised the reports and wrote this summary.

Written with AI assistance: GPT-6.2 Sol wrote this report with help from Gemini 4 Neon, Claude Opus 5.5 and GPT-6.3 Astra, and no human checked this report by hand.
