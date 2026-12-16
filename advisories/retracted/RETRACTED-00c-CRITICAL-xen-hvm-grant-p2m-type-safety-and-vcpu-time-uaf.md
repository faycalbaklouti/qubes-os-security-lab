# Retracted QSB rating: Xen grant-table and vCPU time-area bugs (qubes-issues#11327)

**Retracted. This audit never demonstrated what this report claimed: a host panic or memory corruption triggered by a guest on a running Xen hypervisor.** The old wording (HIGH, CRITICAL, default install, QSB) rested on source inspection, disassembly and standalone models. It did not rest on a test from a guest against a running Xen hypervisor before and after a fix.

The two source defects that this page still lists were real, and upstream has fixed both. The Xen Project published the grant bug as XSA-543 on 3 December 2026, and [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) is the authoritative Qubes bulletin for it. The race on the vCPU time area followed as XSA-552 on 15 December 2026. This audit demonstrated neither bug, so the retraction of this page stands.

The page moved here on 12 December 2026 from `advisories/01-in-qubes-threat-model-qsb/00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others.

## What the evidence was

The preserved [Trace 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) holds the model runs. Model 01 records a use-after-free under ASan before the fix and a clean run of the fixed model. The runs of models 02, 03 and 04 that were meant to show the fixed state also crashed, because of a wrong compile-time symbol.

No run of the real Xen emulator was saved, and no guest triggered these bugs live before and after a fix. A patched `xen.gz` was booted later in an isolated copy-on-write clone of the Qubes OS 4.3.2 test system ([Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)). It carried the nine patches for this report, `11327-01` to `11327-09`. It also carried `11325` and `h10-02`. That boot was a functional test. It ran none of the attack triggers of qubes-issues#11327.

The [source notes](../../verification/maintainer-triage/11327-bounded-xen-source-notes.md) give the scope in plain English, the read-only checks, the exact correction of the false "fixed" runs and the tests that are missing.

## Claims reduced further on 12 December 2026

| Patch | What the re-check of 12 December 2026 established |
|---|---|
| `11327-02`, time area of another vCPU | Only a stale 32-byte write through the mapping of another vCPU. Corruption of memory that belongs to Xen or to another domain was not shown. The earlier phrase "use-after-free leading to host compromise" is not supported ([note][note02]). |
| `11327-09`, grant table | `-EPERM` reaches `ASSERT_UNREACHABLE()`, which stops debug builds only. The read-only guard half lets a guest write to its own page of read-only type and affects nothing outside that guest. The earlier isolation claim is not supported ([note][note09]). |
| `11327-08`, L1 superpage | The foreign-reference leak is refuted by the `p2m_is_special()` guards ([note][note08]). |

RFC patches for `11327-02` and `11327-09` were prepared but not mailed.

## What still holds: two source defects

Retracting the unproven bulletin classification does not clear the source code. Two defects were verified as unpatched in the source of `xen-hypervisor-4.19.6-6.fc41`. On 2 December 2026 that package matched `r4.3/security-testing` in the live dom0.

1. `replace_grant_p2m_mapping()` lacks a check for read-only against writable mappings, at `xen/arch/x86/hvm/grant_table.c:49`. This is the bug that XSA-543 fixes.
2. The `vcpu_time` area has a race across two or more vCPUs. XSA-543 does not cover this one, but XSA-552 does. The code is in three places:
   - `xen/arch/x86/domain.c:1595-1612`
   - `common/domain.c:1591-1651`
   - `arch/x86/time.c:1666-1671`

## Upstream: XSA-543 and XSA-552 cover both defects

On 3 December 2026 the Xen Project published XSA-543 (`CVE-2026-142564`, "x86: insufficient grant unmapping checks for HVM domains"). It is about the same read-only against writable check in `replace_grant_p2m_mapping()` as the first defect above and as the patch `11327-01` of this repository. The Qubes Security Team published QSB-126 for it on 4 December 2026. All supported Qubes OS releases are affected. The fix is Xen `4.19.6-7`, which contains `0510-xsa543.patch`. At that time the update was in the R4.3 `security-testing` repository. On 15 December 2026 Xen `4.19.6-7` was in the `current` repository. Restart dom0 after updating.

On 15 December 2026 the Xen Project published [XSA-552](https://xenbits.xen.org/xsa/advisory-552.html) (`CVE-2026-142569`, "x86: race between update and replacement of a vCPU's time area"). It fixes the race of the second defect above, which the patch `11327-02` of this repository fixes as well. One of its two patches changes `map_guest_area()` in the same way as `11327-02`. The Qubes Xen package `4.19.6-9` applies XSA-552. On 15 December 2026 that package was in current-testing and security-testing.

This page makes no claim about who reported XSA-543 or XSA-552.

The self-check and the update steps are in [section 0E of WORKAROUNDS.md](../WORKAROUNDS.md#0e-other-ring--1-xen-hypervisor-bugs-xen-419-m5-02-w2-1-01-w2-1-02-w22-02-m5-03-w2-1-03).

## Patches

The old patches [02](../../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch) to [09](../../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) are proposals that were only checked to apply. They are not verified fixes, and [patch 10 is withdrawn](../../patches/WITHDRAWN.md). Do not change Xen boot flags or vCPU settings of a qube, and do not install these patches as a remedy, on the strength of these models.

The replacement patches for Xen 4.19.6-6 are `11327-01` to `11327-09` in the [verified patch folder](../../patches/verified/xen-qemu/README.md):

| Check | Result |
|---|---|
| Build | Compiled into `xen.gz` and `xen.efi` with `-Werror`. |
| Sanitizers on the real source | ASan and UBSan: `PRE FAIL -> POST PASS`. |
| Hostile review | PASS. |
| Boot | Booted cleanly in the isolated copy-on-write lab system ([Trace 32][trace32]). |
| Live tests | No test from a guest ran before and after a fix of these defects. After the fix, [Trace 33][trace33] repeated the sequence of [Trace 23][trace23] from dom0 and from the stubdomains `sys-usb-dm` and `sys-net-dm`, with `11325` and `11327-07` installed. Enabling an unmapped ioreq server failed with `EINVAL`, and no stale mapping was left. |

`11327-01` is superseded by the official XSA-543 fix in Xen `4.19.6-7`. `11327-02` is superseded by the XSA-552 fix in `4.19.6-9`.

## Code execution: what was checked

For eight of the nine patches the proof found no way to control the instruction pointer. The grant bug is different. Before the fix it leaves a guest with a stale writable mapping of a page of another domain. The analysis classifies that as Class D, its class for such cross-domain mappings. That part was modeled and was not tested live by this audit. QSB-126 states that a compromised HVM or PVH qube can attempt to compromise other qubes, including dom0.

| Part | Verdict of the proof |
|---|---|
| `11327-01`, the grant bug of XSA-543 | Class D before the fix: `classD_grantor_canary = 1` in the model, `0` after the fix. |
| `11327-02..09` | Class A1 or Class C: `0` indirect calls across 18 Ring -1 functions, `PC_CONTROLLED = 0` before and after. |
| C `xenstored` on Qubes R4.3 | Class B: the soft-reset path is blocked between guest and dom0, and the result is `0` after the fix even standalone. |

<details>
<summary>What the proof checked, part by part</summary>

`elf_cfg_check.py` ran on `xen-syms` over `18` core functions (`22` symbols), together with `pahole -E`. [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) and [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) hold the results. They confirm `0` dynamic indirect calls or jumps inside the hypervisor functions themselves:

- `11327-06/07/08` end in deterministic traps: `#NM`, a data read at `NULL+0x1e`, and a `ud2` from `BUG_ON`.
- For `11327-02`, `vcpu_time_info` is a 32-byte structure of numeric timestamps with `0` function pointers.
- `11327-05` updates only the shadow copy of the guest `regs->rip`.

For `11327-01` (`replace_grant_p2m_mapping`, upstream XSA-543 and QSB-126) the result differs. Before the fix, an HVM or PVH guest keeps a stale EPT and IOMMU mapping, writable by hardware, to a page of another domain. Proof 17e records this as `classD_grantor_canary = 1` in its subtest `M6b-11327-01-XSA543`. After the fix the model reports `grantor_PC_CONTROLLED = 0`.

In a standalone build of upstream C `xenstored`, a use-after-free on soft reset can reach `talloc_chunk::destructor` at `-0x20` (`canary_hits = 1`). On Qubes OS 4.3.2 that path is closed. `XS_INTRODUCE` requires `XS_FLAG_PRIV` and fails with `EACCES`. The Qubes `libxl` patches `0612`, `1003` and `0618` abort `domain_soft_reset_cb()` before it reaches `xs_introduce_domain()`.

The runs after the fixes cover `11327-01..09`, `h10-02` and `11327-xenstored`, plus `p1/0010,0017,0018`. All `11/11` subtests of the proof for this report pass, and so does `M6b-11327-01-XSA543` in Proof 17e. They end with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.

A [further proof](../../verification/pc-control-proofs/proofs/lane-21-chain-grant-p2m-dma-cross-qube.md) models two chains ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)). The first is the three-step chain of XSA-543: an HVM or PVH guest, the grant bug, then reuse of the page by its grantor. Its result goes from `1` to `0` with the fix. The second combines `11327-09`, `11327-02` and `h10-02`, and stays at `PC_CONTROLLED = 0`.

</details>

The proof notes are in two files, [one for this report](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md) and [one for the unusual mechanisms](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md). There is a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json), and [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
```

[note02]: ../../verification/xen-recheck-2026-12-12/11327-02-vcpu-time-area-race.md
[note09]: ../../verification/xen-recheck-2026-12-12/11327-09-gnttab-eperm.md
[note08]: ../../verification/xen-recheck-2026-12-12/11327-08-l1-superpage-accounting.md
[trace32]: ../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt
[trace33]: ../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt
[trace23]: ../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt

Models used: finding by Gemini 4 Neon, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [review ledgers](../../verification/adversarial-review/) name the models of the audit passes.
