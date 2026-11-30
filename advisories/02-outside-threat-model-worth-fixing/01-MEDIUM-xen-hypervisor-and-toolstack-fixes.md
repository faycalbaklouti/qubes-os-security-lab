# Xen 4.19.6-6: Xen patches (`0301`, `0602`, `0606`, `1009`, `1017`, `1200`, `1202`, `1203`) in the hypervisor and its dom0 tools, fixed in one patch series

> **Second review pass (30 November 2026).** The Xen patch described here is **withdrawn for repair** ([WITHDRAWN.md](../../patches/WITHDRAWN.md)). Two of its four commits did not apply on their own, the console filter could be bypassed across reads, and it changed defaults without saying so (eager FPU switching on every CPU, a CPU feature exposed to guests, extra CPU model lists). The test counts and commit list below are out of date. Item C-05 (libxl NULL backend path) does not happen as described: a missing backend node falls back to the built path. Of the CPU items, MA-03 and MA-05 are retracted and the others have no demonstrated security impact. Ledger: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **Severity** | MEDIUM at most. Ratings below are the audit's own. |
| **Why this is not a security bulletin** | None of the eight gives a qube control of dom0 or Xen in a default Qubes 4.3 setup. Most need a feature that is off by default, dom0 access, or an already compromised helper domain. The audit report says the same: none "should be overstated as a default-config QSB". |
| **How it was proven** | Source audit of Xen 4.19.6 and the Qubes R4.3 Xen patches, plus 7 regression tests on the fixed code. No Xen build was booted and nothing was tested on affected hardware. |
| **Hostile review** | Not yet. This audit finished after the three hostile reviews in [`verification/`](../../verification/). |
| **Fix** | [`patches/qubes-vmm-xen-r4.3.patch`](../../patches/WITHDRAWN.md) |

## Plain-English summary

Qubes ships Xen 4.19.6 with about 80 of its own patches on top. A source audit of that tree found five coding bugs and six gaps in the protections against CPU side-channel attacks. This page covers the eight items that the patch series fixes. The whole audit, including what is not fixed and what was checked and found sound, is summarised in [`audit/tcb/README.md`](../../audit/tcb/README.md).

## What goes wrong

| # | In plain English | Who is exposed | Audit rating |
|---|---|---|---|
| 1 | **Write-protected device registers can be overwritten.** Xen can protect part of a device's register page from writes. Because an offset is missing, every permitted write to that page lands at the start of the page instead of where it was aimed. That overwrites the start of the page even when it is the protected part, and breaks normal writes to the rest. | Only systems booted with Xen's USB3 debug console (`console=dbgp`, `dbgp=xhci`). Off by default. Upstream Xen fixed this in 4.20; Qubes R4.3 still carries the older version of the patch. | Medium when enabled |
| 2 | **A Qubes-only hypervisor call can hang the host.** On an error path it returns without releasing a lock. The next change to that qube's memory map, or its shutdown, then hangs. Two other error paths leak a reference. | Only the hardware domain (dom0) may make this call. A guest could reach it only through the experimental Intel GVT-g graphics sharing. | Medium, conditional |
| 3 | **Heap overflow in an old code path of the dom0 toolstack library.** If the emulator in a helper domain sends a message containing a zero byte, the library miscounts its buffer and writes past the end. The same path has no size limit. | Not used by the normal Qubes 4.3 start, device and helper-domain paths, which use a newer client. The old path is still compiled into `libxenlight.so`. | Medium, hardening |
| 4 | **`xl console -e` silently turns off a safety filter.** Qubes replaces escape characters in guest console output so a guest cannot send control sequences to the administrator's terminal. Choosing a custom exit key with `-e` also switches that filter off, because a `break` is missing. | A dom0 administrator who runs `xl console -e ...` or `xenconsole -e ...` on an untrusted qube. | Low |
| 5 | **`xl` or `libvirtd` can crash when a device's backend entry is missing.** A missing value is used without a check. | dom0 only. A guest cannot cause it. | Low |
| 6 | **Intel graphics passthrough reads a value without checking that the read worked.** The check can never fail, so a short read leaves the address unset and it is used anyway. | Systems that pass the Intel integrated GPU to a qube. | Not rated in the audit report |
| 7 | **A compromised helper domain gets a speculative out-of-bounds read inside Xen.** Two array lookups are bounds-checked but not protected against speculative execution. | Needs an attacker who has already taken over the emulator in an HVM qube's helper domain ("stubdomain"). | Medium, defence in depth |
| 8 | **Xen tells qubes that some Intel CPUs are immune to two CPU flaws when they are not.** Linux inside the qubes then turns its own protection off. | Machines with Ice Lake client (model `0x7D`), Ice Lake NNPI (`0x9D`) or Lakefield (`0x8A`) processors. | Medium |

Items 3, 7 and 8 are in upstream Xen code, not in Qubes patches, and belong upstream as well.

## Fix and how it was tested

[`patches/qubes-vmm-xen-r4.3.patch`](../../patches/WITHDRAWN.md) is two commits on top of `qubes-vmm-xen` R4.3 at `version 4.19.6-6` (`9d37765`):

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

Four side-channel gaps from the same audit remain: the branch-history clearing length on recent Intel CPUs, mitigation decisions on Intel hybrid CPUs, the missing predictor flush between dom0 and qubes on AMD Zen 1-4, and timing channels between qubes. Two of them have a boot option you can set today. See [`audit/tcb/README.md`](../../audit/tcb/README.md) and [WORKAROUNDS.md, section 6](../WORKAROUNDS.md#6-optional-cpu-side-channel-hardening-boot-options).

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
