# Xen 4.19.6-6: Xen patches (`0301`, `0602`, `0606`, `1009`, `1017`, `1200`, `1202`, `1203`) in the hypervisor and its dom0 tools, fixed in one patch series

> **Upstream (checked 12 December 2026):** [`QubesOS/qubes-vmm-xen#226`](https://github.com/QubesOS/qubes-vmm-xen/pull/226) (open; patch 1011 `domctl` lock leak).

> **Second review pass (30 November 2026).** The first Xen patch described here had defects: two of its four commits did not apply on their own, the console filter could be bypassed across reads, and it changed defaults without saying so (eager FPU switching on every CPU, a CPU feature exposed to guests, extra CPU model lists). It was rebuilt as 13 commits with one change each and without those parts: [`qubes-vmm-xen-r4.3.patch`](../../patches/qubes-vmm-xen-r4.3.patch). Every spec patch applies with `--fuzz=0`, and each kept change has a test that fails before and passes after (build and test harness only, not booted). The test counts and commit list below describe the first version. Item C-05 (libxl NULL backend path) does not happen as described: a missing backend node falls back to the built path. Of the CPU items, MA-03 and MA-05 are retracted and the others have no demonstrated security impact. Ledger: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **Severity** | LOW at most, after the second review pass. |
| **Why this is not a security bulletin** | None of the eight gives a qube control of dom0 or Xen in a default Qubes 4.3 setup. Most need a feature that is off by default, dom0 access, or an already compromised helper domain. The audit report says the same: none "should be overstated as a default-config QSB". |
| **How it was proven** | Source audit of Xen 4.19.6 and the Qubes R4.3 Xen patches, plus 7 regression tests on the fixed code. No Xen build was booted and nothing was tested on affected hardware. |
| **Hostile review** | Reviewed in the second pass ([second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md)), which led to the 13-commit rebuild summarized above; no newer `patches/verified/` file replaces those 13 packaging commits. |
| **Fix** | [`patches/qubes-vmm-xen-r4.3.patch`](../../patches/qubes-vmm-xen-r4.3.patch) |

## Plain-English summary

Qubes ships Xen 4.19.6 with about 80 of its own patches on top. A source audit of that tree found five coding bugs and six gaps in the protections against CPU side-channel attacks. This page covers the eight items that the patch series fixes. The whole audit, including what is not fixed and what was checked and found sound, is summarised in [`audit/tcb/README.md`](../../audit/tcb/README.md).

## What goes wrong

| # | In plain English | Who is exposed | Rating after the second review pass |
|---|---|---|---|
| 1 | **Write-protected device registers can be overwritten.** Xen can protect part of a device's register page from writes. Because an offset is missing, every permitted write to that page lands at the start of the page instead of where it was aimed. That overwrites the start of the page even when it is the protected part, and breaks normal writes to the rest. | Only systems booted with Xen's xHCI (USB3) debug console (`console=xhci`, `dbgp=xhci`). Off by default. An earlier version of this page named `console=dbgp`, which selects the older EHCI debug console, not this code. Upstream Xen fixed this in 4.20; Qubes R4.3 still carries the older version of the patch. | Low |
| 2 | **A Qubes-only hypervisor call does not release a lock on an error path.** Two other error paths leak a reference. | Only the hardware domain (dom0) may make this call, and nothing in Qubes 4.3 calls it. | Low |
| 3 | **Heap overflow in an old code path of the dom0 toolstack library.** If the emulator in a helper domain sends a message containing a zero byte, the library miscounts its buffer and writes past the end. The same path has no size limit. | Not used by the normal Qubes 4.3 start, device and helper-domain paths, which use a newer client. The old path is still compiled into `libxenlight.so`. | Low, hardening |
| 4 | **`xl console -e` silently turns off a safety filter.** Qubes replaces escape characters in guest console output so a guest cannot send control sequences to the administrator's terminal. Choosing a custom exit key with `-e` also switches that filter off, because a `break` is missing. | A dom0 administrator who runs `xl console -e ...` or `xenconsole -e ...` on an untrusted qube. | Low |
| 5 | Retracted in the second review pass: this does not happen as described. A missing backend entry falls back to the path libxl builds itself, and a missing value needs a real read error in dom0's own xenstore. | n/a | None |
| 6 | **Intel graphics passthrough reads a value without checking that the read worked.** The check can never fail, so a short read leaves the address unset and it is used anyway. | Only with Intel graphics passthrough (`gfx_passthru`) of the integrated GPU, which Qubes does not set up. Unreachable in practice. Its test only checks the patch text. | None |
| 7 | **A compromised helper domain gets a speculative out-of-bounds read inside Xen.** Two array lookups are bounds-checked but not protected against speculative execution. | Needs an attacker who has already taken over the emulator in an HVM qube's helper domain ("stubdomain"). | Low, theoretical hardening; no security impact demonstrated |
| 8 | Xen's CPU model lists for two CPU flaws (ITS and RFDS) do not include Ice Lake client (`0x7D`), Ice Lake NNPI (`0x9D`) or Lakefield (`0x8A`) (no security impact demonstrated). | Not established | None shown |

Items 3, 7 and 8 are in upstream Xen code, not in Qubes patches, and belong upstream as well.

## Fix and how it was tested

[`patches/qubes-vmm-xen-r4.3.patch`](../../patches/qubes-vmm-xen-r4.3.patch) was rebuilt in the second pass as **13 single-change commits** on top of `qubes-vmm-xen` R4.3 (`9d37765`, `version 4.19.6-6`; re-checked on 5 December 2026: all 13 commits plus `s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch` also apply cleanly with `git am --whitespace=nowarn` onto `9a0e6ec`, `4.19.6-7`, which adds `0510-xsa543.patch` / QSB-126 to `xen.spec.in`; no newer verified file replaces these packaging commits). The historical 2-commit table below records the superseded first draft (`aca3554`/`46f6576`):

| Commit | Fixes | Qubes patch file changed |
|---|---|---|
| `aca3554` | 1 | `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` |
| `aca3554` | 2 | `1200-hypercall-XENMEM_get_mfn_from_pfn.patch` |
| `aca3554` | 4, and additionally filters 8-bit control bytes `0x80`-`0x9f` | `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` |
| `aca3554` | 6 | `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` |
| `46f6576` | 5 | `0606-libxl-do-not-require-filling-backend_domid-to-remove.patch` |
| `46f6576` | 3, 7, 8 | new `1203-security-xen-tcb-microarch-and-qmp-hardening.patch` |

Testing: `tests/test_xen_tcb_patches.py` holds 10 C ASan/UBSan tests (`--fuzz=0`). All 7 fail on the unpatched tree (`9d37765`) and all 7 pass on the patched tree (`46f6576`). This was run again while this page was written.

What those tests are, so nobody reads too much into them:

- For items 1, 2 and 3 the changed C function is extracted and compiled with `-Wall -Wextra -Werror` and AddressSanitizer plus UBSan against small stand-ins for the Xen helpers, then driven with bad input.
- For items 4 and 8 a piece of the real code is compiled and run, and the rest is checked as text.
- Items 5, 6 and 7 are checked mainly by reading the patched text.
- Nothing here builds Xen, boots it, or runs on the affected processors.

Things a maintainer should know:

- Item 1 can also be fixed by taking the upstream Xen 4.20 version of the feature.
- Item 2: the audit suggests dropping the three GVT-g patches (`1200`-`1202`) altogether if the feature is unused.
- `1203` bundles three unrelated upstream fixes in one file. Upstream would want them separate.

## Not fixed by this patch

Four side-channel gaps from the same audit remain: the branch-history clearing length on recent Intel CPUs, mitigation decisions on Intel hybrid CPUs, the missing predictor flush between dom0 and qubes on AMD Zen 1-4, and timing channels between qubes. Two of them have a boot option you can set today. See [`audit/tcb/README.md`](../../audit/tcb/README.md) and [WORKAROUNDS.md, section 15](../WORKAROUNDS.md#15-optional-cpu-side-channel-hardening-boot-options).

## Technical details

Report IDs refer to the full audit report, [`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`](../../audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md).

| # | Report ID | Location |
|---|---|---|
| 1 | C-01 | `subpage_mmio_write_emulate()`, `xen/arch/x86/mm.c:5135-5175` as patched by `0301` |
| 2 | C-02 | `get_mfn_from_pfn()` in `xen/arch/x86/mm.c`, added by `1200` |
| 3 | C-03 | `qmp_next()`, `tools/libs/light/libxl_qmp.c:436-450` |
| 4 | C-04 | `tools/xl/xl_console.c:51` and `tools/console/client/main.c:402`, from `1009` |
| 5 | C-05 | `libxl__initiate_device_generic_remove()`, `tools/libs/light/libxl_device.c`, from `0606` |
| 6 | not in the report | `libxl__grant_igd_opregion_permission()`, `tools/libs/light/libxl_pci.c`, from `1017` |
| 7 | UARCH-01 | `xen/common/ioreq.c:73-80, 870, 922` |
| 8 | UARCH-03 | `its_calculations()` and `rfds_calculations()`, `xen/arch/x86/spec_ctrl.c:1515-1550, 1950-1976` |

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class C for Ring -1 Xen (`0` indirect calls across 18 functions, `PC_CONTROLLED = 0` pre & post); Class B on Qubes R4.3 for C `xenstored` (soft-reset blocked across guest→`dom0` by `XS_FLAG_PRIV` + `libxl` `0612`/`1003`/`0618`, `0` post-fix even standalone)
- **What the proof shows:** In plain English: none of these Xen 4.19.6 hypervisor bugs lets a guest control Xen's Ring -1 instruction pointer, and Qubes OS 4.3.2 blocks guests from reaching the C `xenstored` soft-reset bug. `elf_cfg_check.py` on `xen-syms` (`18` core functions / `22` symbols) and `pahole -E` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md), [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md)) confirm **`0` dynamic indirect calls/jumps** (`11327-06/07/08` are deterministic `#NM`, `NULL+0x1e` data-read, and `ud2` `BUG_ON` traps; `11327-02` `vcpu_time_info` is a 32-byte numeric timestamp struct with `0` function pointers; `11327-05` updates shadow guest `regs->rip` only). In standalone *upstream* C `xenstored`, `talloc_chunk::destructor` at `-0x20` can be reached via soft-reset UAF (`canary_hits = 1`), **but on Qubes OS 4.3.2** `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES`) and Qubes `libxl` patches `0612`/`1003`/`0618` abort `domain_soft_reset_cb()` before `xs_introduce_domain()` (`qubes_r43_cross_boundary_PC_CONTROLLED = 0`). Post-fix (`11327-01..09`, `h10-02`, `11327-xenstored` + `p1/0010,0017,0018`), all `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-04-11327-xen-ring-minus1.md`](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md) (JSON verdict: [`lane-04-11327-xen-ring-minus1.json`](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
  ```

