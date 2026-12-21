# Findings: X44-0269 (`xen/arch/x86/cpu/mcheck/mce.h:1-248`, `xen/arch/x86/cpu/mcheck/mce_amd.c:1-342`)

No leads.

## Why the Bug-Class Pass Found Nothing

Across all 14 compiled functions in chunk `X44-0269`, only 3 functions in `mce.h` are reachable at runtime by an untrusted HVM/PVH qube, PV64 stub domain, or driver domain under Qubes OS defaults: `mce_vendor_bank_msr()` (`mce.h:138-163`), `mce_bank_msr()` (`mce.h:165-172`), and `vmce_has_lmce()` (`mce.h:174-177`). All three are small read-only inline predicates invoked from `guest_rdmsr()`/`guest_wrmsr()` (`xen/arch/x86/msr.c:165,222,542`) and `vmce_rdmsr()`/`vmce_wrmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:206,221,335,344`) on `v == current`.

- For bounds, overflow, speculative indexing, guest memory copies, and uninitialised output (classes a, b, c, i), `mce_bank_msr()` and `mce_vendor_bank_msr()` mask `v->arch.vmce.mcg_cap` with `MCG_CAP_COUNT` (`0xffULL`), keeping upper bounds within `[0x280, 0x37f]` (`MCx_CTL2`) and `[0x400, 0x7fc]` (`MCx_CTL`) with strict `<` checks and no overflow. Neither file indexes any array with guest-controlled data, accesses guest handles or guest memory, or copies structures to untrusted guests.
- For locking, reference counts, error paths, continuations, assertions, compat/mode differences, XSM, and XSA history (classes d, e, f, g, h, j, k, l), `mce_bank_msr()` and `mce_vendor_bank_msr()` run under `cur->arch.vmce.lock`, and `vmce_has_lmce()` performs a single aligned 64-bit bit-test on `v->arch.vmce.mcg_cap & MCG_LMCE_P`. Neither file touches reference counts, continuations, or guest-reachable loops, and `mce.h` has no `ASSERT`/`BUG`/`panic` paths. `do_mca()` (`mce.c:1362`) enforces `xsm_do_mca(XSM_PRIV)` before `copy_from_guest()`, blocking all non-dom0 callers from `mca_rdmsr()` and all AMD host `#MC` callbacks. `xsa-history.tsv` records zero XSAs for `mce.h` and `mce_amd.c`.

The remaining 11 functions (`mca_rdmsr` in `mce.h` and all 10 functions in `mce_amd.c`) are unreachable by untrusted guests, stub domains, or driver domains under Qubes defaults.

## `scope.tsv` Reachability Check

- `xen/arch/x86/cpu/mcheck/mce.h` (class `G`): accurate. `guest_rdmsr()` calls `vmce_has_lmce()`, and `vmce_rdmsr()`/`vmce_wrmsr()` call `mce_bank_msr()` -> `mce_vendor_bank_msr()` for HVM, PVH, and PV64 stub-domain guests. `mca_rdmsr()` is host-MCE/dom0-only.
- `xen/arch/x86/cpu/mcheck/mce_amd.c` (class `G`): **inaccurate at runtime**. `scope.tsv` states that `vmce_amd_rdmsr()` and `vmce_amd_wrmsr()` handle a qube's machine-check bank MSRs from `vmce.c`. Although `bank_mce_rdmsr()` (`vmce.c:152`) and `bank_mce_wrmsr()` (`vmce.c:287`) contain static calls to them in their `default:` branches on AMD/Hygon, those branches are unreachable at runtime:
  1. The only callers of `vmce_rdmsr()`/`vmce_wrmsr()` are `guest_rdmsr()` (`msr.c:216-224`) and `guest_wrmsr()` (`msr.c:538-544`), which dispatch only `MSR_P5_MC_ADDR`/`MSR_P5_MC_TYPE` (read only), `0x179..0x17b`, `0x280..0x29f`, `0x400..0x47f`, and `0x4d0` — not `MSR_F10_MC4_MISC1..3` (`0xc0000408..0xc000040a`).
  2. `0x179..0x17b` and `0x4d0` are handled before `mce_bank_msr()`.
  3. On AMD and Hygon, `mce_vendor_bank_msr()` (`mce.h:153-162`) returns `0` for `MSR_P5_MC_ADDR`, `MSR_P5_MC_TYPE`, and `0x280..0x29f`, so `mce_bank_msr()` returns `0` and `bank_mce_rdmsr()`/`bank_mce_wrmsr()` are never entered for those MSRs.
  4. For every MSR in `0x400..0x47f`, `msr & (-MSR_IA32_MC0_CTL | 3)` equals one of `0x400..0x403`, matching an explicit `case` in `bank_mce_rdmsr()`/`bank_mce_wrmsr()` (`vmce.c:99,239`) and never entering `default:`.
  5. Even if `vmce_amd_rdmsr()`/`vmce_amd_wrmsr()` were reached, they are trivial no-op/RAZ stubs (`*val = 0; return 1;` and `mce_printk(MCE_VERBOSE, ...); return 1;`).
  6. All other 8 functions in `mce_amd.c` are host CPU boot/S3-resume or host hardware `#MC`/dom0-only `do_mca` callbacks. Thus `mce_amd.c` is effectively class `D0`/`BOOT` at runtime, not `G`.

## Non-Security Host/Boot/dom0-Only Observations

These defects are strictly unreachable by untrusted guests, stub domains, or driver domains under the Qubes OS threat model and are therefore not security leads; they are noted here per the clear-bug rule:

1. Wrong MSR written when enabling AMD PPIN (`xen/arch/x86/cpu/mcheck/mce_amd.c:325-332`, `amd_mcheck_init`): line 325 reads `MSR_AMD_PPIN_CTL` (`0xc00102f0U`), line 330 writes Intel's `MSR_PPIN_CTL` (`0x0000004e`) via `wrmsr_safe(MSR_PPIN_CTL, val | PPIN_ENABLE)` instead of `MSR_AMD_PPIN_CTL`, and line 331 re-reads `MSR_AMD_PPIN_CTL`. Introduced in upstream commit `dea5d6dd05` ("x86: include the PPIN in MCE records when available") and still present in `r43`, `r44`, and upstream `QubesOS/xen` `dev-qubes`. Because `wrmsr_safe()` absorbs `#GP`, it does not crash the host, but AMD PPIN stays disabled if firmware leaves it disabled and unlocked.
2. Host panic on non-compound AMD MCA error codes (`xen/arch/x86/cpu/mcheck/mce_amd.c:100,113-114,139-140`, `mc_ec2type`, `mc_amd_recoverable_scan`, `mc_amd_addrcheck`): `mc_ec2type()` hits `BUG()` if `MCi_STATUS[15:0]` has none of `MC_EC_BUS_TYPE`/`MC_EC_MEM_TYPE`/`MC_EC_TLB_TYPE` set (e.g., unclassified/timer/internal parity errors), and both callers truncate `MCi_STATUS_MSEC` into `uint16_t`. Host hardware `#MC` / dom0-only `do_mca`; already reported upstream on `xen-devel` (2026-10 to 2026-12, AMD Zen 3).
3. Non-safe MSR reads in `amd_f10_handler()` (`mce_amd.c:237-239,300`): `amd_mcheck_init()` registers `k10_callbacks` (including `amd_f10_handler`) for all AMD/Hygon families `!= 0xf`, and `amd_f10_handler()` reads `MSR_F10_MC4_MISC1..3` via `mca_rdmsr()` (`rdmsrl`, non-safe) on bank-4 `VAL|MISCV` host `#MC` events. Host `#MC` / dom0-only.
