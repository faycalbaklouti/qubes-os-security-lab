# Bug-Class Checklist — Chunk X44-0012 (`xen/arch/x86/pv/hypercall.c:1-206`, tree `r44`)

Scope checked: all 6 functions and surrounding lines in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/pv/hypercall.c:1-206` (4 built: `_pv_hypercall`, `pv_do_multicall_call`, `pv_ring3_init_hypercall_page`, `pv_hypercall`; 2 not built under `# CONFIG_PV32 is not set`: `pv_ring1_init_hypercall_page`, `do_entry_int82`), together with the generated `call_handlers_pv64` / `hypercall_args_pv64` macros (`xen/include/hypercall-defs.c`, `xen/scripts/gen_hypercall.awk`), `xen/arch/x86/include/asm/hypercall.h`, `xen/arch/x86/x86_64/entry.S`, `xen/arch/x86/traps.c` (`entry_from_pv`, `handle_eretu_event`), `xen/common/multicall.c`, `xen/arch/x86/hypercall.c`, `xen/arch/x86/domain.c` (`init_hypercall_page`), and `xen/arch/x86/msr.c` (`guest_wrmsr_xen`).

## a. Sizes, counts, and indices from a guest
- `_pv_hypercall` (`:21-88`): checked `eax` (`unsigned long`, `:24`, `:38`) loaded from `regs->rax` and passed to `call_handlers_pv64` (`:47`). Verified generated `call_handlers_pv64` checks `(num) > 63 ? 0 : 1ULL << (num)` on the full 64-bit unsigned value (no 32-bit truncation, no negative shift UB) and uses a 64-bit `switch (num)` with `default: ret = -ENOSYS`. Verified all 5 register arguments (`rdi`, `rsi`, `rdx`, `r10`, `r8`) are forwarded directly to the generated handler casts. Verified `clobber_regs(regs, eax, pv, 64)` (`:49-50`) runs only when `!curr->hcall_preempted && regs->rax != -ENOSYS` (so `eax` matched a handled op `< ARRAY_SIZE(pv64)`) and compiles to a no-op under release `NDEBUG`. Verified `regs->rip -= 2` (`:85`) on `uint64_t` and exit canonicality checks in `entry.S:239-243` and `traps.c:2523-2553`. Verified `perfc_incra(hypercalls, eax)` (`:87`) is compiled out (`# CONFIG_PERF_COUNTERS is not set`) and bounds-checked with unsigned `eax` in `xen/include/xen/perfc.h:65-67`.
- `pv_do_multicall_call` (`:90-118`): checked `op = call->op` (`unsigned long`, `:93`, `:109`) dispatched via the same 64-bit `call_handlers_pv64` (`:110-111`).
- `pv_ring3_init_hypercall_page` (`:120-152`) and unbuilt `pv_ring1_init_hypercall_page` (`:155-181`): checked fixed loop `i < (PAGE_SIZE / 32)` (128 slots of 32 bytes = 4096 bytes), writing at most offsets `0..13` (`pv_ring3_init_hypercall_page`) or `0..7` (`pv_ring1_init_hypercall_page`) with no guest-controlled size, count, or index.
- `do_entry_int82` (`:183-189`, not built) and `pv_hypercall` (`:192-195`): no arithmetic or indexing.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `_pv_hypercall` (`:47`) and `pv_do_multicall_call` (`:110`): `call_handlers_pv64` expands to bitmask tests and `switch (num)` rather than a hypercall function-pointer table, and `xen/arch/x86/arch.mk:41,60` compiles x86 Xen with `-fno-jump-tables` and `-mindirect-branch=thunk-extern`.
- `_pv_hypercall` (`:50`): `clobber_regs` in `xen/arch/x86/include/asm/hypercall.h:77-80` indexes `pv64[]` with `array_access_nospec(pv64, eax)` (and `clobber_regs64` is empty under `NDEBUG`).
- `_pv_hypercall` (`:87`): `perfc_incra(hypercalls, eax)` expands to `((void)0)` because `# CONFIG_PERF_COUNTERS is not set` in `r44/xen/.config` (outside this chunk, `perfc.h:65-67` uses a plain range check when enabled, not built in Qubes r44).
- `pv_ring3_init_hypercall_page` (`:120-152`): no guest-controlled array index.
- Leads: none.

## c. Guest memory double fetch and guest-handle copy helpers
- Checked the entire file (`:1-206`): zero calls to `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
- `_pv_hypercall` (`:32-38`): reads guest register values once from the Xen kernel-stack `struct cpu_user_regs *regs` into local variables before tracing and dispatch.
- `pv_do_multicall_call` (`:107-111`): reads `state->call` from `curr->mc_state` (a private hypervisor copy fetched once by `do_multicall` at `xen/common/multicall.c:59` after `guest_handle_okay` at `:51`) and latches `op = call->op` into a local variable before handler dispatch so the post-call `op == __HYPERVISOR_iret` check cannot observe a modified `call->op`.
- `pv_ring3_init_hypercall_page` (`:120-152`): write-only over caller-validated, `PGT_writable_page`-typed Xen mapping `p` (`msr.c:85-106`, `domctl.c:433-449`, `dom0_build.c:858`).
- Leads: none.

## d. Locking, RCU, teardown races, and use after free
- Checked all 6 functions (`:1-206`): no locks or RCU sections are entered or left; all state accessed is `current` (`curr->hcall_preempted`, `curr->hcall_compat`, `curr->mc_state`), `current`'s kernel stack `regs`, or a caller-mapped guest page `p`.
- Checked concurrent `WRMSR 0x40000000` calls from two vCPUs of the same PV64 domain to `pv_ring3_init_hypercall_page`: each caller holds its own `get_page_from_gfn` + `PGT_writable_page` ref (`msr.c:85-108`), and concurrent constant writes affect only the guest's own page contents.
- Leads: none.

## e. Reference counts and leaks/underflows on error paths
- Checked all 6 functions (`:1-206`): no page, domain, RCU, or grant reference counts are acquired or dropped in this file.
- Checked caller `guest_wrmsr_xen` (`xen/arch/x86/msr.c:85-108`) around `init_hypercall_page` -> `pv_ring3_init_hypercall_page`: `get_page_from_gfn` + `get_page_type(PGT_writable_page)` are paired with `put_page` on error and `put_page_and_type` after `unmap_domain_page`; `pv_ring3_init_hypercall_page` has no error path.
- Leads: none.

## f. Error paths leaving state half-updated
- `_pv_hypercall` (`:28-87`): unconditionally clears `curr->hcall_preempted = false` before dispatch; invalid ops assign `regs->rax = -ENOSYS`, skip `clobber_regs`, and leave `regs->rip` untouched. In the unbuilt `CONFIG_PV32` block (`:70-72`), `curr->hcall_compat` is unconditionally restored to `false` with no early exit.
- `pv_do_multicall_call` (`:90-118`): invalid ops set `call->result = -ENOSYS`; `iret` returns `mc_exit` and privilege loss returns `mc_preempt` so `do_multicall` resets `mcs->flags = 0` and stops executing further entries.
- `pv_ring3_init_hypercall_page` (`:120-152`): no error path.
- Leads: none.

## g. Hypercall continuations and preemption
- `_pv_hypercall` (`:28`, `:49-50`, `:84-85`): clears `curr->hcall_preempted` at entry; when a handler creates a continuation (`xen/arch/x86/hypercall.c:37` sets `curr->hcall_preempted = true` and populates `regs`), `_pv_hypercall` skips `clobber_regs` and rewinds `regs->rip -= 2` to re-execute the 2-byte `SYSCALL` (`0f 05`). Checked prefixed `SYSCALL` (rewinding by 2 lands on `0f 05`) and canonical-boundary exit (`entry.S:239-243` diverts non-canonical `rip` from `sysretq` to `iretq`; FRED `handle_eretu_event` catches `#GP` on `eretu`). Checked `continue_hypercall_on_cpu` (`xen/common/domain.c:2451-2511`): tasklet runs `vcpu_sleep_sync(v)` before writing `regs->rax`, preventing any race with `_pv_hypercall` storing `0`.
- `pv_do_multicall_call` (`:90-118`): executes one subcall per call; outer multicall preemption and subcall continuation copy-back are handled in `xen/common/multicall.c:56, 97-124`.
- `pv_ring3_init_hypercall_page` (`:120-152`): fixed 128-iteration loop over one 4 KiB page; bounded work.
- Leads: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- `_pv_hypercall` (`:26`): `ASSERT(guest_kernel_mode(curr, regs));` is compiled out in release builds (`# CONFIG_DEBUG is not set`). Verified every built caller enforces PV64 guest kernel mode before calling `pv_hypercall`: `lstar_enter` (`xen/arch/x86/x86_64/entry.S:325-326`) tests `TF_kernel_mode` and pushes `$FLAT_KERNEL_CS64` (`:302`), and FRED `entry_from_pv` (`xen/arch/x86/traps.c:2417-2418`) explicitly checks `if ( guest_kernel_mode(curr, regs) )`. Unbuilt `do_entry_int82` (`:188`) is gated behind IDT DPL1 (`gen-idt.h:88`).
- Zero `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in `xen/arch/x86/pv/hypercall.c`.
- Leads: none.

## i. Uninitialised data copied to a guest
- `pv_ring3_init_hypercall_page` (`:120-152`): writes 11 bytes (`iret` slot) or 14 bytes (other slots) of each 32-byte slot. Verified its sole caller `init_hypercall_page` (`xen/arch/x86/domain.c:194`) runs `memset(ptr, 0xcc, PAGE_SIZE)` immediately before invoking `pv_ring3_init_hypercall_page(ptr)`, so all remaining 18–21 bytes per slot are initialized to `0xcc` (`int3`).
- `_pv_hypercall` and `pv_do_multicall_call` write only explicit scalar return values (`regs->rax`, `call->result`) and optional `regs->rip -= 2`.
- Leads: none.

## j. 32-bit compat translation, PV vs HVM/PVH differences, and other vCPUs' state
- `# CONFIG_PV32 is not set` in `r44/xen/.config`: all PV32 code in this file (`_pv_hypercall:52-77`, `pv_do_multicall_call:95-105`, `pv_ring1_init_hypercall_page:155-181`, `do_entry_int82:183-189`) is compiled out; `curr->hcall_compat` is never set on PV paths.
- Compared with `xen/arch/x86/hvm/hypercall.c`: HVM-specific Viridian dispatch, `hvmemul_cache_disable/restore`, `hvm_get_cpl`, and `curr->mapcache_invalidate` (`ioreq_signal_mapcache_invalidate`) do not apply to PV domains (verified `ioreq_request_mapcache_invalidate` is only called from HVM P2M code for HVM domains).
- Checked FRED PV SYSCALL path (`xen/arch/x86/traps.c:2409-2418`, outside this chunk): if a PV64 guest in `TF_kernel_mode` executes `SYSCALL` from a 32-bit CS under FRED, `entry_from_pv` sets `regs->csx = FLAT_USER_CS32` (RPL 3) and calls `pv_hypercall(regs)`; `_pv_hypercall` still only exposes PV64 kernel hypercalls the guest kernel already has access to, and any `eretu` `#GP` is contained to the guest by `handle_eretu_event` (`traps.c:2491-2587`).
- No other vCPUs' state is accessed in this file.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked all 6 functions (`:1-206`): this file performs only hypercall dispatch and PV hypercall-page stub emission. All privileged hypercalls dispatched by `call_handlers_pv64` (`domctl`, `sysctl`, `platform_op`, `physdev_op`, `dm_op`, `hypfs_op`, `mca`, `xenpmu_op`, `hvm_op`, `memory_op`, `grant_table_op`, `event_channel_op`, `sched_op`, `xsm_op`) enforce their own `xsm_*` checks inside their handlers. `pv_ring3_init_hypercall_page` writes only standard PV64 `syscall` stubs to a domain-owned page validated by `guest_wrmsr_xen` (or dom0 `XEN_DOMCTL_hypercall_init`).
- Leads: none.

## l. Chunk XSA history and fix completeness
- `xsa-history.tsv` records **XSA-213** (`22c096c99d8c`, `multicall: deal with early exit conditions`) on `xen/arch/x86/pv/hypercall.c`, and **XSA-296** (`0bf9f8d3e399`) and **XSA-454** (`9926e692c4af`) on sibling `xen/arch/x86/hypercall.c`.
- Verified XSA-213 fix at `pv_do_multicall_call:109-117`: `op` is latched before dispatch, `__HYPERVISOR_iret` unconditionally returns `mc_exit`, and any loss of `guest_kernel_mode(curr, guest_cpu_user_regs())` returns `mc_preempt`, preventing subsequent multicall entries from running in guest user mode. Verified across all `toggle_guest_mode` and `TF_kernel_mode` sites in `r44` that no other PV64 hypercall drops `TF_kernel_mode` on `current`. (Outside this chunk, `xen/common/multicall.c:42,92` stores `mcs->call.result` into `int rc` on `mc_exit`, truncating a 64-bit `iret` return value in a multicall to 32-bit `int`; that affects only the calling guest's own `rax` with no security impact.)
- Verified XSA-296/XSA-454 class (no `BUG()`/`BUG_ON()` on guest hypercall arguments): none present in `xen/arch/x86/pv/hypercall.c`.
- Verified `r43` vs `r44` diff of `xen/arch/x86/pv/hypercall.c`: only include path (`<asm/irq-vectors.h>`), `unsigned long eax = -1` (Clang warning fix), and `asmlinkage` on unbuilt `do_entry_int82` (Misra C:2012 rule 8.4).
- Leads: none.
