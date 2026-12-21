# X44-0084 Bug-Class Checklist

Chunk: `X44-0084` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | class `G` | 202 lines | 13 functions:
- `xen/arch/x86/include/asm/pv/domain.h:1-98` (1 inline function: `get_pcid_bits`)
- `xen/arch/x86/include/asm/pv/trace.h:1-48` (5 inline functions: `trace_pv_trap`, `trace_pv_page_fault`, `trace_trap_one_addr`, `trace_trap_two_addr`, `trace_ptwr_emulation`)
- `xen/arch/x86/include/asm/pv/traps.h:1-56` (1 built inline function: `pv_trap_callback_registered` lines 24-28; 6 `!CONFIG_PV` stubs lines 32-43)

Scope note check (`scope.tsv` says: "PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"):
- `asm/pv/domain.h` (`get_pcid_bits`): accurate — PV64 stub domains reach it via `make_cr3()`, `write_ptbase()`, and `toggle_guest_mode()`.
- `asm/pv/trace.h` (`trace_*`): PV64 stub domains reach the call sites, but Qubes `xen/.config` disables `CONFIG_TRACEBUFFER`, so `tb_init_done` expands to constant `false` (`xen/include/xen/trace.h:47`), making all five inline wrappers compile-time no-ops whose callees in `xen/arch/x86/pv/trace.c` are not compiled (`obj-$(CONFIG_TRACEBUFFER) += trace.o`).
- `asm/pv/traps.h`: the 6 `!CONFIG_PV` stubs (lines 32-43) are not compiled because `CONFIG_PV=y`. The single compiled inline function, `pv_trap_callback_registered()` (lines 24-28), is called only from `inject_vmce()` (`xen/arch/x86/cpu/mcheck/vmce.c:412`), which is only reached from `mc_memerr_dhandler()` (`xen/arch/x86/cpu/mcheck/mcaction.c:122`) on Intel hardware `#MC` or dom0 `do_mca` (`xsm_do_mca(XSM_PRIV)`), and `unmmap_broken_page()` (`vmce.c:528`) returns `-EOPNOTSUPP` for non-dom0 PV domains before `inject_vmce()` is called. Thus no untrusted guest (including PV64 stub domains) reaches any compiled function in `asm/pv/traps.h`.

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `get_pcid_bits()` (`asm/pv/domain.h:46-55`): no sizes, counts, or indices; ORs `X86_CR3_NOFLUSH` (`1ULL << 63`) with constant 2-bit PCID flags `PCID_PV_XPTI` (`0x0002`), `PCID_PV_PRIV` (`0x0000`), and `PCID_PV_USER` (`0x0001`). Verified every consumer of `v->arch.cr3` and `cpu_info->pv_cr3` (`mm.c:518-548`, `mm.c:3378`, `pv/domain.c:482,486,558,564`, `x86_64/entry.S:191-221`, `gdbsx.c:75`, `pv/dom0_build.c:834`): bit 63 and PCID bits do not overlap `PADDR_MASK & PAGE_MASK` and are masked out when extracting MFNs.
- Checked `trace_pv_trap()`, `trace_pv_page_fault()`, `trace_trap_one_addr()`, `trace_trap_two_addr()`, `trace_ptwr_emulation()` (`asm/pv/trace.h:10-46`): pure argument-forwarding wrappers behind `if (unlikely(tb_init_done))`, which is constant `false` under `# CONFIG_TRACEBUFFER is not set`. No arithmetic, indexing, or size calculations in the header.
- Checked `pv_trap_callback_registered()` (`asm/pv/traps.h:24-28`): indexes `v->arch.pv.trap_ctxt[vector]` where `vector` is `uint8_t` (0..255) and `trap_ctxt` is allocated with `xzalloc_array(struct trap_info, X86_IDT_VECTORS)` where `X86_IDT_VECTORS == 256` (`pv/domain.c:353`, `asm/x86-defns.h:169`). Its sole caller (`vmce.c:412`) passes compile-time constant `X86_EXC_MC` (18).
- Checked `!CONFIG_PV` stubs (`asm/pv/traps.h:32-43`): constant returns or empty bodies, not built under `CONFIG_PV=y`.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked the only array indexing operation in the chunk: `v->arch.pv.trap_ctxt[vector].address` in `pv_trap_callback_registered()` (`asm/pv/traps.h:27`). `vector` is `uint8_t` (inherently bounded to `[0, 255]`, matching the 256-entry allocation), and its only call site passes constant `X86_EXC_MC` (`vmce.c:412`). No guest-controlled array index exists anywhere in the chunk.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles
- Checked all 13 functions and all macros in `asm/pv/domain.h`, `asm/pv/trace.h`, and `asm/pv/traps.h`. None access guest memory, dereference guest handles, or call `copy_from_guest` / `copy_to_guest` / `__copy_*`.
- Leads produced: none.

### (d) Locking, RCU, vCPU/domain teardown races, use-after-free
- Checked `get_pcid_bits()` (`asm/pv/domain.h:46-55`): reads `v->arch.flags` (`TF_kernel_mode`). Callers (`make_cr3` via `update_cr3`, `write_ptbase`, `toggle_guest_mode`) execute on the vCPU's own execution/context-switch path or during vCPU setup/dom0 build before the vCPU is runnable; `v` is live and `TF_kernel_mode` is owned by the running vCPU.
- Checked `pv_trap_callback_registered()` (`asm/pv/traps.h:24-28`): dereferences `v->arch.pv.trap_ctxt`. Verified `pv_vcpu_initialise()` (`pv/domain.c:353`) allocates `trap_ctxt` before `v->is_initialised` can become true, and `pv_vcpu_destroy()` (`pv/domain.c:337`) frees `trap_ctxt` only during `domain_destroy()` after RCU grace period, while caller `mc_memerr_dhandler()` holds `rcu_lock_domain_by_id()` (`mcaction.c:84-129`) and `inject_vmce()` checks `v->is_initialised` (`vmce.c:408`) and `!is_hvm_domain(d)` (`vmce.c:411`) before calling `pv_trap_callback_registered()`. Checked `struct arch_vcpu` union (`asm/domain.h:634-637`) to ensure `v->arch.pv` is never accessed on an HVM domain (`is_hvm_domain(d)` short-circuits the `||` at `vmce.c:411`). Also checked concurrent `do_set_trap_table()` (`pv/callback.c:350,370`): `trap_ctxt` is updated in-place without reallocating or freeing the pointer, so `trap_ctxt[X86_EXC_MC].address` cannot trigger UAF or NULL dereference; worst case on an unreachable dom0 race is a stale boolean read of whether the handler was registered.
- Checked `trace_*` (`asm/pv/trace.h:10-46`) and `!CONFIG_PV` stubs (`asm/pv/traps.h:32-43`): no shared state or pointer dereferences.
- Leads produced: none.

### (e) Reference counts and leaks/underflows on error paths
- Checked all 13 functions across the three headers: none acquire or release page, domain, grant, or RCU references.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked all 13 functions: none mutate any hypervisor or guest state (all are pure read-only helpers, dead-code-eliminated trace wrappers, or constant stubs).
- Leads produced: none.

### (g) Hypercall continuations, preemption, unbounded work
- Checked all 13 functions: all are O(1) non-looping inline functions with no continuations and no unbounded work.
- Leads produced: none.

### (h) `ASSERT()`-only checks, reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked `get_pcid_bits()` (`asm/pv/domain.h:52`): `ASSERT_UNREACHABLE()` exists only in the `#else` (`!CONFIG_PV`) branch, which is not compiled under Qubes (`CONFIG_PV=y`).
- Checked `asm/pv/trace.h` and `asm/pv/traps.h`: no `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls.
- Leads produced: none.

### (i) Uninitialised data copied to a guest
- Checked all 13 functions: none copy data to guest memory. Even if `CONFIG_TRACEBUFFER` were enabled (it is off in Qubes), trace records go only to dom0 via `XEN_SYSCTL_tbuf_op`, and the wrappers in `asm/pv/trace.h` perform no struct construction themselves.
- Leads produced: none.

### (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked `opt_pv32` macro (`asm/pv/domain.h:15-19`): `# CONFIG_PV32 is not set` in Qubes `xen/.config`, so `opt_pv32` expands to `false`, disabling PV32 paths consistently across `x86_64/mm.c`, `pv/domain.c`, and `spec_ctrl.c`.
- Checked `get_pcid_bits()` (`asm/pv/domain.h:46-55`): only called for PV64 domains with `d->arch.pv.pcid` enabled (`pv/domain.c:417` gates `pv.pcid` on `!is_pv_32bit_domain(d)`), never for HVM/PVH (`make_cr3` checks `is_pv_domain(d)` at `mm.c:519`; `write_ptbase` checks `is_pv_domain(d) && d->arch.pv.xpti` at `mm.c:532`).
- Checked `pv_trap_callback_registered()` (`asm/pv/traps.h:24-28`): caller `inject_vmce()` (`vmce.c:411`) gates on `is_hvm_domain(d) || pv_trap_callback_registered(...)`, avoiding union confusion between `v->arch.pv` and `v->arch.hvm`. Checked non-HVM non-PV domains (idle/system): `mc_memerr_dhandler()` filters `DOMID_XEN` (`mcaction.c:82`), `unmmap_broken_page()` rejects non-hardware non-HVM domains (`vmce.c:528`), and `inject_vmce()` checks `v->is_initialised` (`vmce.c:408`).
- Checked `asm/pv/trace.h`: passes raw `unsigned long` / `int` / `l1_pgentry_t` arguments; 32-bit vs 64-bit trace formatting lives in `xen/arch/x86/pv/trace.c` (uncompiled under Qubes).
- Leads produced: none.

### (k) XSM checks for stub domains or driver domains
- Checked all 13 functions: none perform privileged operations or bypass XSM. The only privileged indirect entry point (`do_mca` -> `mc_memerr_dhandler` -> `inject_vmce` -> `pv_trap_callback_registered`) enforces `xsm_do_mca(XSM_PRIV)` at `xen/arch/x86/cpu/mcheck/mce.c:1362` before copying guest data or injecting MCEs.
- Leads produced: none.

### (l) Chunk's own XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` records one XSA touching this chunk: `XSA-293` (`b2dd00574a4f` "x86/pv: Rewrite guest %cr4 handling from scratch", plus follow-up `eccc170053` "x86/pv: Don't have %cr4.fsgsbase active behind a guest kernels back") touching `xen/arch/x86/include/asm/pv/domain.h`.
- Re-checked the XSA-293 fix site in `asm/pv/domain.h:66-71`:
  - `PV_CR4_GUEST_MASK`: `(X86_CR4_TSD | X86_CR4_DE | X86_CR4_FSGSBASE | X86_CR4_OSXSAVE)`
  - `PV_CR4_GUEST_VISIBLE_MASK`: `(X86_CR4_PAE | X86_CR4_MCE | X86_CR4_OSFXSR | X86_CR4_OSXMMEXCPT)`
- Verified against all `X86_CR4_*` bits in `xen/arch/x86/include/asm/x86-defns.h:62-86` and their consumers `pv_fixup_guest_cr4()` (`pv/domain.c:150-169`) and `pv_make_cr4()` (`pv/domain.c:185-231`):
  - The two masks are disjoint (`BUILD_BUG_ON(PV_CR4_GUEST_MASK & PV_CR4_GUEST_VISIBLE_MASK)` at `pv/domain.c:161`).
  - Neither mask leaks privileged/hypervisor hardware bits (`VMXE`, `SMXE`, `SMEP`, `SMAP`, `PCIDE`, `PGE`, `PKE`, `CET`, `PKS`, `LASS`, `FRED`, `UMIP`, `LA57`) into the PV guest's view of CR4.
  - Every bit in `PV_CR4_GUEST_MASK` (`TSD`, `DE`, `FSGSBASE`, `OSXSAVE`) is gated by the domain's `cpu_policy` in `pv_fixup_guest_cr4()` (`pv/domain.c:155-158`), and `pv_make_cr4()` (`pv/domain.c:227-228`) clears `X86_CR4_FSGSBASE` for 64-bit PV guests unless the guest requested it, preventing the XSA-293 FSGSBASE leak/corruption class.
  - `asm/pv/trace.h` and `asm/pv/traps.h` have no XSA history entries.
- Leads produced: none.
