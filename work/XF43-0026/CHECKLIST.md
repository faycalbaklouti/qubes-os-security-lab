# Bug-Class Checklist — X43-0026

Chunk: `xen/arch/x86/include/asm/pv/domain.h:1-123`; `xen/arch/x86/include/asm/pv/shim.h:1-111` (tree `r43`, Qubes OS 4.3 `xen-hypervisor-4.19.6-9`).

Build configuration checked in `xen/.config`: `CONFIG_PV=y`, `CONFIG_PV32` unset, `CONFIG_XEN_GUEST` unset (so `CONFIG_PV_SHIM` and `CONFIG_PV_SHIM_EXCLUSIVE` are unset), `CONFIG_SHADOW_PAGING` unset, `CONFIG_XSM` unset, `CONFIG_DEBUG` unset.

## a. Sizes, counts and indices from a guest
- Checked `domain.h:46-55` (`get_pcid_bits`): performs only bitwise OR of compile-time constants (`X86_CR3_NOFLUSH`, `PCID_PV_XPTI`, `PCID_PV_PRIV`, `PCID_PV_USER`) using boolean `is_xpti` and single bit `v->arch.flags & TF_kernel_mode`. No arithmetic, sizes, counts, shifts, or indices.
- Checked `domain.h:15-19,35-37,68-73` (`opt_pv32`, `PCID_PV_*`, `PV_CR4_GUEST_MASK`, `PV_CR4_GUEST_VISIBLE_MASK`) and `domain.h:91-106` (`#else /* !CONFIG_PV */` stubs, not compiled under `CONFIG_PV=y`).
- Checked `shim.h:14-20` (`pv_shim` expands to `0`), `shim.h:79-82` (`get_initial_domain_id` takes `void` and returns literal `0`), and `shim.h:43-78,83-97` (`!CONFIG_PV_SHIM` stubs, dead-code-eliminated).
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all lines of `domain.h:1-123` and `shim.h:1-111`: neither header contains any array subscript, pointer arithmetic, or table lookup. `get_pcid_bits` (`domain.h:49-50`) selects between two compile-time constants (`0x0000` and `0x0001`).
- Leads: none.

## c. Guest memory access, double fetch, and guest handles
- Checked all lines of `domain.h:1-123` and `shim.h:1-111`: neither file calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or dereferences guest memory.
- Checked `shim.h:38-39`: `pv_shim_event_channel_op` and `pv_shim_grant_table_op` are forward declarations only inside `#ifdef CONFIG_PV_SHIM` (inactive in `r43`), and their call sites (`xen/common/grant_table.c:3704-3707`, `xen/common/compat/grant_table.c:70-73`, `xen/common/event_channel.c:1282-1285`) are wrapped in `#ifdef CONFIG_PV_SHIM`.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `get_pcid_bits` (`domain.h:46-55`) and its callers:
  - `make_cr3` (`xen/arch/x86/mm.c:526`) via `update_cr3` (`xen/arch/x86/mm.c:576`), called on `current` (`mm.c:3370`, `pv/domain.c:463`), on a paused/constructing vCPU (`domain.c:1517`), or during dom0 boot (`pv/dom0_build.c:815`);
  - `write_ptbase` (`xen/arch/x86/mm.c:542`), called on `current`, `idle_vcpu`, or the incoming vCPU during context switch (`domain.c:2083`);
  - `toggle_guest_mode` (`xen/arch/x86/pv/domain.c:540`), called on `current` (`entry.S:516`, `pv/iret.c:75`) or incoming `n` during failsafe delivery (`domain.c:1861`).
  None of these paths race on `v->arch.flags` or dereference a torn-down `struct vcpu`.
- Checked `get_initial_domain_id` (`shim.h:79-82`): accesses no memory or shared state; called only from `__init create_dom0` (`xen/arch/x86/setup.c:922`) at boot.
- Leads: none.

## e. Reference counts
- Checked `domain.h:1-123` and `shim.h:1-111`: no `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain_by_id`, or grant map count operations appear in either header.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `get_pcid_bits` (`domain.h:46-55`) and `get_initial_domain_id` (`shim.h:79-82`): both are pure functions with no side effects and no error paths.
- Checked inactive stubs in `domain.h:91-106` (`!CONFIG_PV`) and `shim.h:43-78,83-97` (`!CONFIG_PV_SHIM`): none mutate state.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `domain.h:1-123` and `shim.h:1-111`: no loops, hypercall continuations, or preemption logic exist in either header.
- Checked `xen/common/domain.c:1870-1871` and `1907-1908` where `pv_shim_cpu_up` and `pv_shim_cpu_down` (`shim.h:61-70`) are passed to `continue_hypercall_on_cpu`: both sites are guarded by `if ( pv_shim )` with `pv_shim` defined as `0` (`shim.h:19`), so they are dead-code-eliminated.
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every `ASSERT_UNREACHABLE()` in `domain.h`:
  - `domain.h:52` (`get_pcid_bits` `#else` branch): not compiled (`CONFIG_PV=y`).
  - `domain.h:100,105` (`pv_get_reg`, `pv_set_reg` under `#else /* !CONFIG_PV */`): not compiled (`CONFIG_PV=y`).
- Checked every `ASSERT_UNREACHABLE()` in `shim.h:43-97` (10 stubs under `#else /* !CONFIG_PV_SHIM */`) against every reference in `r43/xen/`:
  - `pv_shim_setup_dom` (`shim.h:50`): `xen/arch/x86/pv/dom0_build.c:968-969`, guarded by `if ( pv_shim )` (`0`).
  - `pv_shim_shutdown` (`shim.h:54`): `xen/common/domain.c:1085-1086`, guarded by `if ( pv_shim )` (`0`).
  - `pv_shim_inject_evtchn` (`shim.h:59`): `xen/drivers/char/consoled.c:90,127` (`obj-$(CONFIG_PV_SHIM)`) and `xen/arch/x86/guest/xen/xen.c:228-229` (under `else if ( pv_shim )` and `obj-$(CONFIG_XEN_GUEST)`).
  - `pv_shim_cpu_up` (`shim.h:63`): `xen/common/domain.c:1870-1871`, guarded by `if ( pv_shim )` (`0`).
  - `pv_shim_cpu_down` (`shim.h:68`): `xen/common/domain.c:1907-1908`, guarded by `if ( pv_shim )` (`0`).
  - `pv_shim_online_memory` (`shim.h:73`): `xen/common/memory.c:1445-1447` and `xen/common/compat/memory.c:152-154`, guarded by `if ( pv_shim && ... )` (`0`).
  - `pv_shim_offline_memory` (`shim.h:77`): `xen/common/memory.c:1468-1470`, guarded by `if ( pv_shim && ... )` (`0`).
  - `pv_shim_mem` (`shim.h:85`): `xen/arch/x86/dom0_build.c:329`, guarded by `pv_shim ? ...` (`0`).
  - `pv_shim_fixup_e820` (`shim.h:90`): `xen/arch/x86/guest/xen/xen.c:354-355`, guarded by `if ( pv_shim )` and `obj-$(CONFIG_XEN_GUEST)`.
  - `pv_shim_reserved_pages` (`shim.h:95`): `xen/common/page_alloc.c:370-372`, guarded by `if ( pv_shim )` (`0`).
  No guest-reachable path invokes any `ASSERT_UNREACHABLE()` stub, and none of the 10 stubs are emitted into `xen-syms`.
- Checked all consumers of `v->arch.cr3` and `cpu_info->pv_cr3` (`xen/arch/x86/mm.c:526,542,3379`, `xen/arch/x86/pv/domain.c:481,540,546`, `xen/arch/x86/flushtlb.c:146-180`, `xen/arch/x86/x86_64/entry.S:161-190`, `xen/arch/x86/pv/dom0_build.c:818`, `xen/arch/x86/gdbsx.c:75`): `CR4.PCIDE` is enabled before loading a PCID/NOFLUSH CR3, and all physical-address consumers mask out `X86_CR3_NOFLUSH` and `X86_CR3_PCID_MASK`.
- Leads: none.

## i. Uninitialised data copied to a guest
- Checked `domain.h:1-123` and `shim.h:1-111`: neither file allocates or copies structures to guest memory.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked `domain.h:15-19`: `CONFIG_PV32` is unset in `r43/xen/.config`, so `opt_pv32` expands to `false` everywhere (`xen/arch/x86/x86_64/mm.c`, `xen/arch/x86/x86_64/compat/mm.c`, `xen/arch/x86/pv/domain.c:238`, `xen/arch/x86/spec_ctrl.c:2218`).
- Checked `get_pcid_bits` (`domain.h:46-55`) across PV/HVM/PVH: `make_cr3` (`xen/arch/x86/mm.c:525`) checks `is_pv_domain(d) && d->arch.pv.pcid`, and `pv_domain_initialise` (`xen/arch/x86/pv/domain.c:416`) restricts `d->arch.pv.pcid` to 64-bit PV domains (`!is_pv_32bit_domain(d)`), so HVM and PVH domains never receive PV PCID bits in `v->arch.cr3` (for example in `vmx.c:1645` `HOST_CR3`).
- Checked `xen/common/compat/memory.c:152-154`: compat `pv_shim_online_memory` call is guarded by `if ( pv_shim && ... )` (`0`).
- Leads: none.

## k. XSM checks
- Checked `domain.h:1-123` and `shim.h:1-111`: neither header implements privileged operations or XSM hooks (`CONFIG_XSM` is unset in `r43/xen/.config`). `get_initial_domain_id` (`shim.h:79-82`) runs only during host boot in `__init create_dom0` (`xen/arch/x86/setup.c:922`) to create dom0 (`domid 0`, `CDF_privileged`).
- Leads: none.

## l. Chunk XSA history
- `xen/arch/x86/include/asm/pv/domain.h`: touched by XSA-293 (`b2dd00574a4f`, "x86/pv: Rewrite guest %cr4 handling from scratch"), which introduced `PV_CR4_GUEST_MASK`, `PV_CR4_GUEST_VISIBLE_MASK`, `pv_fixup_guest_cr4`, and `pv_make_cr4` to prevent leaking host CR4 bits (such as `VMXE`) and leaving `CR4.FSGSBASE` active behind a 64-bit PV guest kernel's back. Checked `domain.h:68-73` and their consumers in `xen/arch/x86/pv/domain.c:147-228`: the two masks are disjoint (enforced by `BUILD_BUG_ON` at `pv/domain.c:158`), all four bits in `PV_CR4_GUEST_MASK` (`TSD`, `DE`, `FSGSBASE`, `OSXSAVE`) are gated on `d->arch.cpu_policy` in `pv_fixup_guest_cr4`, `PV_CR4_GUEST_VISIBLE_MASK` exposes only `PAE | MCE | OSFXSR | OSXMMEXCPT`, and `pv_make_cr4` derives hardware CR4 from `mmu_cr4_features` rather than `read_cr4()`. Also checked `PCID_PV_*` and `get_pcid_bits` (`domain.h:35-55`) for analogous CR3 bit leaks or TLB-flush mismatches (`flushtlb.c:98-99,179-180,219-225`): all four PCID values (`0..3`) are flushed consistently.
- `xen/arch/x86/include/asm/pv/shim.h`: no XSA history in `xsa-history.tsv` (confirmed in upstream git history).
- Leads: none.
