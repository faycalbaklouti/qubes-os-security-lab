No leads

## Why the bug-class pass found no leads

Review of `xen/common/compat/xenoprof.c:1-42` and the 32-bit compat translation it applies to `xen/common/xenoprof.c:678-962` (`compat_oprof_op_get_buffer` and `compat_xenoprof_op`) found no defect that an HVM qube, a PVH qube, a PV64 stub domain, or a driver domain can trigger under Qubes OS 4.3 defaults (`r43`).

1. **Unreachable under Qubes OS 4.3 defaults (`CONFIG_PV32=n`):**
   - `xen/include/hypercall-defs.c:269` wires `xenoprof_op` as `compat` for `pv32`, `do` for `pv64`, and `-` (`-ENOSYS`) for `hvm32`, `hvm64`, and `arm`.
   - `r43/xen/.config` sets `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_XENOPROF=y`, and leaves `CONFIG_PV32` unset (`# CONFIG_PV32 is not set`).
   - Because `CONFIG_PV32` is off, `call_handlers_pv32` is not generated in `xen/hypercall-defs.h`, `do_entry_int82` (`xen/arch/x86/pv/hypercall.c:182`) is not built, `switch_compat()` (`xen/arch/x86/include/asm/compat.h:19`) returns `-EOPNOTSUPP`, and `is_pv_32bit_domain()` (`xen/include/xen/sched.h:1135-1142`) returns constant `false`.
   - `xen/common/xenoprof.c:964` includes `compat/xenoprof.c` under `#if defined(CONFIG_COMPAT) && !defined(COMPAT)` rather than `CONFIG_PV32`, so `compat_xenoprof_op` and `compat_oprof_op_get_buffer` are compiled into `xen-syms` (`meta/r43/build/dwarf-functions.tsv:8863-8864`) as dead code with zero callers. PV64 stub domains and dom0 dispatch `__HYPERVISOR_xenoprof_op` through `call_handlers_pv64` to native `do_xenoprof_op`, and HVM/PVH domains receive `-ENOSYS`.

2. **All non-privileged compat translations match 32-bit ABI layouts:**
   - `XENOPROF_init`: `CHECK_oprof_init` (`compat/xenoprof.c:12-14`) enforces identical 72-byte, 0-padding layout between `struct xenoprof_init` and `struct compat_oprof_init`.
   - `XENOPROF_get_buffer`: `#define xenoprof_get_buffer compat_oprof_get_buffer` and `#define xenoprof_op_get_buffer compat_oprof_op_get_buffer` (`compat/xenoprof.c:16-17`) adapt the 24-byte native struct (`buf_gmaddr` at offset 16) to the 20-byte, 0-padding 32-bit compat struct (`uint64_compat_t buf_gmaddr` at offset 12), with full initialization via `copy_from_guest` before `__copy_to_guest`.
   - `XENOPROF_enable_virq` and `XENOPROF_disable_virq` take no guest pointer arguments.
   - All privileged-op translations that exist (`CHECK_TYPE(domid)` for `XENOPROF_set_active`, `CHECK_oprof_passive` for `XENOPROF_set_passive`, `#define xenoprof_arch_counter compat_oprof_arch_counter` for `XENOPROF_counter`) match their 32-bit struct layouts cleanly, and all historical XSA fixes (`XSA-146`, `XSA-151`, `XSA-152`, `XSA-313`) apply equally to the compat compilation.

## Discrepancy in `scope.tsv`

`scope.tsv` classifies `xen/common/compat/xenoprof.c` as class `G` with the reachability note `xenoprof_op (CONFIG_XENOPROF=y, r43 only): the dummy XSM allows the call (XSM_HOOK); xenoprof's own active and passive domain lists then gate each op`. That note holds for native `xen/common/xenoprof.c` (`do_xenoprof_op` via `pv64`), not for `xen/common/compat/xenoprof.c`: under Qubes OS 4.3 defaults (`CONFIG_PV32=n`), `compat_xenoprof_op` has zero callers and no domain type can reach it.

## Non-security / unreachable notes

- **Clear dom0-only / PV32-only compat bug (`XENOPROF_set_backtrace`):** When `xen/common/compat/xenoprof.c:32` includes `../xenoprof.c`, `case XENOPROF_set_backtrace:` (`xen/common/xenoprof.c:89, 930-936`) executes `copy_from_guest(&backtrace_depth, arg, 1)` where `backtrace_depth` is `static unsigned long` (8 bytes on x86_64) with no 32-bit compat translation to `compat_ulong_t` (4 bytes). Under `CONFIG_PV32=y` with a 32-bit primary profiler (PV32 dom0), this over-reads 4 adjacent guest bytes into the upper 32 bits of `backtrace_depth` (or fails with `-EFAULT` at a page boundary while still leaving the lower 4 bytes written into global `backtrace_depth`). Commit `94c8501998` added `XENOPROF_set_backtrace` without updating `compat/xenoprof.c`. This is not a security lead under the Qubes threat model because (a) `compat_xenoprof_op` is unreachable with `CONFIG_PV32=n`, (b) `XENOPROF_set_backtrace` is restricted to `xenoprof_primary_profiler` (`hardware_domain` / dom0, which is trusted and PV64 in Qubes), and (c) xenoprof was removed upstream in Xen 4.22 (commit `69e8aaf9cc`, absent from `r44` and `dev-qubes`).
- **Dead macro:** `xen/common/compat/xenoprof.c:30` (`#define xenoprof_counter compat_oprof_counter`) is unused in `xen/common/xenoprof.c` (left over from commit `b0a4c24dda` after commit `5f8a368f3b` routed `xenoprof_arch_counter` to `compat_oprof_arch_counter` in `xen/arch/x86/oprofile/xenoprof.c:58`).
- **Unchecked `struct xenoprof_ibs_counter`:** `compat_xenoprof_op` calls native `xenoprof_arch_ibs_counter` (`xen/common/xenoprof.c:945`) with no `CHECK_oprof_ibs_counter` entry in `xen/include/xlat.lst` or `compat/xenoprof.c`; benign because both `struct xenoprof_ibs_counter` and `struct compat_oprof_ibs_counter` contain six 64-bit fields (48 bytes, offsets 0, 8, 16, 24, 32, 40).
- **Upstream / `r44` / tracker comparison:** `xen/common/compat/xenoprof.c` and all xenoprof code were dropped in upstream commit `69e8aaf9cc` ("xen: Drop xenoprofile support", 5 Jan 2026) and do not exist in `r44` or `dev-qubes`. The tracker already covers `CONFIG_XENOPROF=y` on `release4.3` as a non-security hardening note (`proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/`).
