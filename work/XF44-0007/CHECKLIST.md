# Checklist for Chunk X44-0007 (`xen/arch/x86/hvm/hypercall.c:1-228`, tree `r44`)

Scope note check (`scope.tsv`): `scope.tsv` classifies `xen/arch/x86/hvm/hypercall.c` as class `G` with reachability note `"hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"`. Checked against code: accurate for HVM and PVH guests (`vmx_vmexit_handler` -> `hvm_hypercall`, `svm_vmexit_handler` -> `hvm_hypercall`, `arch_do_multicall_call` -> `hvm_do_multicall_call`). PV64 stub domains do not execute `xen/arch/x86/hvm/hypercall.c` (they use `pv_hypercall` / `pv_do_multicall_call` in `xen/arch/x86/pv/hypercall.c`), and driver domains in Qubes OS (`sys-net`, `sys-usb`) are HVM guests so they do execute this file.

## Bug-Class Pass

### a. Sizes, counts, and indices from a guest
- `hvm_memory_op` (`xen/arch/x86/hvm/hypercall.c:22-38`): `cmd` (`unsigned long`) is masked with `MEMOP_CMD_MASK` (line 26) only to check `XENMEM_machphys_mapping`; full `cmd` is forwarded to `do_memory_op(unsigned long, ...)` or `compat_memory_op(unsigned int, ...)` (implicit truncation to `unsigned int` on line 35 is safe because `hvm_sanitize_regs_fields` clears upper 32 bits of GPRs on non-64-bit VM exits, and `compat_multicall_entry.args[]` are 32-bit). No sizes, counts, or array indices are computed in this function.
- `hvm_grant_table_op` (`xen/arch/x86/hvm/hypercall.c:41-64`): `cmd` (`unsigned int`) is matched by exact value (not masked with `GNTTABOP_CMD_MASK`) against 8 allowed `GNTTABOP_*` constants; `count` (`unsigned int`) is forwarded unchanged to `do_grant_table_op` / `compat_grant_table_op`. No arithmetic or indexing here.
- `hvm_physdev_op` (`xen/arch/x86/hvm/hypercall.c:67-103`): `cmd` (`int`) is switched directly against 11 allowed `PHYSDEVOP_*` constants. No sizes, counts, or indexing here.
- `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:105-196`): `eax` (`unsigned long`) is loaded from `regs->eax` (zero-extended) or `regs->rax` in `X86_MODE_64BIT` (line 116). Passed to `call_handlers_hvm64`/`call_handlers_hvm32` (generated macro bounds-checks `(num) > 63` before shift `1ULL << (num)` and switches on `num`), `clobber_regs` (compiled out under `#ifndef NDEBUG`, uses `array_access_nospec`), and `perfc_incra(hypercalls, eax)` (compiled out since `CONFIG_PERF_COUNTERS` is unset; even when enabled, `perfc_incra` checks `(y) <= PERFC_LAST_x - PERFC_x`).
- `hvm_do_multicall_call` (`xen/arch/x86/hvm/hypercall.c:198-218`): Fixed indices `call->args[0..4]` into a 5-element array (`xen/include/public/xen.h:653`).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `xen/arch/x86/hvm/hypercall.c:1-228` and expanded macros:
  - `clobber_regs(regs, eax, hvm, 64/32)` (`hypercall.c:167,180`) uses `array_access_nospec(t ## b, n)` (`xen/arch/x86/include/asm/hypercall.h:79`) and is additionally compiled out in release builds (`CONFIG_DEBUG` not set).
  - `call_handlers_hvm64` / `call_handlers_hvm32` (`hypercall.c:163,175,206,213`) dispatch via direct branches and `switch (num)` rather than a hypercall function-pointer table.
  - `perfc_incra(hypercalls, eax)` (`hypercall.c:193`) expands to `((void)0)` because `CONFIG_PERF_COUNTERS` is unset in Qubes `r44/xen/.config`.
  - `call->args[0..4]` (`hypercall.c:206-207,213-214`) use compile-time constant indices.
- Leads produced: none.

### c. Guest memory reads/writes, double fetches, `copy_*_guest`, `guest_handle_okay`
- `xen/arch/x86/hvm/hypercall.c` performs no direct guest memory copies; it passes `XEN_GUEST_HANDLE_PARAM(void)` handles (`arg`, `uop`) through to `do_memory_op`/`compat_memory_op`, `do_grant_table_op`/`compat_grant_table_op`, `do_physdev_op`/`compat_physdev_op`, and generated `call_handlers_hvm64`/`call_handlers_hvm32`.
- `hvm_hypercall` disables the instruction-emulation cache with `hvmemul_cache_disable(curr)` before invoking `viridian_hypercall` (line 141) and before general hypercall dispatch (line 154), and restores it on every path (`hvmemul_cache_restore` at lines 145 and 183) so hypercall copy-in/copy-out bypasses the emulator cache.
- Leads produced: none.

### d. Locking, RCU, vCPU/domain teardown races, UAF
- `xen/arch/x86/hvm/hypercall.c` acquires no locks and accesses only `current`, `current->domain`, `regs`, and `state` (`&curr->mc_state`), all owned by the currently executing vCPU.
- Checked `curr->mapcache_invalidate` (`hypercall.c:187-191`): another vCPU can set `v->mapcache_invalidate = true` via `ioreq_request_mapcache_invalidate` (`xen/common/ioreq.c:43-44`). Line 189 clears the flag before calling `ioreq_signal_mapcache_invalidate()` (line 190), matching `vcpu_ioreq_handle_completion` (`xen/common/ioreq.c:251-255`), so a concurrent set after line 189 is not lost; a set before line 189 is serviced by the subsequent `ioreq_signal_mapcache_invalidate()`.
- Checked `curr->hcall_compat` (`hypercall.c:174,177`) and `curr->hcall_preempted` (`hypercall.c:156`): per-vCPU fields read and written only by `current`.
- Leads produced: none.

### e. Reference counts
- No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, or grant map count operations occur in `xen/arch/x86/hvm/hypercall.c`.
- Leads produced: none.

### f. Error paths leaving state half-updated
- `hvm_hypercall`:
  - CPL/VM86 rejection path (`hypercall.c:129-131`) executes before `hvmemul_cache_disable`, `hcall_preempted`, or `hcall_compat` are modified, sets `regs->rax = -EPERM`, and returns `HVM_HCALL_completed`.
  - Viridian path (`hypercall.c:136-148`) pairs `hvmemul_cache_disable` (line 141) with `hvmemul_cache_restore` (line 145) before returning `ret`.
  - Native and compat paths (`hypercall.c:154-183`) always restore `curr->hcall_compat = false` (line 177) and `hvmemul_cache_restore(curr, token)` (line 183) before returning.
- `hvm_memory_op`, `hvm_grant_table_op`, `hvm_physdev_op`, `hvm_do_multicall_call`: no persistent state modified before returning errors.
- Leads produced: none.

### g. Hypercall continuations and preemption
- `hvm_hypercall` resets `curr->hcall_preempted = false` at line 156 before dispatch, suppresses debug `clobber_regs` when `curr->hcall_preempted` is true (lines 166, 179), and returns `HVM_HCALL_preempted` iff `curr->hcall_preempted` is set (line 195), causing VMX (`vmx.c:4613-4614`) and SVM (`svm.c:2919-2920`) not to advance guest RIP so `VMCALL`/`VMMCALL` re-executes.
- `hvm_do_multicall_call` returns `!hvm_get_cpl(curr) ? mc_continue : mc_preempt` (line 217), preventing a subcall that dropped out of CPL 0 from continuing the multicall loop.
- No loops or guest-controlled iteration counts exist inside `xen/arch/x86/hvm/hypercall.c`.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- No `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls appear in `xen/arch/x86/hvm/hypercall.c:1-228`.
- Callee `hvmemul_cache_restore` (`emulate.c:3109`) asserts `cache->num_ents > cache->max_ents`, which is always satisfied by the paired `hvmemul_cache_disable` calls at lines 141 and 154.
- Leads produced: none.

### i. Uninitialised data copied to a guest
- `xen/arch/x86/hvm/hypercall.c` constructs no guest-visible structs and performs no guest writes except register return values (`regs->rax` / `regs->eax` / `call->result`).
- Note on `hvm_hypercall` line 130: `regs->rax = -EPERM` writes all 64 bits; in 32-bit/16-bit/VM86 mode guest only observes low 32/16 bits. Line 175 writes `regs->eax` in non-64-bit modes, where upper 32 bits of `regs->rax` were zeroed by `hvm_sanitize_regs_fields` on VM exit.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM/PVH differences; other vCPU state
- Checked `hvm_hypercall` mode switch (`hypercall.c:113-134,158-181`):
  - `X86_MODE_64BIT` uses `regs->rax` and 64-bit ABI (`rdi, rsi, rdx, r10, r8`) with `curr->hcall_compat = false`.
  - `X86_MODE_32BIT`, `X86_MODE_16BIT`, and `X86_MODE_REAL` use `regs->eax` and 32-bit ABI (`ebx, ecx, edx, esi, edi`) with `curr->hcall_compat = true` and `call_handlers_hvm32`.
  - `X86_MODE_VM86` returns `-EPERM`.
  - In `hvm_do_multicall_call` (`hypercall.c:198-218`), `X86_MODE_64BIT` uses `state->call` (`call_handlers_hvm64`) and all other modes use `state->compat_call` (`call_handlers_hvm32`), matching `hvm_hypercall`'s dispatch of `do_multicall` vs `compat_multicall` (and `curr->hcall_compat` remains `true` throughout `compat_multicall` -> `hvm_do_multicall_call`).
  - Checked real-mode CPL: `hvm_hypercall` permits `X86_MODE_REAL` without checking `hvm_get_cpl(curr)` (line 132-133), while `hvm_do_multicall_call` returns `!hvm_get_cpl(curr) ? mc_continue : mc_preempt` (line 217). On VMX without unrestricted guest, real mode is emulated via VM86 with SS.DPL=3 in VMCS, causing multicall to return `mc_preempt` after each entry (benign performance degradation, not a security defect; unrestricted guest is standard on Qubes Intel hardware).
- Checked HVM/PVH vs PV parity in `hvm_memory_op` (`hypercall.c:22-38`):
  - `hvm_memory_op` uses a narrow denylist blocking only `XENMEM_machphys_mapping` (lines 26-30), unlike `hvm_grant_table_op` and `hvm_physdev_op` which use allowlists.
  - Because `XENMEM_machphys_mfn_list` is not blocked in `hvm_memory_op` and `subarch_memory_op` (`xen/arch/x86/x86_64/mm.c:949-987`) has no domain-type or privilege check, any 64-bit HVM or PVH guest reaches `XENMEM_machphys_mfn_list` and receives the host physical MFNs of Xen's M2P superpages (`l2e_get_pfn`/`l3e_get_pfn` from `idle_pg_table`), whereas 32-bit/compat callers are blocked by `!opt_pv32` (`compat/mm.c:122`).
- Leads produced: `X44-0007-01`.

### k. XSM / privilege checks (stub domain, driver domain, HVM/PVH guest)
- `hvm_grant_table_op` (`hypercall.c:41-64`): allowlist of 8 ops; all 8 enforce per-domain/XSM checks in `grant_table.c`.
- `hvm_physdev_op` (`hypercall.c:67-103`): `PHYSDEVOP_setup_gsi`, `PHYSDEVOP_pci_*`, `PHYSDEVOP_dbgp_op` are gated by `is_hardware_domain(currd)` (line 91); `PHYSDEVOP_eoi`, `PHYSDEVOP_irq_status_query`, `PHYSDEVOP_get_free_pirq` are gated by `has_pirq(currd)` (line 81, false under Qubes defaults via `libxl_create.c:426`/`libxl_x86.c:13`); `PHYSDEVOP_map_pirq` and `PHYSDEVOP_unmap_pirq` are unconditionally forwarded to `do_physdev_op`/`compat_physdev_op` (changed in Xen 4.22 by commit `035baa203b`), where `physdev_map_pirq` (`physdev.c:100,112`) and `physdev_unmap_pirq` (`physdev.c:144-145`) enforce `xsm_map_domain_pirq(XSM_DM_PRIV, d)` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` whenever `!has_pirq(d)` or `d != current->domain`, rejecting unprivileged HVM/PVH and driver domains (`sys-net`, `sys-usb`).
- `hvm_memory_op` (`hypercall.c:22-38`): forwards all `XENMEM_*` subops except `XENMEM_machphys_mapping`. Verified every subop in `do_memory_op`, `arch_memory_op`, `subarch_memory_op`, `compat_memory_op`, and `compat_arch_memory_op`:
  - `XENMEM_machphys_mfn_list` (`xen/arch/x86/x86_64/mm.c:949-987`) has no XSM check, no `is_pv_domain` / `is_control_domain` / `is_hardware_domain` check, and is not filtered by `hvm_memory_op`, leaking host physical M2P MFNs to any unprivileged 64-bit HVM/PVH guest.
  - Note: `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020`) and `XENMEM_maximum_ram_page` (`xen/common/memory.c:1641-1646`) also have no XSM checks in common `memory.c` (previously noted in `EXP-U19/covered-clean.md:73`, outside this chunk's responsibility since common `do_memory_op` serves all guest types).
- `hvm_hypercall` (`hypercall.c:105-196`): CPL 0 check enforced for protected/long/16-bit modes except `HVMOP_guest_request_vm_event` when `currd->arch.monitor.guest_request_userspace_enabled` is explicitly set by dom0 (false under Qubes defaults).
- Leads produced: `X44-0007-01`.

### l. Chunk XSA history
- `xsa-history.tsv` lists no XSAs directly touching `xen/arch/x86/hvm/hypercall.c` (`-`).
- Checked adjacent hypercall-dispatch XSAs from `xsa-history.tsv` (`xen/arch/x86/hypercall.c` and `xen/arch/x86/pv/hypercall.c`):
  - **XSA-213** (`multicall: deal with early exit conditions`, `22c096c99d`): verified `hvm_do_multicall_call` returns `!hvm_get_cpl(curr) ? mc_continue : mc_preempt` (`hypercall.c:217`) so CPL changes stop the multicall loop.
  - **XSA-296** (`hypercall_create_continuation` format checking): not directly in this chunk; `hvm_hypercall` does not invoke `hypercall_create_continuation` directly.
  - **XSA-454** (`x86/HVM: clear upper halves of GPRs upon entry from 32-bit code`, `6a98383b08`, and `hypercall_xlat_continuation` `9926e692c4`): verified both `vmx_vmexit_handler` (`vmx.c:4191`) and `svm_vmexit_handler` (`svm.c:2516`) call `hvm_sanitize_regs_fields` for non-64-bit code before reaching `hvm_hypercall`, clearing the upper 32 bits of `rax`, `rbx`, `rcx`, `rdx`, `rsi`, `rdi`, `rbp`, `rsp`, `rip`, `rflags`.
- Leads produced: none.
