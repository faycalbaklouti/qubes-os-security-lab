# Bug-Class Checklist — X44-0058 (`xen/arch/x86/hvm/vmx/vmx.c:1-1475`)

Chunk scope: `xen/arch/x86/hvm/vmx/vmx.c:1-1475` (47 functions, tree `r44`, Xen 4.22.0 + Qubes patches, `# CONFIG_DEBUG is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_XSM is not set`, `# CONFIG_VMTRACE is not set`).

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `vmx_get_segment_register` (`vmx.c:1239-1278`) and `vmx_set_segment_register` (`vmx.c:1315-1388`): `enum x86_segment seg` is unsigned (`0..9` handled by switch, `default: BUG()`). `vm86_saved_seg` has `x86_seg_tr + 1` (7) elements (`vmcs.h:175`), guarded by `seg <= x86_seg_tr` (`vmx.c:1275,1315`), and `1u << seg` shifts by at most 6. Emulation callers bound `idx < ARRAY_SIZE(hvmemul_ctxt->seg_reg)` (10) in `hvmemul_get_seg_reg` (`emulate.c:3021`); direct callers pass enum constants in `0..9` or 3-bit VMX segment fields (`vvmx.c:422`).
- Checked `vmx_set_segment_register` (`vmx.c:1329`): `limit = ((val & ~VM86_TSS_UPDATED) >> 32) - 1`. Verified `HVM_PARAM_VM86_TSS_SIZED` in `hvm.c:4350-4368` enforces `(value >> 32) >= sizeof(struct tss32)` (104) and caps at 8329 before setting `VM86_TSS_UPDATED`, and `HVM_PARAM_VM86_TSS` (`hvm.c:4345-4346`) stores 0 or `(128ULL << 32) | VM86_TSS_UPDATED | value`, so `limit` cannot underflow when `val != 0`.
- Checked `vmx_pi_switch_to` (`vmx.c:150-151`), `vmx_vcpu_block` (`vmx.c:129-130`), `vmx_pi_desc_fixup` (`vmx.c:255-256`), and `vmx_pi_hooks_assign` (`vmx.c:344-345`): `dest = cpu_physical_id(cpu)` is host-only; `MASK_INSR(dest, PI_xAPIC_NDST_MASK)` properly shifts into bits 15:8 when `!x2apic_enabled`.
- Checked `vmx_vmcs_restore` (`vmx.c:1030-1044`, dom0-only): validates `pending_type` (`!= 1 && <= 6`), `pending_reserved == 0`, and `error_code` fitting in `uint16_t`.
- Checked `vmx_init_ipt` (`vmx.c:624-635`): body is compiled out because `CONFIG_VMTRACE` is disabled in `r44/xen/.config`.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing in `vmx.c:1-1475`: `vm86_saved_seg[seg]` (`vmx.c:1278,1318`, reached only when `vmx_realmode` is active on CPUs lacking Unrestricted Guest; `seg` comes from instruction decoding / constant segment enum, not an arbitrary guest index), `v->arch.dr[0..3]` (`vmx.c:933-936,949-952`, constant indices), `guest_cr[0/3/4]` (`vmx.c:911,1018-1019,1053`, constant indices), `params[HVM_PARAM_VM86_TSS_SIZED]` (`vmx.c:1323`, constant index), and `per_cpu(vmx_pi_blocking, cpu)` (`vmx.c:97-98,107,122,206-207,248,259`, host pCPU id).
- Leads produced: none.

### c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked the entire chunk `vmx.c:1-1475` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and `hvm_copy_*`: none appear directly in lines 1-1475. The only guest-memory access called from the chunk is `hvm_prepare_vm86_tss(v, base, limit)` at `vmx.c:1333` (writes the zeroed VM86 TSS and `iomap` offset to guest physical memory using validated `base`/`limit` from `HVM_PARAM_VM86_TSS_SIZED`).
- Leads produced: none.

### d. Locking, lock ordering, RCU, vCPU/domain teardown races, use-after-free
- Checked `vmx_vcpu_block` (`vmx.c:101-133`), `vmx_pi_unblock_vcpu` (`vmx.c:156-192`), `vmx_pi_desc_fixup` (`vmx.c:201-269`), `vmx_pi_hooks_assign` (`vmx.c:315-349`), `vmx_pi_hooks_deassign` (`vmx.c:352-391`), and external callers `do_poll` (`sched/core.c:1449-1521`), `do_multicall` (`multicall.c:36-119`), `pi_wakeup_interrupt` (`vmx.c:2922-2951`), and `vmx_vmenter_helper` (`vmx.c:4930-4945`).
  - Found double-insertion corruption of `per_cpu(vmx_pi_blocking, cpu).list` in `vmx_vcpu_block` (`vmx.c:111-123`) when `do_poll()` exits early via `goto out:` without unblocking and a second `SCHEDOP_poll`/`SCHEDOP_block` runs in the same `HYPERVISOR_multicall` before `vmx_vmenter_helper`, producing a self-loop, poisoned list entries remaining linked after `list_del`, and UAF after domain destruction (`X44-0058-01`).
  - Found TOCTOU lock mismatch in `vmx_pi_unblock_vcpu` (`vmx.c:169-191`) when racing with `vmx_pi_desc_fixup` (`vmx.c:247-262`): `vmx_pi_unblock_vcpu` reads `pi_blocking.lock` locklessly, acquires that lock, and checks only `!= NULL` instead of `== pi_blocking_list_lock` (guarded only by debug-only `ASSERT` at line 186), mutating `new_cpu`'s list without holding `new_lock` (`X44-0058-02`).
  - Checked `vmx_pi_desc_fixup` (`vmx.c:218-268`) lock order (`old_lock` then `new_lock`): serialized globally by `cpu_hotplug_begin()` (`xen/common/cpu.c`) so two CPUs cannot run `vmx_pi_desc_fixup` concurrently, avoiding AB-BA deadlock.
  - Checked `vmx_pi_hooks_assign` (`vmx.c:315-349`, dom0-only under `pcidevs_lock`) and `vmx_pi_hooks_deassign` (`vmx.c:352-391`, pauses domain under `pcidevs_lock`).
- Checked `vmx_pi_update_irte` (`vmx.c:397-441`): callers hold `pcidevs_lock()` (`x86/domctl.c:638,672`) or `d->pci_lock` (`vmsi.c`), serializing `msi_desc` updates and protecting `msi_desc->dev` lifetime across `spin_unlock_irq(&desc->lock)` at `vmx.c:420`.
- Checked `vmx_ctxt_switch_from` (`vmx.c:1131-1159`): `vmx_vmcs_reload(v)` at line 1150 runs with IRQs disabled when `!v->is_running` so a remote `vmx_vmcs_enter` cannot steal the VMCS mid-switch.
- Checked `vmx_get_segment_register` (`vmx.c:1218-1262`), `vmx_set_segment_register` (`vmx.c:1366-1390`), `vmx_set_guest_pat` (`vmx.c:1399-1401`), `vmx_get_guest_pat` (`vmx.c:1411-1413`), `_vmx_get_cpl` (`vmx.c:1184-1186`), `vmx_cpuid_policy_changed` (`vmx.c:810,898`), `vmx_vmcs_save` (`vmx.c:974,990`), and `vmx_vmcs_restore` (`vmx.c:1051,1079`): all pair `vmx_vmcs_enter`/`try_enter` with `vmx_vmcs_exit` on every path (except `BUG()` default arms).
- Checked `shadow_handle_cd` (`vmx.c:1441-1475`): not built (`# CONFIG_SHADOW_PAGING is not set`).
- Leads produced: `X44-0058-01`, `X44-0058-02`.

### e. Reference counts (leaks and underflows on every error path)
- Checked `vmx_restore_cr0_cr3` (`vmx.c:998-1016`, dom0-only and shadow-only, dead without `CONFIG_SHADOW_PAGING`): calls `get_page_from_gfn` and returns `-EINVAL` before `put_page` of old `guest_table` on failure.
- Checked `vmx_domain_initialise` (`vmx.c:594`) / `vmx_domain_relinquish_resources` (`vmx.c:600-603`): `vmx_free_vlapic_mapping` (`vmx.c:3575-3587`) zeroes `apic_access_mfn` before releasing `put_page_alloc_ref` and `put_page_and_type`, making repeated calls idempotent.
- Checked `vmx_vcpu_initialise` (`vmx.c:648-677`): unwinds `vmx_create_vmcs` via `vmx_destroy_vmcs` if `vmx_vcpu_enable_pml` fails.
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked `do_poll` (`sched/core.c:1468-1520`) calling `vmx_vcpu_block` (`vmx.c:101-133`): on early error (`-EFAULT` from `__copy_from_guest_offset`, `-EINVAL` from `evtchn_port_poll`) or immediate event wakeup, `do_poll` clears `_VPF_blocked` and returns without removing `v` from `per_cpu(vmx_pi_blocking)` or clearing `pi_blocking.lock`, relying on VM entry (`vmx_pi_do_resume`) which does not happen between multicall subcalls (`X44-0058-01`).
- Checked `vmx_pi_update_irte` (`vmx.c:416-435`): mutates `msi_desc->pi_desc` and `msi_desc->gvec` before `iommu_update_ire_from_msi`; verified `pt_irq_create_bind` (`passthrough/x86/hvm.c:388-392`) calls `pt_irq_destroy_bind` -> `hvm_pi_update_irte(NULL, pirq, 0)` on any non-zero error, clearing them.
- Checked `vmx_cpuid_policy_changed` (`vmx.c:851-854,900-904`) and `vmx_load_vmcs_ctxt` (`vmx.c:1121-1126`): both call `domain_crash(v->domain)` on error so half-updated VMCS state cannot run.
- Leads produced: `X44-0058-01`.

### g. Hypercall continuations and preemption (guest-controlled counters, unbounded work)
- Checked `do_multicall` (`multicall.c:54-111`) interacting with `do_poll` -> `vmx_vcpu_block`: when `do_poll` returns an error (`-EFAULT`/`-EINVAL`) with no pending events, neither `SCHEDULE_SOFTIRQ` nor `local_events_need_delivery()` is set, so `hypercall_preempt_check()` (`sched.h:954`) is false and `do_multicall` immediately dispatches the next subcall without exiting to `vmx_vmenter_helper` (`X44-0058-01`).
- Checked loops in `vmx.c:1-1475`: `vmx_pi_desc_fixup` (`vmx.c:220`, host CPU offline only), `vmx_pi_hooks_assign` (`vmx.c:335`, bounded by `d->max_vcpus`, dom0-only), `vmx_pi_hooks_deassign` (`vmx.c:387`, bounded by `d->max_vcpus`, dom0-only), `domain_exit_uc_mode` (`vmx.c:1423`, not built). No guest-controlled loop counters in chunk.
- Leads produced: `X44-0058-01`.

### h. Release-mode vanished `ASSERT()` checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked every `ASSERT()`, `ASSERT_UNREACHABLE()`, `BUG()`, and `domain_crash()` in `vmx.c:1-1475` (Qubes builds with `# CONFIG_DEBUG is not set`, compiling out all `ASSERT`s):
  - `vmx.c:119`: `ASSERT(old_lock == NULL)` in `vmx_vcpu_block` — sole guard against double insertion into `per_cpu(vmx_pi_blocking)` (`X44-0058-01`).
  - `vmx.c:125,129`: `ASSERT(!pi_test_sn(pi_desc))` and `ASSERT(pi_desc->ndst == ...)` in `vmx_vcpu_block` — valid on normal single block of current vCPU.
  - `vmx.c:186`: `ASSERT(v->arch.hvm.vmx.pi_blocking.lock == pi_blocking_list_lock)` in `vmx_pi_unblock_vcpu` — sole guard against wrong-lock `list_del` when racing with `vmx_pi_desc_fixup` (`X44-0058-02`).
  - `vmx.c:196`: `ASSERT(!test_bit(_VPF_blocked, &v->pause_flags))` in `vmx_pi_do_resume` — safe because `do_softirq` runs `SCHEDULE_SOFTIRQ` before `vmx_vmenter_helper`.
  - `vmx.c:252`: `ASSERT(vmx->pi_blocking.lock == old_lock)` in `vmx_pi_desc_fixup` — holds under `old_lock` unless list was already corrupted by `X44-0058-01` or `X44-0058-02`.
  - `vmx.c:322,359,367`: dom0-only PI assign/deassign assertions.
  - `vmx.c:422,431`: `ASSERT_PDEV_LIST_IS_READ_LOCKED` and `ASSERT_UNREACHABLE()` (followed by `rc = -EILSEQ`) in `vmx_pi_update_irte`.
  - `vmx.c:614,616,619`: dom0-only `domain_creation_finished` assertions and `domain_crash`.
  - `vmx.c:631,632`: compiled out (`# CONFIG_VMTRACE is not set`).
  - `vmx.c:903`: `domain_crash` in dom0-only `vmx_cpuid_policy_changed`.
  - `vmx.c:1117,1124`: `ASSERT(v != current)` and `domain_crash` in dom0-only `vmx_load_vmcs_ctxt`.
  - `vmx.c:1258,1387`: `BUG()` in default cases of `vmx_get_segment_register` / `vmx_set_segment_register` — verified all callers constrain `seg` to `0..9`.
- Leads produced: `X44-0058-01`, `X44-0058-02`.

### i. Uninitialized data copied to a guest (padding, partial structures)
- Checked `vmx_get_segment_register` (`vmx.c:1206-1301`): `struct segment_register` (`x86_emulate.h:79-97`) is 16 bytes with no padding (`sel` u16, `attr` u16, `limit` u32, `base` u64); all 4 fields are initialized on both the `try_enter` failure path (`memset`) and normal paths (including GDTR/IDTR where `sel=0`, `attr=0` -> folded `0x80`).
- Checked `vmx_vmcs_save` (`vmx.c:970-991`) and `vmx_save_cpu_state` (`vmx.c:1086-1093`): dom0-only, and `hvm_save_cpu_ctxt` (`hvm.c:837`) zero-initializes `struct hvm_hw_cpu ctxt`.
- Checked `vmx_get_guest_pat` (`vmx.c:1405-1415`): writes full 64-bit `*gpat` when returning 1, else caller fills `*guest_pat = v->arch.hvm.pat_cr` (`hvm.c:297`).
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- Checked HVM32 compat multicall path (`xen/include/hypercall-defs.c:245,267`, `xen/common/compat/multicall.c`, `xen/common/sched/compat.c`): `compat_multicall` -> `hvm_do_multicall_call` -> `call_handlers_hvm32` -> `compat_sched_op(SCHEDOP_poll)` -> `do_poll` -> `vmx_vcpu_block`, confirming `X44-0058-01` applies equally to 32-bit and 64-bit HVM and PVH guests with passthrough devices.
- Checked `vmx_guest_x86_mode` (`vmx.c:907-921`): uses `guest_cpu_user_regs()` and `__vmread` without `vmx_vmcs_enter`; verified every caller (`emulate.c:2561,3046`, `hvm.c:3938`, `viridian.c:909`, `hypercall.c:109,202`, `vvmx.c:416,2073`) passes `current`/`curr`.
- Checked `vmx_save_vmcs_ctxt` (`vmx.c:1107`): properly checks `if ( v == current )` before calling `vmx_save_guest_msrs(v)` (which reads current pCPU hardware MSRs).
- Checked `vmx_get_cpl` (`vmx.c:1171-1178`): reads `GUEST_SS_AR_BYTES.DPL`; in VM86-backed `vmx_realmode`, returns 3 (restrictive, never escalates to CPL 0).
- Checked `vmx_save_dr`/`__restore_debug_registers`/`vmx_restore_dr` (`vmx.c:923-968`): `v->arch.dr6` and `v->arch.dr7` are 32-bit `unsigned int` (`domain.h:617-618`), and both `MOV_DR_EXITING` and unconditional `#DB` interception prevent cross-vCPU DR leakage.
- Leads produced: `X44-0058-01`.

### k. XSM checks (stub domain / driver domain reaching privileged operations)
- Checked `xen/include/xsm/dummy.h` (`# CONFIG_XSM is not set` under Qubes defaults):
  - `XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq` (`dummy.h:470-480`): `XSM_DM_PRIV` (stub domain can invoke for its target HVM domain), further restricted by `irq_access_permitted(currd, irq)` and `is_iommu_enabled(d)` under `pcidevs_lock()` (`x86/domctl.c:624-675`), reaching `vmx_pi_update_irte` only when `iommu_intpost` is enabled.
  - `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, `XEN_DOMCTL_set_cpu_policy`, `XEN_DOMCTL_createdomain`, `XEN_DOMCTL_assign_device`, `XEN_SYSCTL_cpu_hotplug`: all require `XSM_PRIV` (dom0 only; unreachable by stubdom or driver domain).
  - `HVMOP_set_param` (`HVM_PARAM_VM86_TSS`, `HVM_PARAM_VM86_TSS_SIZED`): `XSM_TARGET` (guest or stubdom can set for target domain); validated in `hvm.c:4336-4368`.
- Leads produced: none.

### l. Chunk XSA history re-check
- Reviewed all 18 XSAs in `xsa-history.tsv` for `xen/arch/x86/hvm/vmx/vmx.c` and inspected the 7 whose fix commits touched lines 1-1475:
  - `XSA-60` (`c13b0d65dd`): `vmx_set_guest_pat`/`vmx_get_guest_pat` (`vmx.c:1393-1415`) — verified EPT PAT handling and `pat_valid()` check in `hvm_set_guest_pat` (`hvm.c:335`); complete.
  - `XSA-110` (`28b4baacd5`): originally added `vmx_crash_or_fault` near line 134 (later refactored elsewhere in `vmx.c`); N/A in lines 1-1475.
  - `XSA-191` (`04beafa8e6`): `vmx_get_segment_register`/`vmx_set_segment_register` (`vmx.c:1271-1272,1364`) — verified Present/unusable bit inversion is consistent on both fold and unfold, including GDTR/IDTR (`attr=0` -> `p=1`); complete.
  - `XSA-267` (`488efc29e4`): `vmx_ctxt_switch_from` (`vmx.c:1131-1159`) — lazy FPU switching was completely removed in Xen 4.22 (eager FPU always), so `vmx_fpu_leave` no longer exists here; complete.
  - `XSA-273` (`fd9823faf9`): `vmx_cpuid_policy_changed` (`vmx.c:887-890`) — `MSR_FLUSH_CMD` intercept cleared only when `cp->feat.l1d_flush` is set; complete.
  - `XSA-412` (`3b5beaf490`): `vmx_domain_initialise`/`vmx_domain_relinquish_resources`/`domain_creation_finished` (`vmx.c:594,600-620`) — per-domain `apic_access_mfn` allocated per domain and freed idempotently, no shared global APIC page remains; complete.
  - `XSA-456` (`62a1106415`): `vmx_cpuid_policy_changed` (`vmx.c:864-878`) — `SPEC_CTRL_MASK` enforces `SPEC_CTRL_BHI_DIS_S` when `cpu_has_vmx_virt_spec_ctrl && opt_bhi_dis_s && !cp->feat.bhi_ctrl`; complete.
  - Remaining 11 XSAs (`XSA-100, 125, 156, 170, 220, 269, 278, 304, 308, 454, 518`) touched code outside lines 1-1475 (`vmx_alloc_vlapic_mapping`, `vmx_msr_write_intercept`, `vmx_vmexit_handler`, `start_vmx`).
- Leads produced: none.
