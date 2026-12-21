# Bug-Class Checklist — Chunk X44-0204 (r44)

Scope covered:
- `xen/include/xen/ctype.h:1-54` (`__tolower`, `__toupper`, `ctype` macros)
- `xen/include/xen/delay.h:1-14` (`mdelay`)
- `xen/include/xen/err.h:1-48` (`ERR_PTR`, `PTR_ERR`, `IS_ERR`, `IS_ERR_OR_NULL`, `PTR_RET`, `IS_ERR_VALUE`)
- `xen/include/xen/io.h:1-70` (`read_mmio`, `write_mmio`)
- `xen/include/xen/iocap.h:1-72` (`iomem_permit_access`, `iomem_deny_access`, `iomem`/`irq`/`pirq` macros)
- `xen/include/xen/kexec.h:1-107` (`kexec_early_calculations`, `kexec_crash`, `kexec_crash_save_cpu`, `set_kexec_crash_area_size`)
- `xen/include/xen/lib.h:1-168` (`debugtrace_dump`, `debugtrace_printk`, `dprintk`, `gdprintk`, `ACCESS_ONCE`, `printk_once`, `gprintk`, `cmpxchgptr`)

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `xen/include/xen/ctype.h:20-52` (`__ismask`, `__tolower`, `__toupper`, `tolower`, `toupper`): `__ismask(x)` casts `x` via `(int)(unsigned char)(x)` before indexing the 256-byte `_ctype[]` array (`xen/lib/ctype.c:4-30`), preventing negative or out-of-range indexing. Checked `xen/lib/strncasecmp.c`, `xen/lib/strtoul.c`, and `xen/lib/strtoull.c`: none are reachable from unprivileged guests, stub domains, or driver domains (only boot/cmdline, dom0 `XEN_SYSCTL_pm_op`, dom0 `hypfs`, and dom0 `hvm_save` reach them). Noted the legacy ISO-8859-1 `_ctype[]` quirk where bytes `0xdf`/`0xff` carry `_L` and `__toupper` subtracts 32 without overflowing `unsigned char`.
- Checked `xen/include/xen/delay.h:8-12` (`mdelay`): `while ( msec-- ) udelay(1000);` uses post-decrement on `unsigned long`, executing 0 iterations for `msec == 0` with no underflow loop; all x86 callers pass small compile-time constants or host reboot `delay_millisecs`.
- Checked `xen/include/xen/err.h:17-44` (`MAX_ERRNO`, `IS_ERR_VALUE`, `ERR_PTR`, `PTR_ERR`, `IS_ERR`, `IS_ERR_OR_NULL`, `PTR_RET`): `IS_ERR_VALUE` compares `(unsigned long)ptr >= (unsigned long)-4095`. Verified against `xen/arch/x86/include/asm/config.h:165-196` that PML4 slot 511 is unused in Xen's x86-64 virtual address map (`DIRECTMAP_VIRT_END` stops at slot 511), so valid kernel pointers cannot overlap `[-4095..-1]`. `PTR_RET` narrows `long` to `int` only after `IS_ERR(ptr)` restricts the range to `[-4095..-1]` and is ARM-only (`built=no`).
- Checked `xen/include/xen/io.h:14-68` (`read_mmio`, `write_mmio`): `switch ( size )` accepts only 1, 2, 4, and 8 (`CONFIG_64BIT=y` in `xen/.config`). Verified all callers (`xen/arch/x86/hvm/mmio.c:39,70,84`, `xen/arch/x86/hvm/vmsi.c:307,326,338,411`, `xen/arch/x86/mm.c:5201`, `xen/arch/x86/pv/ro-page-fault.c:352,360`, `xen/drivers/vpci/msix.c:302,344,443,472`) and dispatcher `hvmemul_do_io` (`xen/arch/x86/hvm/emulate.c:236`) ensure `size` is a power-of-2 in `{1, 2, 4, 8}` and naturally aligned within the mapped page (or byte-split in `vpci/msix.c`).
- Checked `xen/include/xen/iocap.h:18-70`: range arguments `(s, e)` come from `XEN_DOMCTL_iomem_permission` (`xen/common/domctl.c:406`, wrap check `(mfn + nr_mfns - 1) < mfn` before `iomem_permit_access`/`iomem_deny_access`) or boot/hwdom_init helpers; `rangeset_add_range`/`rangeset_remove_range` operate on `unsigned long`. Checked `pirq_access_permitted` (`iocap.h:65-70`) and its sole caller `evtchn_bind_pirq` (`xen/common/event_channel.c:636-640`, bounds-checks `pirq >= d->nr_pirqs`).
- Checked `xen/include/xen/kexec.h:83-94` and `xen/include/xen/lib.h:57-101`: all inline functions in these headers are empty stubs or forward a constant enum (`kexec_crash`), with no size/count arithmetic.
- Leads: none

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- Checked `xen/include/xen/ctype.h:20` (`_ctype[(int)(unsigned char)(x)]`): not reachable from any guest, stub domain, or driver domain (only boot/cmdline and dom0 sysctl/hypfs/save paths invoke `strncasecmp`, `simple_strtoul`, or `simple_strtoull`).
- Checked `xen/include/xen/io.h:14-68` (`read_mmio`, `write_mmio`): `switch ( size )` selects a 1/2/4/8-byte load or store on the caller-mapped MMIO page; no table/array indexed by guest input inside `io.h`.
- Checked `xen/include/xen/delay.h`, `err.h`, `iocap.h`, `kexec.h`, `lib.h`: no array indexing in any function or macro in these headers.
- Leads: none

## c. Guest memory double-fetch, TOCTOU, and guest_handle_* / copy_*_guest checks
- Checked all 7 header files (`ctype.h`, `delay.h`, `err.h`, `io.h`, `iocap.h`, `kexec.h`, `lib.h`): none of the 20 functions or macros call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`, nor read guest RAM directly.
- Checked `xen/include/xen/io.h:14-68`: performs a single volatile load (`readb`/`readw`/`readl`/`readq`) or single volatile store (`writeb`/`writew`/`writel`/`writeq`) per invocation on a device MMIO mapping.
- Checked `xen/include/xen/lib.h:15-18` (`ACCESS_ONCE`) and `lib.h:143-148` (`cmpxchgptr`): `ACCESS_ONCE` enforces scalar typechecking and `volatile` single-access semantics; `cmpxchgptr` evaluates `ptr`, `o`, and `n` once at runtime (with `sizeof`/`__typeof__` compile-time only).
- Leads: none

## d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked `xen/include/xen/iocap.h:15-49` (`iocaps_double_lock`/`iocaps_double_unlock`, `iomem_permit_access`, `iomem_deny_access`) together with `xen/common/domctl.c:281-308,413-424,456-480` and `xen/arch/x86/mm/p2m.c:135-167`:
  - `iocaps_double_lock` orders `currd->caps_lock` and `d->caps_lock` strictly by ascending `domain_id`, avoiding AB-BA deadlocks; `iocaps_double_unlock` unlocks `currd->caps_lock` only when `d != currd`.
  - Under `write_lock(&d->caps_lock)`, `iomem_permit_access` calls `rangeset_add_range` (`d->iomem_caps->lock`) and then `memory_type_changed(d)` -> `p2m_memory_type_changed(d)` (`p2m_lock(hostp2m)`). Verified every `caps_lock` acquisition across `r44/xen` (`setup.c`, `domctl.c`, `domain.c`): none acquire `caps_lock` while holding `p2m_lock` or `rangeset->lock`.
  - Checked `iomem_deny_access` (`xen/include/xen/iocap.h:35-49`): after `rangeset_remove_range(d->iomem_caps, s, e)`, line 40 tests `!ret && !is_iommu_enabled(d) && !cache_flush_permitted(d)` and calls `memory_type_changed(d)` (`xen/arch/x86/hvm/mtrr.c:789-810`). Because `memory_type_changed(d)` guards its body with `if ( cache_flush_permitted(d) && ... )` (`mtrr.c:791`), the two conditions are mutually exclusive: `p2m_memory_type_changed(d)` never executes on revocation, leaving stale EPT memory types (`ipat = 0`, non-WB) in place until an unrelated EPT update.
- Checked `xen/include/xen/io.h:14-68` callers' locking: `subpage_mmio_read`/`write` hold `get_gfn_query`/`put_gfn`, `vmsi.c` holds `rcu_read_lock(&msixtbl_rcu_lock)`, and `vpci/msix.c` holds `read_lock(&d->pci_lock)` and `spin_lock(&vpci->lock)` across `read_mmio`/`write_mmio`.
- Checked `xen/include/xen/ctype.h`, `delay.h`, `err.h`, `kexec.h`, `lib.h`: stateless or no-op helpers; `printk_once` (`lib.h:71-79`) uses a non-atomic `static bool once_` only for console deduplication.
- Leads: X44-0204-01

## e. Reference counts (pages, domains, RCU, grant map counts)
- Checked all 20 functions across all 7 header files: none acquire or release page references, domain references, RCU read locks, or grant map references.
- Leads: none

## f. Error paths leaving state half-updated
- Checked `xen/include/xen/iocap.h:18-33` (`iomem_permit_access`): if `rangeset_add_range` fails (`ret != 0`), it returns `ret` without modifying rangeset state or calling `memory_type_changed(d)`.
- Checked `xen/include/xen/iocap.h:35-49` (`iomem_deny_access`): even on the *success* path (`ret == 0`) when the last I/O resource is removed for a domain with `!is_iommu_enabled(d)`, `d->iomem_caps` is updated to empty while the intended EPT memory-type invalidation (`p2m_memory_type_changed(d)`) is silently skipped because `memory_type_changed(d)` returns early when `!cache_flush_permitted(d)`. This leaves `d->iomem_caps` and the domain's EPT EMT/IPAT state out of sync.
- Checked `xen/include/xen/io.h:14-68`: `read_mmio` returns `~0UL` on default; `write_mmio` returns `false` without writing on default.
- Checked `ctype.h`, `delay.h`, `err.h`, `kexec.h`, `lib.h`: no stateful multi-step transitions.
- Leads: X44-0204-01

## g. Hypercall continuations and preemption (guest-controlled counters, unbounded work)
- Checked `xen/include/xen/delay.h:8-12` (`mdelay`): busy-waits in a loop calling `udelay(1000)` without preemption, but verified all 14 x86 call sites pass bounded constants (1/10/50/100 ms) or host reboot `delay_millisecs` and none are reachable from a guest.
- Checked the remaining 19 functions across `ctype.h`, `err.h`, `io.h`, `iocap.h`, `kexec.h`, `lib.h`: none contain loops or hypercall continuation logic.
- Leads: none

## h. Checks existing only as ASSERT(), and guest-reachable BUG()/BUG_ON()/domain_crash()/panic()
- Checked `xen/include/xen/io.h:34,63`: `default:` branches in `read_mmio` and `write_mmio` invoke `ASSERT_UNREACHABLE()`. In Qubes release builds (`# CONFIG_DEBUG is not set`), `ASSERT_UNREACHABLE()` expands to `do { } while (0)` (`xen/include/xen/bug.h:146`), and both functions have safe fallback returns (`~0UL` and `false`). Also verified all callers restrict `size` to `{1, 2, 4, 8}`, so `default:` is not reachable even in debug builds.
- Checked `xen/include/xen/lib.h:57,60,96,100`: under `NDEBUG` and `!CONFIG_DEBUG_TRACE`, all four debug/trace logging helpers are empty inline no-ops (no `BUG`, `ASSERT`, or `panic` inside them).
- Checked `xen/include/xen/kexec.h:87-90` (`kexec_crash`): only invoked from `panic()` and `hwdom_shutdown()`; `keyhandler_crash_action` does not panic.
- Checked `ctype.h`, `delay.h`, `err.h`, `iocap.h`: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` inside the headers.
- Leads: none

## i. Data copied to a guest that was not fully initialized
- Checked `xen/include/xen/io.h:14-37` (`read_mmio`): `readb`/`readw`/`readl`/`readq` return unsigned `uint8_t`/`uint16_t`/`uint32_t`/`uint64_t` values that zero-extend cleanly to `unsigned long`, and the `default` path returns `~0UL`; no uninitialized upper bits can be propagated into `*data`/`*pval` returned to an HVM guest.
- Checked all other 6 headers: none populate structures or copy data to guest memory.
- Leads: none

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs' state
- Checked `xen/include/xen/io.h:28-31,56-60`: `case 8:` is guarded by `#ifdef CONFIG_64BIT`, which is enabled (`CONFIG_64BIT=y` in `xen/.config`). Checked PV (`xen/arch/x86/pv/ro-page-fault.c:363` -> `subpage_mmio_write_emulate` -> `write_mmio`) and HVM/PVH (`hvm/mmio.c`, `hvm/vmsi.c`, `vpci/msix.c` -> `read_mmio`/`write_mmio`) paths: both validate alignment and `{1, 2, 4, 8}` width.
- Checked `xen/include/xen/iocap.h:18-49` across PV vs HVM/PVH: `memory_type_changed(d)` (`xen/arch/x86/hvm/mtrr.c:789`) affects HVM/PVH domains using Intel EPT (`ept_memory_type_changed`); for PV domains `p2m_memory_type_changed` does not apply (`hostp2m` / EPT is HVM/PVH only). For HVM/PVH domains with `!is_iommu_enabled(d)`, `iomem_deny_access()` fails to invalidate EPT memory types on all vCPUs because `memory_type_changed(d)` exits early when `!cache_flush_permitted(d)`.
- Checked `xen/include/xen/err.h`: `ERR_PTR`/`PTR_ERR`/`IS_ERR` operate on native 64-bit kernel pointers (`CONFIG_PV32` is disabled in `xen/.config`).
- Checked `ctype.h`, `delay.h`, `kexec.h`, `lib.h`: no compat translation or cross-vCPU state handling.
- Leads: X44-0204-01

## k. XSM checks (privileged operations reachable by a stub domain or driver domain)
- Checked `xen/include/xen/iocap.h:18-49` callers in `xen/common/domctl.c:399-425`: `XEN_DOMCTL_iomem_permission` invokes `xsm_iomem_permission(XSM_PRIV, d, mfn, mfn + nr_mfns - 1, allow)` (`xen/include/xsm/dummy.h:498-503`), which requires `is_control_domain(current->domain)` (dom0 only; rejects stub domains and driver domains). Checked `XEN_DOMCTL_memory_mapping` (`domctl.c:441`): uses `XSM_DM_PRIV` (stub domain allowed for its target), checks `iomem_access_permitted(current->domain, mfn, mfn_end)` and `iomem_access_permitted(d, mfn, mfn_end)` under `iocaps_double_lock(d, false)`, and does not call `iomem_permit_access` or `iomem_deny_access`.
- Checked `xen/include/xen/ctype.h` callers: `strncasecmp` in `do_pm_op` is gated by `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`); `simple_strtoul` in `cpupool_dir_findentry` is gated by `xsm_hypfs_op(XSM_PRIV)`; `simple_strtoll` in `hvm_save` is a dom0-only domctl.
- Checked `delay.h`, `err.h`, `io.h`, `kexec.h`, `lib.h`: no privileged operations exposed without XSM checks.
- Leads: none

## l. Chunk XSA history (checking for recurrence and fix completeness)
- `xen/include/xen/err.h` — **XSA-9** (`8e66050e3223`): added Linux-style `ERR_PTR`/`PTR_ERR`/`IS_ERR`/`IS_ERR_OR_NULL`/`PTR_RET` so `domain_create()` returns distinct error codes instead of NULL. Verified `MAX_ERRNO` (4095) remains strictly inside the unmapped top page of x86-64 virtual memory (`xen/arch/x86/include/asm/config.h:187-196`) and `__must_check` is present on all five functions.
- `xen/include/xen/iocap.h` — **XSA-46** (`545607eb3cfe`): introduced host-IRQ capability macros (`irq_permit_access`, `irq_deny_access`, `irqs_permit_access`, `irqs_deny_access`, `irq_access_permitted`, `pirq_access_permitted`) so IRQ permissions are tracked in host IRQ space and IRQ 0 is disallowed (`irq__ > 0`). Verified `iocap.h:54-70` retains `irq__ > 0 && irq_access_permitted(d__, irq__)` and `evtchn_bind_pirq` (`xen/common/event_channel.c:639`) still checks `pirq_access_permitted`.
- `xen/include/xen/iocap.h` — **XSA-492** (`960713dfd4a4`): added `iocaps_double_lock()` / `iocaps_double_unlock()` declarations (`iocap.h:15-16`) to synchronize `XEN_DOMCTL_iomem_permission`, `XEN_DOMCTL_memory_mapping`, and x86 ioport/irq permission domctls with per-domain `caps_lock`. Verified lock ordering in `xen/common/domctl.c:281-308` is strictly ascending by `domain_id` and both `iomem_permit_access` and `iomem_deny_access` in `domctl.c:413-424` run under `iocaps_double_lock(d, true)`. While reviewing `iomem_deny_access()` in the same header, found the separate pre-existing logic defect from commit `c4e5cc2ccc5b` where `memory_type_changed(d)` is called under `!cache_flush_permitted(d)` and unconditionally skipped (`X44-0204-01`).
- `xen/include/xen/lib.h` — **XSA-254** (`7850b1c00749`), **XSA-59** (`4f217ac9a0a2` in `xsa-history.tsv`), **XSA-305** (`12a1ff9f521e` in `xsa-history.tsv`): XSA-254 added `parse_bool`/`parse_boolean` declarations to `lib.h` (`lib.h:23,31`); XSA-59 and XSA-305 touched `lib.h` historically for taint/cmdline declarations (commits `4f217ac9a0a2` and `12a1ff9f521e` are not present in `/srv/qubes-lab/repos/xen` history; the taint constants and cmdline parser declarations in `lib.h:22-48,150-159` have no inline logic in this header). None of the four inline stubs in `lib.h` (`debugtrace_dump`, `debugtrace_printk`, `dprintk`, `gdprintk`) are affected.
- Leads: X44-0204-01
