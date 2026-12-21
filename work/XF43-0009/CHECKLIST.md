# Bug-Class Checklist — X43-0009 (`xen/common/compat/xenoprof.c:1-42`, tree `r43`)

Scope: `xen/common/compat/xenoprof.c:1-42` and the 32-bit compat translation it implies when including `xen/common/xenoprof.c:678-962` (`compat_oprof_op_get_buffer` and `compat_xenoprof_op`) plus the native/compat helpers those two functions invoke in `r43`.

## a. Sizes, counts, and indices from a guest
- Checked `ret_t` (`xen/common/compat/xenoprof.c:8`, `#define ret_t int`) against `xen/include/hypercall-defs.c:77` (`rettype: compat int`) and `int ret = 0` at `xen/common/xenoprof.c:726`. Both native and compat assign `u32 ibs_caps` (`XENOPROF_get_ibs_caps`, line 950) into `int ret`.
- Checked `op` bounds at `xen/common/xenoprof.c:729` (`(op < 0) || (op > XENOPROF_last_op)` where `XENOPROF_last_op == 17`).
- Checked struct sizes and field offsets by regenerating `compat/xenoprof.h` and `compat/.xlat/xenoprof.h` from `r43` and compiling layout probes:
  - `xenoprof_init` vs `compat_oprof_init`: 72 bytes (align 4) vs 72 bytes (align 4), checked by `CHECK_oprof_init` (`compat/xenoprof.c:12-14`).
  - `xenoprof_get_buffer` vs `compat_oprof_get_buffer`: 24 bytes (align 8, `buf_gmaddr` at offset 16) vs 20 bytes (align 4, `uint64_compat_t buf_gmaddr` at offset 12), translated by `#define xenoprof_get_buffer compat_oprof_get_buffer` (`compat/xenoprof.c:16`) and `#define xenoprof_op_get_buffer compat_oprof_op_get_buffer` (`compat/xenoprof.c:17`).
  - `xenoprof_counter` vs `compat_oprof_counter`: 48 bytes (align 8) vs 40 bytes (align 4), translated via `#define xenoprof_arch_counter compat_oprof_arch_counter` (`compat/xenoprof.c:18`) into `xen/arch/x86/oprofile/xenoprof.c:58-75`.
  - `domid_t` vs `domid_compat_t`: 2 bytes (`uint16_t`), checked by `CHECK_TYPE(domid)` (`compat/xenoprof.c:20-24`).
  - `xenoprof_passive` vs `compat_oprof_passive`: 24 bytes (align 8) vs 24 bytes (align 4), field offsets 0, 4, 8, 12, 16 identical, checked by `CHECK_oprof_passive` (`compat/xenoprof.c:26-28`).
  - `xenoprof_ibs_counter` vs `compat_oprof_ibs_counter`: 48 bytes (align 8) vs 48 bytes (align 4), six 64-bit fields at offsets 0, 8, 16, 24, 32, 40; no `CHECK_oprof_ibs_counter` exists in `xen/include/xlat.lst` or `compat/xenoprof.c`.
  - `xenoprof_buf` vs `compat_oprof_buf` (64B vs 60B) and `event_log` vs `compat_event_log` (16B vs 12B): selected dynamically in `alloc_xenoprof_struct()` (`xen/common/xenoprof.c:272-279`) using `is_pv_32bit_domain()`.
- Checked `XENOPROF_set_backtrace` (`xen/common/xenoprof.c:89, 930-936`): `backtrace_depth` is `static unsigned long` (8 bytes on x86_64 Xen). `compat/xenoprof.c` defines no 32-bit translation for `XENOPROF_set_backtrace`, so `compat_xenoprof_op` calls `copy_from_guest(&backtrace_depth, arg, 1)` reading 8 bytes instead of 4 bytes (`compat_ulong_t`) from a 32-bit caller. `XENOPROF_set_backtrace` is outside `NONPRIV_OP(op)` (dom0-only) and `compat_xenoprof_op` is unreachable under `CONFIG_PV32=n`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `xen/common/compat/xenoprof.c:1-42` and the included `xen/common/xenoprof.c:678-962`.
- `compat/xenoprof.c` contains no array indexing. In `compat_xenoprof_op`, `op` is range-checked (`0 <= op <= 17`) before `switch ( op )` (`xenoprof.c:729, 747`), with no guest-indexed table lookups in lines 678-962.
- Checked `compat_oprof_arch_counter` (`xen/arch/x86/oprofile/xenoprof.c:65`, chunk X43-0006): bounds check `counter.ind >= OP_MAX_COUNTER` precedes `counter_config[counter.ind]`, gated behind dom0-only `XENOPROF_counter` and unreachable under `CONFIG_PV32=n`.
- Leads: none.

## c. Guest memory double fetch, copy helpers, and handle validation
- Checked all guest copy sites reached from `compat_xenoprof_op`:
  - `xenoprof_op_init` (`xen/common/xenoprof.c:652, 671`): single `copy_from_guest` (72B) and matching `__copy_to_guest` (72B) on the same handle.
  - `compat_oprof_op_get_buffer` (`xen/common/xenoprof.c:684, 716`): single `copy_from_guest` (20B) and matching `__copy_to_guest` (20B) on the same handle.
  - `XENOPROF_set_active` (`xen/common/xenoprof.c:782`): single `copy_from_guest` of `domid_t` (2B).
  - `add_passive_list` (`xen/common/xenoprof.c:473, 509`): single `copy_from_guest` (24B) and matching `__copy_to_guest` (24B) on the same handle.
  - `compat_oprof_arch_counter` (`xen/arch/x86/oprofile/xenoprof.c:62`): single `copy_from_guest` (40B).
  - `XENOPROF_set_backtrace` (`xen/common/xenoprof.c:934`): single `copy_from_guest` (8B directly into global `backtrace_depth`, no 32-bit width translation).
  - `xenoprof_arch_ibs_counter` (`xen/arch/x86/oprofile/xenoprof.c:42`): single `copy_from_guest` (48B).
- Checked `copy_from_guest_pv` / `__copy_to_guest_pv` and `access_ok` (`xen/arch/x86/usercopy.c`, `xen/arch/x86/include/asm/x86_64/uaccess.h:47-66`, `xen/arch/x86/include/asm/config.h:246-267`): in PV32 (`call_handlers_pv32`), `arg` is zero-extended from 32-bit `%ecx`; addresses in `HYPERVISOR_COMPAT_VIRT_START(d)..0xFFE00000` map only the read-only compat M2P table, and `0xFFE00000..0xFFFFFFFF` is unmapped in the guest L2, so writes fault via `_ASM_EXTABLE`. No double fetches found.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked locking in `compat_xenoprof_op` (`xen/common/xenoprof.c:745, 955`): acquires and releases `xenoprof_lock` identically to native `do_xenoprof_op`.
- Checked `compat/xenoprof.c` macros for any effect on locking, RCU, or domain teardown (`free_xenoprof_pages` in `xen/common/domain.c:1210`): none of the macros in `compat/xenoprof.c:1-42` alter locking, RCU lifetimes, or teardown paths.
- Leads: none.

## e. Reference counts
- Checked all domain and page reference count operations reachable from `compat_xenoprof_op` (`get_domain_by_id`/`put_domain` in `add_active_list`/`reset_active`/`add_passive_list`/`reset_passive_list`, `share_xenoprof_page_with_guest`/`unshare_xenoprof_page_with_guest`).
- None of the macros in `compat/xenoprof.c:1-42` modify reference-counting logic; behavior is identical to native `xen/common/xenoprof.c` (chunk X43-0013).
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `XENOPROF_set_backtrace` (`xen/common/xenoprof.c:934`): `copy_from_guest(&backtrace_depth, arg, 1)` writes directly to the static global `backtrace_depth`; on a partial fault (such as a 32-bit guest placing a 4-byte `unsigned long` at offset `0xffc` before an unmapped page), `copy_from_guest_ll` (`xen/arch/x86/usercopy.c:48-55`) zeroes the unfetched upper bytes and leaves the newly copied lower bytes in `backtrace_depth` while returning `-EFAULT`. Dom0-only and unreachable under `CONFIG_PV32=n`.
- Checked `compat_oprof_op_get_buffer` error paths (`xen/common/xenoprof.c:684-716`) and `XENOPROF_get_buffer` (`xenoprof.c:755-762`): identical to native `xenoprof_op_get_buffer` / `do_xenoprof_op` (chunk X43-0013).
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `xen/common/compat/xenoprof.c:1-42` and `xen/common/xenoprof.c:678-962` for `hypercall_create_continuation`, `hypercall_xlat_continuation`, or guest-controlled loop bounds.
- Neither `compat_xenoprof_op` nor `compat_oprof_op_get_buffer` creates or translates hypercall continuations. Loop bounds in called helpers are bounded by `d->max_vcpus`, `npages <= MAX_OPROF_SHARED_PAGES` (32), `adomains <= MAX_OPROF_DOMAINS` (25), and `pdomains <= MAX_OPROF_DOMAINS` (25).
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked `xen/common/compat/xenoprof.c:1-42`: `CHECK_oprof_init`, `CHECK_TYPE(domid)`, and `CHECK_oprof_passive` expand only to compile-time `BUILD_BUG_ON` checks (`xen/include/xen/compat.h:122-153`).
- Checked runtime assertions reachable from `compat_xenoprof_op`: `BUG_ON(page_get_owner(page) != current->domain)` in `unshare_xenoprof_page_with_guest` (`xenoprof.c:218`) and `BUG_ON(page_get_owner(maddr_to_page(maddr)) != d)` in `xenoprof_shared_gmfn_with_guest` (`xenoprof.c:231`). Both are shared with native `xen/common/xenoprof.c`; `compat_xenoprof_op` is only wired to `pv32` (`!paging_mode_translate`), and `CONFIG_PV32` is disabled in `r43`.
- Leads: none.

## i. Data copied to guest with uninitialized padding or partial structures
- Checked all three copy-to-guest structs reachable from `compat_xenoprof_op`:
  - `struct compat_oprof_get_buffer` (`compat_oprof_op_get_buffer`, `xenoprof.c:680-716`): 20 bytes (`int32_t max_samples, nbuf, bufsize; uint64_compat_t buf_gmaddr;`), 0 padding bytes, initialized by `copy_from_guest` before `__copy_to_guest`.
  - `struct xenoprof_init` (`xenoprof_op_init`, `xenoprof.c:649-671`): 72 bytes (`int32_t num_events, is_primary; char cpu_type[64];`), 0 padding bytes, initialized by `copy_from_guest` before `strlcpy` and `__copy_to_guest`.
  - `struct xenoprof_passive` (`add_passive_list`, `xenoprof.c:465-509`): 24 bytes with 2 padding bytes after `uint16_t domain_id`, initialized in full by `copy_from_guest` before `__copy_to_guest` (padding holds guest-supplied bytes).
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH; other vCPUs
- Checked hypercall dispatch wiring in `r43`:
  - `xen/include/hypercall-defs.c:216-225, 269`: `xenoprof_op` is `compat` for `pv32`, `do` for `pv64`, and `-` for `hvm32`, `hvm64`, and `arm`.
  - `r43/xen/.config`: `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_XENOPROF=y`.
  - Regenerated `xen/hypercall-defs.h` from `r43`: `compat_xenoprof_op` has a prototype (line 29) but zero call sites in `call_handlers_pv64`, `call_handlers_hvm32`, or `call_handlers_hvm64`. `do_entry_int82` (`xen/arch/x86/pv/hypercall.c:182`) is excluded by `#ifdef CONFIG_PV32`, `switch_compat()` (`xen/arch/x86/include/asm/compat.h:19`) returns `-EOPNOTSUPP`, and `is_pv_32bit_domain()` (`xen/include/xen/sched.h:1135-1142`) returns constant `false`.
  - `xen/common/xenoprof.c:964` guards `#include "compat/xenoprof.c"` with `#if defined(CONFIG_COMPAT) && !defined(COMPAT)` instead of `CONFIG_PV32`, so `compat_xenoprof_op` and `compat_oprof_op_get_buffer` are compiled into `xen-syms` (`meta/r43/build/dwarf-functions.tsv:8863-8864`) despite having zero callers.
  - Checked `scope.tsv` for `xen/common/compat/xenoprof.c`: `scope.tsv` lists class `G` with the generic `xenoprof_op` reachability note, whereas only native `do_xenoprof_op` is reachable (from PV64 domains); `xen/common/compat/xenoprof.c` is unreachable under Qubes OS 4.3 defaults.
- Checked macro hygiene in `xen/common/compat/xenoprof.c:1-42`:
  - Temporary `CHECK_*` aliases (`xen_oprof_init`, `compat_domid_t`, `xen_domid_t`, `xen_oprof_passive`) are immediately `#undef`'d on lines 14, 23-24, and 28.
  - Line 30 (`#define xenoprof_counter compat_oprof_counter`) is an unused leftover macro (identifier `xenoprof_counter` does not appear in `xen/common/xenoprof.c`; `compat_oprof_arch_counter` in `xen/arch/x86/oprofile/xenoprof.c:58` uses `struct compat_oprof_counter` directly).
  - Line 32 (`#include "../xenoprof.c"`) sits at the end of `xen/common/xenoprof.c:966`, so remaining macros (`COMPAT`, `ret_t`, `do_xenoprof_op`, `xenoprof_get_buffer`, `xenoprof_op_get_buffer`, `xenoprof_arch_counter`, `xenoprof_counter`) do not leak into subsequent code.
  - Missing compat translation for `XENOPROF_set_backtrace` (`xenoprof.c:930-936`, 8-byte `unsigned long` vs 4-byte 32-bit `unsigned long`) and missing `CHECK_oprof_ibs_counter` for `XENOPROF_ibs_counter` (`xenoprof.c:939-947`, layout currently identical).
  - Checked mixed PV32 active / PV64 passive `d->xenoprof->is_compat` persistence (`xenoprof.c:273, 480, 691`): because `d->xenoprof` is allocated once until domain destruction, switching a PV32 guest between passive (PV64 dom0) and active (PV32 guest) profiling keeps the initial `is_compat` setting; Xen accesses `rawbuf` consistently with `d->xenoprof->is_compat`, so no hypervisor memory corruption occurs, and PV32 is off in Qubes defaults.
- Leads: none.

## k. XSM checks
- Checked `xsm_profile(XSM_HOOK, current->domain, op)` (`xen/common/xenoprof.c:741`) and `xen/include/xsm/dummy.h:268-273` (`CONFIG_XSM` is not set in `r43/xen/.config`).
- Under the dummy policy, `xsm_profile` allows all callers (`XSM_HOOK`). Privilege separation is enforced at `xen/common/xenoprof.c:735` (`!NONPRIV_OP(op) && (current->domain != xenoprof_primary_profiler)`) and line 665-669 (`xenoprof_primary_profiler` may only be `hardware_domain`). Identical in native and compat.
- Leads: none.

## l. Chunk XSA history
- Checked `xsa-history.tsv`: `xen/common/compat/xenoprof.c` has no direct XSAs (`-`); included `xen/common/xenoprof.c` has `XSA-146`, `XSA-151`, `XSA-152`, and `XSA-313`.
- Verified each historical fix in `r43` and upstream git history (`ssh aws /srv/qubes-lab/repos/xen`):
  - `XSA-146` / `XSA-152` (`95e7415843b9`): converted `printk` in `do_xenoprof_op` (`xenoprof.c:731, 737, 958`) to `gdprintk(XENLOG_DEBUG, ...)`, which applies equally when compiled as `compat_xenoprof_op`.
  - `XSA-151` (`6e97c4b37386`): freed `d->xenoprof->vcpu` on `alloc_xenoprof_struct` failure and in `free_xenoprof_pages` (`xenoprof.c:295, 343`), shared by native and compat.
  - `XSA-313` (`0763a7ebfcda`): zeroed `d->xenoprof->rawbuf` pages with `clear_page()` (`xenoprof.c:300-301`) before sharing with guests, shared by native and compat.
- Checked whether the same classes recur in `compat/xenoprof.c`: no unthrottled `printk`s, no vcpu-array leaks, and no unzeroed guest copies are introduced by `compat/xenoprof.c`.
- Leads: none.
