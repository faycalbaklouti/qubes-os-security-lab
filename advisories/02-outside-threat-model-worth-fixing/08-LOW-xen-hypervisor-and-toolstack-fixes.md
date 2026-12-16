# <a name="xen-4196-6-xen-patches-0301-0602-0606-1009-1017-1200-1202-1203-in-the-hypervisor-and-its-dom0-tools-fixed-in-one-patch-series"></a>Xen 4.19.6-6: eight low-impact items in the hypervisor and its dom0 tools, most of them fixed by one patch series

Xen 4.19.6, as Qubes OS R4.3 ships it, has a few low-impact bugs in the hypervisor and its dom0 tools, and some gaps in its protections against CPU side-channel attacks. Users of a default Qubes OS 4.3 setup don't need to do anything. Of the eight items below, one patch series fixes six. Item 5 does not happen as described, and the series leaves item 8 out.

These bugs are not security vulnerabilities under the Qubes threat model. None of the eight gives a qube control of dom0 or Xen in a default Qubes OS 4.3 setup. Most need a feature that is off by default, dom0 access, or an already compromised helper domain. The audit report says the same: none "should be overstated as a default-config QSB". They are still worth fixing because they are in the hypervisor and its dom0 tools, which every qube's isolation rests on.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW at most, after the second review pass. |
| Threat model | Outside. Nothing here works from a qube in a default setup. |
| Shown by | Source audit, plus 24 harness tests on the patched code: 15 fail on the shipped packaging, and all 24 pass with the patch. Item 1 was also seen on the shipped Xen, booted under QEMU with a test dom0 and an emulated debug controller. Nothing was tested on affected hardware. |
| Upstream | Not sent. A related pull request, [qubes-vmm-xen#226][pr226], is open. It fixes the `domctl` lock leak in patch 1011, which is not one of the eight items. |
| Fix | [`qubes-vmm-xen-r4.3.patch`][patch], rebuilt in the second pass as 13 single-change commits. |

## Plain-English summary

Qubes OS ships Xen 4.19.6 with about 80 of its own patches on top. A source audit of that tree found five coding bugs and six gaps in the protections against CPU side-channel attacks. Seven of the eight items below come from that audit, and item 6 is not in its report. Each item says what the patch series does for it. The summary of the whole audit is in [`audit/tcb/README.md`](../../audit/tcb/README.md). It includes what is not fixed and what was checked and found sound.

## What goes wrong

Each item has its rating after the second review pass. Items 3, 7 and 8 are in upstream Xen code, not in Qubes patches, and belong upstream as well.

### 1. Writes to a shared USB debug controller can land at the wrong register

Xen can protect part of the register page of a device from writes. Because an offset is missing, a permitted write to that page lands at the start of the page instead of where it was aimed. That breaks normal writes to the rest of the page. By source reading, it can also overwrite the start of the page when that part is protected.

Only systems that share the xHCI (USB3) debug console of Xen with a guest are exposed. That needs the boot options `console=xhci` and `dbgp=xhci` with its sharing flag, all off by default. The boot proof notes that this flag, `share=yes`, is documented as debug-only and not security supported. Upstream Xen added the missing offset in 4.20.1, and 4.20.0 still lacks it. Xen 4.21 reworked this code with commit `8f36bde2b2a1`. Qubes OS R4.3 still carries an older backport of this code, with neither change. Rating: Low.

A boot test showed it on the shipped Xen 4.19.6-7 under QEMU, with a minimal test dom0 and an HVM test domain using an emulated USB3 debug controller. Under Intel VMX a permitted write landed at offset 0 of the page. A later write to a protected register then crashed the domain, and that register kept its value. Under emulated AMD SVM the domain crashed on the first permitted write, before it reached the protected register. A separate fix was written for that test. It backports `8f36bde2b2a1`, adds the offset, and passed under both Intel VMX and AMD SVM ([proof][proof-subpage]). Commit 1 of this series adds only the offset and was not booted.

### 2. A Qubes-only hypervisor call does not release a lock on an error path

On one error path the call returns without releasing a lock on the memory map of the target domain. Two other error paths leak a reference to the domain. Only the hardware domain (dom0) may make this call, and nothing in Qubes OS 4.3 calls it. Rating: Low.

### 3. Heap overflow in an old code path of the dom0 toolstack library

If the emulator in a helper domain sends a message containing a zero byte, the library miscounts its buffer and writes past the end. The same path has no size limit.

The normal Qubes OS 4.3 start, device and helper-domain paths don't use this path. They use a newer client. The old path is still compiled into `libxenlight.so`. Rating: Low, hardening.

### 4. `xl console -e` silently turns off a safety filter

Qubes OS replaces escape characters in guest console output so a guest cannot send control sequences to the administrator's terminal. Choosing a custom exit key with `-e` also switches that filter off, because a `break` is missing.

This exposes a dom0 administrator who runs `xl console -e ...` or `xenconsole -e ...` on an untrusted qube. Rating: Low.

### 5. Does not happen as described: the libxl backend path

A missing backend entry falls back to the path libxl builds itself, and a missing value needs a real read error in the xenstore of dom0 itself. Rating: None.

### 6. Intel graphics passthrough reads a value without checking that the read worked

The check can never fail, so a short read leaves the address unset and it is used anyway.

This applies only with Intel graphics passthrough (`gfx_passthru`) of the integrated GPU, which Qubes OS does not set up. It is unreachable in practice. The test of the first draft only checked the patch text. The rebuilt series tests the behavior. Rating: None.

### 7. Two array lookups in Xen lack protection against speculative execution

The lookups are bounds-checked, but not protected against speculative execution.

This needs an attacker who has already taken over the emulator in an HVM qube's helper domain ("stubdomain"). Rating: Low, theoretical hardening. No security impact was demonstrated.

### 8. Two CPU model lists are incomplete

The CPU model lists in Xen for the ITS and RFDS flaws do not include three models: Ice Lake client `0x7D`, Ice Lake NNPI `0x9D` and Lakefield `0x8A`. No security impact was demonstrated, and who is exposed is not established. Rating: None shown.

## Fix and how it was tested

[`patches/qubes-vmm-xen-r4.3.patch`][patch] was rebuilt in the second pass as **13 single-change commits** on top of `qubes-vmm-xen` R4.3 (`9d37765`, `version 4.19.6-6`). Every spec patch applies with `--fuzz=0`, and each kept change has a test that fails before and passes after. That is build and test harness only. None of these commits was booted.

| Item | In the patch series |
|---|---|
| 1 | Commit 1: the upstream offset fix `38d07809794e`, as the new patch `0308` |
| 2 | Commits 8 and 9, in patch `1200` |
| 3 | Commits 11 and 12: the new patches `0634` and `0635` |
| 4 | Commit 6, in patch `1009` |
| 5 | Not as described. Commits 3 to 5 fix three related defects in patch `0606`. |
| 6 | Commit 7, in patch `1017` |
| 7 | Commit 13: the new patch `0636`, hardening only |
| 8 | Left out: no upstream or in-tree source supports the change |

Commits 2 and 10 fix two `libvchan` defects that are not items on this page, in patch `0602` and in the new patch `0633`. The series does not touch patches `0301`, `1202` or `1203`. The [rebuild record](../../verification/adversarial-review/second-pass/patch-evidence/qubes-vmm-xen-r4.3/summary.md) lists every commit with its test and logs.

Each test takes the real function or file from the patched tree and compiles it against small stand-ins, with the warning flags of the package plus `-Werror`, AddressSanitizer and UBSan. It then checks the behavior. The test for patch `0636` checks the generated machine code instead. On the shipped packaging 15 of the 24 tests fail, and the other 9 check the normal path. With the series all 24 pass. The maintainer of this repository re-ran them on 30 November 2026 with the same result ([re-runs](../../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)). Every commit also passes the package `%prep` step and builds the hypervisor and the touched tools.

It was re-checked on 5 December 2026 against `9a0e6ec`, version 4.19.6-7, which adds `0510-xsa543.patch` for QSB-126 to `xen.spec.in`. All 13 commits apply cleanly there with `git am --whitespace=nowarn`. So does [`s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch`](../../patches/verified/saturation/s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch). No newer verified file replaces these packaging commits.

Two notes for a maintainer. For item 2, the audit suggests dropping the three GVT-g patches (`1200`-`1202`) altogether if the feature is unused. For item 1, the series also leaves out the upstream fix `8dbd9966f82f`, which limits the sub-page access length.

<details>
<summary>The superseded first draft: its commits, its tests and what they checked</summary>

The first draft had 4 commits: `aca3554`, `46f6576`, `2511303` and `d635c94`. Its second commit failed in the package `%prep` step, so the third did not apply either.

Commit `aca3554` changed four Qubes patch files. `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` fixes item 1. `1200-hypercall-XENMEM_get_mfn_from_pfn.patch` fixes item 2. `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` fixes item 4, and additionally filters 8-bit control bytes `0x80`-`0x9f`. `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` fixes item 6.

Commit `46f6576` changed `0606-libxl-do-not-require-filling-backend_domid-to-remove.patch` for item 5. It also added the new `1203-security-xen-tcb-microarch-and-qmp-hardening.patch` for items 3, 7 and 8. `d635c94` also turned on eager FPU switching on every CPU and exposed a CPU feature to guests (see [Corrections to this page](#corrections-to-this-page)).

The first draft came with `tests/test_xen_tcb_patches.py`, 10 tests. An earlier version of this page said that 7 of them fail on the unpatched tree `9d37765` and pass on `46f6576`. The second review pass re-ran them: all 10 fail on `9d37765` and all 10 pass on `d635c94`, and 3 of them only check the patch text. The rebuilt series replaces that file with one test file per area.

What those old tests were:

| Items | How they were checked |
|---|---|
| 1, 2 and 3 | The changed C function is extracted and compiled with `-Wall -Wextra -Werror` and AddressSanitizer plus UBSan against small stand-ins for the Xen helpers, then driven with bad input. |
| 4 and 8 | A piece of the real code is compiled and run, and the rest is checked as text. |
| 5, 6 and 7 | Checked mainly by reading the patched text. |

Nothing here builds Xen, boots it, or runs on the affected processors.

The first draft bundled several changes in `1203`. The rebuilt series keeps its `libvchan` change as `0633`, item 3 as `0634` and `0635`, and item 7 as `0636`. It drops the default changes and the CPU model lists of item 8.

</details>

## Not fixed by this patch

Four side-channel gaps from the same audit remain. Two concern Intel CPUs: the branch-history clearing length on recent models and mitigation decisions on hybrid models. The other two are the missing predictor flush between dom0 and qubes on AMD Zen 1-4 and timing channels between qubes. Two of them have a boot option you can set now. See [`audit/tcb/README.md`](../../audit/tcb/README.md) and [WORKAROUNDS.md, section 15](../WORKAROUNDS.md#15-optional-cpu-side-channel-hardening-boot-options).

A related upstream request about the default Xen mitigations is [qubes-issues#11369](https://github.com/QubesOS/qubes-issues/issues/11369), which is open.

## Technical details

The fold lists the code location of each item. Seven of the eight also have an ID in the full audit report, [`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`](../../audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md).

<details>
<summary>Code locations of the eight items, with the report IDs where they exist</summary>

The numbers are the item numbers above.

1. C-01: `subpage_mmio_write_emulate()`, `xen/arch/x86/mm.c:5135-5175` as patched by `0301`
2. C-02: `get_mfn_from_pfn()` in `xen/arch/x86/mm.c`, added by `1200`
3. C-03: `qmp_next()`, `tools/libs/light/libxl_qmp.c:436-450`
4. C-04: `tools/xl/xl_console.c:51` and `tools/console/client/main.c:402`, from `1009`
5. C-05: `libxl__initiate_device_generic_remove()`, `tools/libs/light/libxl_device.c`, from `0606`
6. Not in the report: `libxl__grant_igd_opregion_permission()`, `tools/libs/light/libxl_pci.c`, from `1017`
7. UARCH-01: `xen/common/ioreq.c:73-80, 870, 922`
8. UARCH-03: `its_calculations()` and `rfds_calculations()`, `xen/arch/x86/spec_ctrl.c:1515-1550, 1950-1976`

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a guest could take over the Ring -1 instruction pointer (`RIP`) of Xen through the Xen 4.19.6 hypervisor bugs checked with this page. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). In the same check, Qubes OS 4.3.2 kept guests from reaching the soft-reset bug in the C `xenstored`. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

`elf_cfg_check.py` on `xen-syms` (`18` core functions / `22` symbols) and `pahole -E` found `0` dynamic indirect calls or jumps. The mechanism proofs are [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) and [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md).

`11327-06/07/08` are deterministic `#NM`, `NULL+0x1e` data-read, and `ud2` `BUG_ON` traps. In `11327-02`, `vcpu_time_info` is a 32-byte numeric timestamp struct with `0` function pointers. `11327-05` updates the shadow guest `regs->rip` only.

In the standalone upstream C `xenstored`, `talloc_chunk::destructor` at `-0x20` can be reached via the soft-reset use-after-free (`canary_hits = 1`). On Qubes OS 4.3.2, `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES`). The Qubes `libxl` patches `0612`/`1003`/`0618` also abort `domain_soft_reset_cb()` before `xs_introduce_domain()` (`qubes_r43_cross_boundary_PC_CONTROLLED = 0`).

After the fixes (`11327-01..09`, `h10-02`, `11327-xenstored` + `p1/0010,0017,0018`), all `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class C for Ring -1 Xen: `0` indirect calls across 18 functions, and `PC_CONTROLLED = 0` before and after the fix. For the C `xenstored` it is Class B on Qubes R4.3. Soft reset is blocked across the guest to `dom0` boundary by `XS_FLAG_PRIV` + `libxl` `0612`/`1003`/`0618`, and the result is `0` after the fix even standalone.

The proof is [`lane-04-11327-xen-ring-minus1.md`](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The first Xen patch had defects and was rebuilt as 13 commits with one change each. Two of its four commits did not apply on their own, and the console filter could be bypassed across reads. |
| 30 November 2026 | The first patch also changed defaults without saying so: eager FPU switching on every CPU, a CPU feature exposed to guests, and extra CPU model lists. The rebuilt patch leaves those parts out. |
| 30 November 2026 | Item 5, the libxl NULL backend path, does not happen as described: a missing backend node falls back to the built path. |
| 30 November 2026 | Two of the CPU side-channel items of the audit are retracted. The others have no demonstrated security impact. |
| 15 December 2026 | The page still described the first draft. It said that one series fixes all eight items, listed patches `0301`, `1202` and `1203`, and repeated a test count that the second review pass had refuted. It now describes the rebuilt series: it fixes six items, leaves item 8 out, and does not touch `1202`. |
| 15 December 2026 | The page said that no Xen build was booted. A boot test of the shipped Xen 4.19.6-7 under QEMU had shown item 1 and tested a separate fix. The commits of this series were not booted. |
| 15 December 2026 | Item 1 said that upstream Xen fixed it in 4.20. Xen 4.20.0 still lacks the offset, 4.20.1 adds it, and Xen 4.21 reworked the code with `8f36bde2b2a1`. |

An earlier version of this page named `console=dbgp` for item 1. That option selects the older EHCI debug console, not this code.

## Review records

<details>
<summary>The second-pass review and its ledger rows (links)</summary>

The second review pass reviewed this page: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). It led to the 13-commit rebuild. No newer `patches/verified/` file replaces those 13 packaging commits. The sweep of this folder in that pass, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), checked every item of this page under "Advisory 01". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

In the ledger, item 5 is C-05. Of the CPU items, MA-03 and MA-05 are retracted.

</details>

[pr226]: https://github.com/QubesOS/qubes-vmm-xen/pull/226
[proof-subpage]: ../../proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm/README.md
[patch]: ../../patches/qubes-vmm-xen-r4.3.patch

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
