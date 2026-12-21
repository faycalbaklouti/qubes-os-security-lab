# Bug-Class Checklist — X44-0026 (`xen/arch/x86/cpu/mcheck/vmce.c:1-559`, tree `r44`)

Scope note check against `scope.tsv`:
- `scope.tsv` describes `vmce.c` as reached by every HVM or PVH qube via HVM/PVH emulation and VM exits. In the code, PV64 domains (including Qubes PV64 stub domains) also reach `vmce_rdmsr()` and `vmce_wrmsr()` via `priv_op_read_msr()` (`xen/arch/x86/pv/emul-priv-op.c:903`) and `priv_op_write_msr()` (`xen/arch/x86/pv/emul-priv-op.c:1072`) -> `guest_{rd,wr}msr()`. In addition, a PV64 stub domain can reach `vmce_enable_mca_cap()` for its target HVM domain via `HVMOP_set_param(HVM_PARAM_MCA_CAP)` (`xen/arch/x86/hvm/hvm.c:4137, 4371`), because `xsm_hvm_param(XSM_TARGET)` falls through to `XSM_DM_PRIV` (`xen/include/xsm/dummy.h:84-96`) and `d != current->domain` passes `hvm_allow_set_param()` (`hvm.c:4180`). Conversely, `vmce_restore_vcpu()`, `vmce_save_vcpu_ctxt()`, `vmce_load_vcpu_ctxt()` require dom0-only `XSM_PRIV` domctls (`CONFIG_MEM_SHARING` is unset), `__hvm_register_VMCE_VCPU_save_and_restore()` is boot-time `__init`, and `inject_vmce()`, `vcpu_fill_mc_msrs()`, `fill_vmsr_data()`, and `unmmap_broken_page()` are invoked only from `mce_softirq()` (host hardware `#MC` delayed recovery) or dom0-only `do_mca()` (`xsm_do_mca(XSM_PRIV)`).

## a. Sizes, counts, and indices from a guest
- Checked `bank = (msr - MSR_IA32_MC0_CTL) / 4` in `bank_mce_rdmsr()` (`vmce.c:95`) and `bank_mce_wrmsr()` (`vmce.c:237`): `msr` is `uint32_t`, `MSR_IA32_MC0_CTL` is `0x400`. When `msr < 0x400`, unsigned subtraction wraps to `>= 0xfffffc00` (`bank >= 0x3fffff00`), but `switch ( msr & (-MSR_IA32_MC0_CTL | 3) )` (`msr & 0xfffffc03`, lines `99` and `239`) matches `MSR_IA32_MC0_{CTL,STATUS,ADDR,MISC}` (`0x400..0x403`) only for `msr` in `0x400..0x7ff` (`bank` in `0..255`), and `bank < GUEST_MC_BANK_NUM` (`2`, lines `109, 119, 129, 253, 262, 271`) bounds architectural array indexing into `v->arch.vmce.bank[]`.
- Checked `mce_bank_msr()` (`mce.h:165-172`) and `mce_vendor_bank_msr()` (`mce.h:138-163`): `MCG_CAP_COUNT` is `0xff` (max 255), so `MSR_IA32_MCx_CTL(255) = 0x7fc` and `MSR_IA32_MCx_CTL2(255) = 0x37f` cannot overflow `uint32_t`. Under Qubes defaults, `mcg_cap & MCG_CAP_COUNT == GUEST_MC_BANK_NUM == 2`.
- Checked `vmce_init_vcpu()` (`vmce.c:56`): constant loop bound `GUEST_MC_BANK_NUM` (`2`) matches `struct vmce_bank bank[GUEST_MC_BANK_NUM]` (`xen/arch/x86/include/asm/mce.h:33`).
- Checked `vmce_load_vcpu_ctxt()` (`vmce.c:372`): unsigned `vcpuid >= d->max_vcpus || (v = d->vcpu[vcpuid]) == NULL` checked before use (dom0-only `XSM_PRIV`).
- Checked `fill_vmsr_data()` (`vmce.c:474-475`): `vmce_vcpuid` is `int` (`VMCE_INJECT_BROADCAST = -1` or `mc_vcpuid` from host `#MC` `global->mc_vcpuid` in `mcaction.c:95-110`, not guest-controlled).
- Checked `vmce_enable_mca_cap()` (`vmce.c:547`): bitmask check `cap & ~XEN_HVM_MCA_CAP_MASK` rejects all unsupported bits (`XEN_HVM_MCA_CAP_MASK == 1ULL`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `bank_mce_rdmsr()` (`vmce.c:95, 109-136`) and `bank_mce_wrmsr()` (`vmce.c:237, 253-273`), along with the gating call `mce_bank_msr(cur, msr)` in `vmce_rdmsr()` (`vmce.c:221`) and `vmce_wrmsr()` (`vmce.c:344`):
  - `guest_rdmsr()` (`xen/arch/x86/msr.c:220`) and `guest_wrmsr()` (`xen/arch/x86/msr.c:540`) dispatch `MSR_IA32_MCx_CTL(0) ... MSR_IA32_MCx_MISC(31)` (`0x400..0x47f`, 32 banks) into `vmce_rdmsr()` / `vmce_wrmsr()`.
  - `bank = (msr - MSR_IA32_MC0_CTL) / 4` is controlled by the guest's `ECX` register in `RDMSR`/`WRMSR` (`0..31` inside the `guest_{rd,wr}msr` range, up to `255` under `switch (msr & 0xfffffc03)`).
  - Neither `mce_bank_msr()` (`mce.h:167-168`) uses `evaluate_nospec()`, nor do `bank_mce_rdmsr()` (`vmce.c:109-135`) and `bank_mce_wrmsr()` (`vmce.c:253-272`) apply `array_index_nospec(bank, GUEST_MC_BANK_NUM)` before indexing `v->arch.vmce.bank[bank]`.
  - In `bank_mce_rdmsr()`, lines `112`, `122`, and `132` also immediately branch on the loaded value (`if ( *val ) mce_printk(...)`).
  - Checked comparable MSR-indexed array accesses in Xen x86: `guest_rdmsr()` (`xen/arch/x86/msr.c:360`), `guest_wrmsr()` (`xen/arch/x86/msr.c:674`), `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3595, 3602, 3612`), and `viridian_synic_rdmsr()` (`xen/arch/x86/hvm/viridian/synic.c:264`) all use `array_index_nospec()` / `array_access_nospec()`.
- Checked all other array accesses in `vmce.c`: `vmce_init_vcpu()` (constant loop 0..1), `vmce_restore_vcpu()` / `vmce_save_vcpu_ctxt()` (constant indices 0, 1; dom0-only), `vmce_load_vcpu_ctxt()` (`d->vcpu[vcpuid]`, dom0-only), `vcpu_fill_mc_msrs()` (constant index 1), `fill_vmsr_data()` (`d->vcpu[0]` and `d->vcpu[vmce_vcpuid]`, host MCE telemetry / dom0-only).
- Leads produced: `X44-0026-01`.

## c. Guest memory read twice (double fetch) and guest handle copies
- Checked all 559 lines of `vmce.c`: there are zero `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, or `hvm_copy_*` calls in the file.
- `vmce_load_vcpu_ctxt()` (`vmce.c:379`) reads via `hvm_load_entry_zeroextend()` from Xen's private `xmalloc` buffer `c.data` already copied from dom0 in `XEN_DOMCTL_sethvmcontext` (`xen/arch/x86/domctl.c:465-468`).
- `vmce_rdmsr()`, `vmce_wrmsr()`, and `vmce_enable_mca_cap()` receive scalar register/hypercall values (`uint32_t msr`, `uint64_t val`, `uint64_t cap`) already copied into kernel variables by their callers.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked `v->arch.vmce.lock`:
  - Initialized in `vmce_init_vcpu()` (`vmce.c:59`) during `arch_vcpu_create()`.
  - Acquired and symmetrically released on every path in `vmce_rdmsr()` (`vmce.c:178, 225`), `vmce_wrmsr()` (`vmce.c:311, 348`), and `vcpu_fill_mc_msrs()` (`vmce.c:444, 455`).
  - Context interaction checked: `vcpu_fill_mc_msrs()` runs only from `mce_softirq()` (`mce.c:1871-1874`, softirq context with IRQs enabled, never `#MC` or hardirq context). Because Xen only invokes `do_softirq()` at explicit preemption points and never preempts hypervisor code holding a spinlock, `spin_lock(&cur->arch.vmce.lock)` in `vmce_rdmsr()`/`vmce_wrmsr()` cannot self-deadlock with `mce_softirq()`.
  - Unlocked reads/writes of `v->arch.vmce` observed:
    - `vmce_restore_vcpu()` (`vmce.c:80-83`) and `vmce_save_vcpu_ctxt()` (`vmce.c:355-360`): callers pause the domain (`XEN_DOMCTL_sethvmcontext` / `gethvmcontext` / `set_ext_vcpucontext` at `domctl.c:471, 513, 852, 874`).
    - `vcpu_fill_mc_msrs()` (`vmce.c:437`): checks `v->arch.vmce.mcg_status & MCG_STATUS_MCIP` before acquiring `v->arch.vmce.lock` at line `444`. A concurrent `vmce_wrmsr(MSR_IA32_MCG_STATUS)` on another pCPU of `d` can race this pre-check; the effect is confined to `d` itself during hardware MCE delivery (either overwriting `mcg_status` or returning `-EBUSY` and crashing `d`).
    - `vmce_enable_mca_cap()` (`vmce.c:555`): sets `v->arch.vmce.mcg_cap |= MCG_LMCE_P` without `v->arch.vmce.lock` and without pausing `d`, while reachable by `d`'s stubdom via `HVMOP_set_param` (`hvm.c:4371`). Concurrent calls on two stubdom vCPUs (`value = 1` vs `0`) can also race the write-once check in `hvm_allow_set_param()` (`hvm.c:4200-4203`) so `params[HVM_PARAM_MCA_CAP]` ends at `0` while `mcg_cap` has `MCG_LMCE_P` set. Access is an aligned 64-bit bit-OR on `d`'s own vCPUs under `rcu_lock_domain_by_any_id(a.domid)` (`hvm.c:4399`).
- Checked P2M locking in `unmmap_broken_page()` (`vmce.c:532-538`): `get_gfn_query()` takes `gfn_lock` (`mm_write_lock`, recursive in `mm-locks.h:128-143`), `p2m_change_type_one()` recurses on `gfn_lock` and releases one level, and `put_gfn()` releases the outer level on all paths. Checked `barrier.c:19-53`: `mce_softirq()` rendezvous spins with interrupts enabled, so IPIs from EPT shootdowns do not deadlock.
- Checked RCU/teardown lifetimes: `mc_memerr_dhandler()` holds `rcu_lock_domain_by_id()` (`mcaction.c:84-129, 142`) across `unmmap_broken_page()`, `fill_vmsr_data()`, and `inject_vmce()`; `hvmop_set_param()` holds `rcu_lock_domain_by_any_id()` (`hvm.c:4399-4407`) across `vmce_enable_mca_cap()`. `d->vcpu` is freed only in RCU teardown (`complete_domain_destroy()`).
- Leads produced: none.

## e. Reference counts on every path
- Checked all functions in `vmce.c`: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`/`rcu_unlock_domain`, or grant map count operations occur directly in `vmce.c`.
- Checked `get_gfn_query()` / `put_gfn()` pairing in `unmmap_broken_page()` (`vmce.c:532, 538`): `put_gfn(d, gfn)` is reached unconditionally after `get_gfn_query()` regardless of whether `p2m_to_mask(pt) & P2M_UNMAP_TYPES` is true or what `p2m_change_type_one()` returns.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `vmce_restore_vcpu()` (`vmce.c:71-83`): capability validation returns `-EINVAL` before modifying any `v->arch.vmce` fields.
- Checked `vmce_rdmsr()` (`vmce.c:171-228`) and `vmce_wrmsr()` (`vmce.c:306-350`): single-MSR operations; error paths leave `v->arch.vmce` unchanged and unlock `vmce.lock`.
- Checked `inject_vmce()` (`vmce.c:402-428`) and `fill_vmsr_data()` (`vmce.c:486-499`): on broadcast failure (`-EBUSY` on a secondary vCPU after vCPU 0 succeeded), earlier vCPUs retain updated `mcg_status`/`bank[1]`/`mce_pending`, but the sole caller `mc_memerr_dhandler()` (`mcaction.c:114-127, 140-142`) immediately calls `domain_crash(d)` on any error return.
- Checked `vmce_enable_mca_cap()` (`vmce.c:547-556`): validates `cap` and `lmce_support` before the `for_each_vcpu` loop; no error can occur mid-loop.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all 14 functions in `vmce.c`: no hypercall continuations exist.
- Checked all loops: `vmce_init_vcpu()` (`vmce.c:56`, constant 2 iterations); `inject_vmce()` (`vmce.c:402`), `fill_vmsr_data()` (`vmce.c:489`), and `vmce_enable_mca_cap()` (`vmce.c:554`) each iterate `for_each_vcpu(d, v)` with constant-time body per vCPU, bounded by `d->max_vcpus` (dom0-configured).
- Leads produced: none.

## h. Debug-only `ASSERT()` checks and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked `ASSERT()` sites in `vmce.c` (compiled out under Qubes `# CONFIG_DEBUG is not set`):
  - `fill_vmsr_data()` (`vmce.c:474`): `ASSERT(vmce_vcpuid >= 0 && vmce_vcpuid < d->max_vcpus)`. `vmce_vcpuid` comes from `mcaction.c:95-110` (`global->mc_vcpuid` captured from host `#MC` context where `d->vcpu[mc_vcpuid]` was already dereferenced at `mcaction.c:106`, or dom0 `do_mca`), not from guest input.
  - `unmmap_broken_page()` (`vmce.c:535`): `ASSERT(mfn_eq(r_mfn, mfn))`. Compiled out in release builds; if `r_mfn != mfn` (mismatched M2P/P2M), `p2m_change_type_one()` proceeds to mark `gfn` (backing `r_mfn`, not `mfn`) as `p2m_ram_broken` and returns `0`, reporting recovery while leaving `mfn` unmapped at the wrong GFN.
- Checked `BUG()`/`BUG_ON()` in callees reachable from `vmce.c`:
  - `unmmap_broken_page()` (`vmce.c:503-506, 533-536`): `P2M_UNMAP_TYPES` explicitly includes `p2m_to_mask(p2m_mmio_direct)`, passing `pt == p2m_mmio_direct` to `p2m_change_type_one(d, gfn, pt, p2m_ram_broken)`. At `xen/arch/x86/mm/p2m.c:829`, `p2m_change_type_one()` executes `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` (active in release builds), and `p2m_is_special(p2m_mmio_direct)` is unconditionally true (`xen/arch/x86/include/asm/p2m.h:151-153, 183`, introduced by commit `0bf755e2c8` / XSA-378).
- Leads produced: `X44-0026-02`.

## i. Uninitialized data copied to a guest
- Checked `vmce_rdmsr()` (`vmce.c:176`) and `bank_mce_rdmsr()` (`vmce.c:97`): `*val = 0` is assigned unconditionally on entry before any `switch` or helper call.
- Checked `vmce_save_vcpu_ctxt()` (`vmce.c:355-360`): `struct hvm_vmce_vcpu` (`xen/include/public/arch-x86/hvm/save.h:601-606`) contains four `uint64_t` fields with zero structure padding, all four initialized via designated initializers (dom0-only path).
- Leads produced: none.

## j. 32-bit compat translation, PV vs HVM/PVH differences, and other vCPUs
- Checked 32-bit compat: no compat structures or translation exist in `vmce.c`; `CONFIG_PV32` is unset in Qubes `xen/.config`.
- Checked PV vs HVM/PVH differences:
  - Both HVM/PVH (`hvm_msr_{read,write}_intercept`) and PV64 (`priv_op_{read,write}_msr`) route MCE MSRs through `guest_{rd,wr}msr()` -> `vmce_{rd,wr}msr()`.
  - `guest_rdmsr()` (`msr.c:222`) and `guest_wrmsr()` (`msr.c:542`) only check `vmce_{rd,wr}msr(...) < 0` for `#GP`; unhandled banks returning `0` are treated as RAZ/WI (`X86EMUL_OKAY`).
  - `vmce_{rd,wr}msr()` use `current` rather than a `struct vcpu *v` argument; verified that non-`current` callers of `guest_{rd,wr}msr()` (`hvm_save_cpu_msrs`, `hvm_load_cpu_msrs`, `XEN_DOMCTL_{get,set}_vcpu_msrs`) whitelist specific non-MCE MSRs and cannot dispatch MCE MSRs to `vmce_{rd,wr}msr()`.
  - `inject_vmce()` (`vmce.c:411-412`) checks `is_hvm_domain(d) || pv_trap_callback_registered(v, X86_EXC_MC)`.
  - `unmmap_broken_page()` (`vmce.c:528`) returns `-EOPNOTSUPP` for PV domains (`!is_hvm_domain(d)`) or shadow paging (`paging_mode_shadow(d)`), causing `mc_memerr_dhandler()` to crash the PV domain on an uncorrectable memory error.
- Checked other-vCPU operations: `vmce_{rd,wr}msr()` touch only `current`; `inject_vmce()`, `fill_vmsr_data()`, and `vmce_enable_mca_cap()` iterate `d`'s vCPUs under caller's RCU domain lock.
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked `vmce_restore_vcpu()`, `vmce_save_vcpu_ctxt()`, `vmce_load_vcpu_ctxt()`: all reachable only via `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, or `XEN_DOMCTL_set_ext_vcpucontext`, gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, `is_control_domain` only; `CONFIG_MEM_SHARING` is unset).
- Checked `inject_vmce()`, `vcpu_fill_mc_msrs()`, `fill_vmsr_data()`, `unmmap_broken_page()`: reachable only via host hardware `#MC` softirq (`mce_softirq`) or `do_mca()`, which checks `xsm_do_mca(XSM_PRIV)` (`xen/arch/x86/cpu/mcheck/mce.c:1362`).
- Checked `vmce_enable_mca_cap()`: reachable via `HVMOP_set_param(HVM_PARAM_MCA_CAP)` (`hvm.c:4371`), gated by `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`hvm.c:4137`) plus `if ( d == current->domain ) rc = -EPERM` (`hvm.c:4180`). Under dummy XSM (`dummy.h:84-99`), a stub domain (`src->target == d`) passes `XSM_DM_PRIV` and can enable `MCG_LMCE_P` on its own target domain `d` (consistent with other `default:` HVM params in `hvm_allow_set_param()`, with no cross-domain or host impact). Driver domains cannot target other domains.
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: no XSAs are recorded for `xen/arch/x86/cpu/mcheck/vmce.c` or any other file in `xen/arch/x86/cpu/mcheck/`.
- Checked upstream commit `0bf755e2c8` (part of XSA-378, `x86/p2m: introduce p2m_is_special()`), which added `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` to `p2m_change_type_one()` without updating `unmmap_broken_page()`'s `P2M_UNMAP_TYPES` mask in `vmce.c:506`.
- Leads produced: `X44-0026-02`.
