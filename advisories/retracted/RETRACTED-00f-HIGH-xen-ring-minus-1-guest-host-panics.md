# Retracted: Xen bugs said to let a guest crash the host (qubes-issues#11327)

**Retracted. This audit never demonstrated what this report claimed: a host panic or memory corruption triggered by a guest on a running Xen hypervisor.** The old wording (HIGH, CRITICAL, default install, QSB) rested on source inspection, disassembly and standalone models. It did not rest on a test from a guest against a running Xen hypervisor before and after a fix.

Four of the six source candidates on this page were later fixed upstream, by Xen advisories that credit others and not this audit. The list below names them.

The page moved here on 12 December 2026 from `advisories/01-in-qubes-threat-model-qsb/00f-HIGH-xen-ring-minus-1-guest-host-panics.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others.

## What the evidence was

The preserved [Trace 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) holds the model runs. Model 01 records a use-after-free under ASan before the fix and a clean run of the fixed model. The runs of models 02, 03 and 04 that were meant to show the fixed state also crashed, because of a wrong compile-time symbol.

No run of the real Xen emulator was saved, and no guest triggered a hypervisor panic live. Host panics were deliberately not run on the shared dom0. A patched `xen.gz` was booted later in an isolated copy-on-write clone of the Qubes OS 4.3.2 test system ([Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)). It carried the nine patches `11327-01` to `11327-09`. It also carried `11325` and `h10-02`. That boot was a functional test.

The [source notes](../../verification/maintainer-triage/11327-bounded-xen-source-notes.md) give the scope in plain English, the read-only checks, the exact correction of the false "fixed" runs and the tests that are missing.

## What still holds: six source defects

Retracting the unproven bulletin classification does not clear the source code. Six defects were verified as unpatched in the source of `xen-hypervisor-4.19.6-6.fc41`. Each has a patch in this repository, named in the list.

1. `11327-03`: an uninitialized translation area reaches a `BUG_ON`. The code is at `xen/common/compat/memory.c:122, 516`. Upstream fixed it with XSA-550.
2. `11327-04`: a soft reset of an HVM drops one page reference too many on `shared_info`. The underflow is in a `put_page` call in `arch_domain_soft_reset()`. The code is at `xen/arch/x86/domain.c:1008, 1069`. Upstream fixed the same defect with XSA-548. Neither fix changes the root cause, which a follow-up commit in Xen staging addresses outside the XSAs. The Xen re-check below has the details.
3. `11327-05`: a PV guest can reach a `BUG()`. The trigger is `addr_size == 0`. The code is at `xen/arch/x86/pv/emul-priv-op.c:1395-1414` and `decode.c:1125`. Upstream fixed it with XSA-551.
4. `11327-06`: the emulation of `vcvtps2ph` misses one call. `get_fpu()` is not called, which matters on AMD with lazy FPU switching. The code is at `xen/arch/x86/x86_emulate/x86_emulate.c:7397-7490`. Upstream fixed it with XSA-542.
5. `11327-07`: an unmapped `s->ioreq.va` is dereferenced as a NULL pointer. The code is at `xen/common/ioreq.c:103, 1275`. The patch also refuses to enable an ioreq server whose pages are not mapped yet, which may break some device models. So the patch index prefers the upstream fix, which is not an XSA and which the index lists for `stable-4.22` only.
6. `11327-08`: populate-on-demand reaches a `BUG_ON` in a domain without PCI passthrough. The page involved has the type `p2m_ioreq_server`. The path goes from `xen/arch/x86/mm/p2m-pod.c:770, 881` to `asm/p2m.h:1032`.

On 12 December 2026 this audit had checked the Xen advisories up to XSA-551. The [Xen re-check](../../verification/xen-recheck-2026-12-12/README.md) has the details. XSA-552 followed on 15 December 2026, for the race on the vCPU time area of [`00c`](RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md).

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

Six of the nine are superseded by official Xen fixes. Each one is needed only until the Qubes Xen package carries that fix, from a backport or a newer Xen release.

| Patch | Superseded by |
|---|---|
| `11327-01` | XSA-543 (`CVE-2026-142564`), in Xen `4.19.6-7` with [QSB-126][qsb126]. |
| `11327-02` | XSA-552 (`CVE-2026-142569`), upstream on 15 December 2026, in the Qubes Xen package `4.19.6-9`. |
| `11327-03` | XSA-550 (`CVE-2026-142567`), upstream on 11 December 2026. |
| `11327-04` | XSA-548 (`CVE-2026-142565`), upstream on 9 December 2026. |
| `11327-05` | XSA-551 (`CVE-2026-142568`), upstream on 11 December 2026. |
| `11327-06` | XSA-542 (`CVE-2026-142563`), upstream on 3 December 2026. |

The [XSA mapping](../../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md) gives the upstream commits for all of them except `11327-02`. The patches for that one are in the [advisory XSA-552](https://xenbits.xen.org/xsa/advisory-552.html). This page makes no claim about who reported XSA-542, XSA-543, XSA-548, XSA-550, XSA-551 or XSA-552.

## Code execution: what was checked

The analysis found no way for a guest to control the instruction pointer of Xen through these Xen 4.19.6 bugs. Qubes OS 4.3.2 also blocks guests from reaching the soft-reset bug in C `xenstored`.

| Part | Verdict of the proof |
|---|---|
| Xen hypervisor (Ring -1) | Class A1 or Class C: `0` indirect calls across 18 functions, `PC_CONTROLLED = 0` before and after. |
| C `xenstored` on Qubes R4.3 | Class B: the soft-reset path is blocked between guest and dom0, and the result is `0` after the fix even standalone. |

<details>
<summary>How the code-execution checks were run</summary>

`elf_cfg_check.py` ran on `xen-syms` over `18` core functions (`22` symbols), together with `pahole -E`. [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) and [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) hold the results. They confirm `0` dynamic indirect calls or jumps:

- `11327-06/07/08` end in deterministic traps: `#NM`, a data read at `NULL+0x1e`, and a `ud2` from `BUG_ON`.
- For `11327-02`, `vcpu_time_info` is a 32-byte structure of numeric timestamps with `0` function pointers.
- `11327-05` updates only the shadow copy of the guest `regs->rip`.

In a standalone build of upstream C `xenstored`, a use-after-free on soft reset can reach `talloc_chunk::destructor` at `-0x20` (`canary_hits = 1`). On Qubes OS 4.3.2 that path is closed. `XS_INTRODUCE` requires `XS_FLAG_PRIV` and fails with `EACCES`. The Qubes `libxl` patches `0612`, `1003` and `0618` abort `domain_soft_reset_cb()` before it reaches `xs_introduce_domain()`. The proof records this as `qubes_r43_cross_boundary_PC_CONTROLLED = 0`.

The runs after the fixes cover `11327-01..09`, `h10-02` and `11327-xenstored`, plus `p1/0010,0017,0018`. All `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
```

[trace32]: ../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt
[trace33]: ../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt
[trace23]: ../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt
[qsb126]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt

Models used: finding by Gemini 4 Neon, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [review ledgers](../../verification/adversarial-review/) name the models of the audit passes.
