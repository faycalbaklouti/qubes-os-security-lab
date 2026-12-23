# Xen can leave guests without TAA mitigation when TSX stays on

On some Intel hosts affected by TSX Asynchronous Abort (TAA), Xen leaves TSX enabled and does not clear CPU buffers on entry to guests without an IOMMU. Bare-metal tests confirmed the mitigation gap. They did not test for data leakage.

## Affected configurations

The gap requires usable TSX, `FB_CLEAR`, and SMT enabled in firmware on a TAA-affected CPU. The relevant Xen boot options are `spec-ctrl=unpriv-mmio` and `smt=off`. The defaults have no `tsx=` override. They apply to Qubes OS 4.3 with Xen `4.19.6-9` and the Qubes OS 4.4 development build with Xen `4.22.0-1`.

The code dates to Xen 4.17.0. These are the source locations checked in Xen 4.22.0 and 4.19.6:

| Source | Decision | Xen 4.22.0 | Xen 4.19.6 |
| --- | --- | --- | --- |
| `xen/arch/x86/spec_ctrl.c` | `opt_verw_mmio` | 2275 | 2410 |
| `xen/arch/x86/spec_ctrl.c` | `SC_VERW_IDLE` | 2311-2314 | 2446-2449 |
| `xen/arch/x86/spec_ctrl.c` | `cpu_has_bug_taa` | 2356 | 2491 |
| `xen/arch/x86/spec_ctrl.c` | TAA mitigation check | 2377-2383 | 2511-2517 |
| `xen/arch/x86/spec_ctrl.c` | `spec_ctrl_init_domain()` | 1847-1852 | 1978-1983 |
| `xen/arch/x86/cpu-policy.c` | Guest RTM policy | 579-583 | 580-584 |

Xen uses idle buffer clearing as a sign that guests get cleared buffers on entry. The MMIO mitigation can enable idle clearing even though its guest clearing only applies to IOMMU-enabled domains. The TAA decision should check guest coverage directly and disable TSX on affected CPUs if guests aren't covered.

## Observed results

The tests ran on an Intel Xeon Platinum 8275CL (Cascade Lake) with SMT enabled in firmware. They used a Qubes-configured Xen 4.22.0 build on bare metal with an Ubuntu dom0. The Xen 4.19.6 findings come from source review. The tests did not boot the shipped Qubes OS 4.3 package.

| Boot options | Xen settings | PVH, HVM, and PV guests without PCI devices |
| --- | --- | --- |
| Qubes defaults, three boots | `TSX+`; `VERW` only under `Other`, not in PV or HVM guest settings | `RTM 1, RTM_ALWAYS_ABORT 0`; `RTM usable` (9/9 checks on each boot) |
| Control: `spec-ctrl=no-unpriv-mmio` | `TSX-`; no `VERW` | `RTM 0, RTM_ALWAYS_ABORT 1`; `RTM always aborting` |
| Control: `tsx=0` | `TSX-`; MMIO `VERW` retained | `RTM 0, RTM_ALWAYS_ABORT 1`; `RTM always aborting` |

The table summarizes recorded results, not raw console output. Other CPU models were not tested. The `tsx=0` control supports that option as a workaround: it disabled TSX while keeping the MMIO mitigation. The tests did not evaluate a Xen code fix.

<details><summary>AI assistance by step</summary>

| Step | Model |
| --- | --- |
| Finding and hardware tests | Gemini 4 Neon |
| Source verification, triage, and fact sheet | Claude Opus 5.5 |
| Evidence review and corrections | Gemini 4 Neon and GPT-6.3 Astra |
| Original mail and issue drafts | GPT-6.2 Sol |
| Independent review of the original drafts | Gemini 4 Neon |
| Mail and issue revisions and this summary | GPT-6.2 Sol |

</details>

Written with AI assistance: GPT-6.2 Sol, Gemini 4 Neon, Claude Opus 5.5, and GPT-6.3 Astra investigated, tested, wrote, and reviewed this material, and no human checked it by hand.
