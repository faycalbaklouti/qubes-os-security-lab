# Bug-Class Checklist — X43-0017 (`r43`, `xen/arch/x86/hvm/hvm.c:1-1470`)

## `scope.tsv` Reachability Check

`scope.tsv` classifies `xen/arch/x86/hvm/hvm.c` as class `G` and notes that it is reached by every HVM or PVH qube with nested virtualisation and vPMU off by default. For lines 1-1470 in `r43`:
- The file-level class `G` is accurate, and HVM/PVH qubes reach `hvm_event_needs_reinjection()`, `hvm_combine_hw_exceptions()`, `hvm_get_guest_pat()`, `pat_valid()`, `hvm_set_guest_pat()`, `hvm_scale_tsc()`, `hvm_set_guest_tsc_fixed()`, `hvm_set_guest_tsc_msr()`, `hvm_set_guest_tsc_adjust()`, `hvm_get_guest_tsc_fixed()`, `hvm_migrate_timers()`, `hvm_do_resume()`, `hvm_print_line()`, `hvm_efer_valid()`, and `hvm_cr4_guest_valid_bits()`.
- `scope.tsv` omits two additional threat-model domain types that reach lines 1-1470:
  - PV64 Linux stub domains reach `hvm_do_resume()` (`hvm.c:529-537`) via `XEN_DMOP_inject_event` (`dm.c:301-322`), `hvm_do_resume()` (`hvm.c:522`) via `vcpu_ioreq_handle_completion()`, and `hvm_migrate_pirq()` (`hvm.c:462-481`) via `XEN_DOMCTL_bind_pt_irq` (`drivers/passthrough/x86/hvm.c:380`).
  - Driver domains with PCI passthrough (`sys-net`, `sys-usb`) reach `hvm_migrate_pirqs()`, `migrate_pirq()`, and `hvm_migrate_pirq()` (`hvm.c:462-501`) on vCPU physical-CPU migration.
- Conversely, 17 of the 37 functions in lines 1-1470 are boot-only (`__init` / `__initcall`: `cpu_callback`, `hap_supported`, `hvm_enable`, `__hvm_register_TSC_ADJUST_save_and_restore`, `__hvm_register_CPU_save_and_restore`), `vm_event`-gated (`hvm_get_pending_event`), or dom0-only `XSM_PRIV` paths (`hvm_set_rdtsc_exiting`, `hvm_get_tsc_scaling_ratio`, `hvm_set_info_guest`, `hvm_domain_initialise`, `hvm_save_*`, `hvm_load_*`).

## Bug-Class Audit

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `hvm_combine_hw_exceptions()` (`hvm.c:243-273`): bit shifts `(1u << vec1)` (`hvm.c:263,267`) and `(1u << vec2)` (`hvm.c:268`) have no explicit `< 32` guard. Checked both callers (`vmx_inject_event` at `vmx.c:2088-2096`, `svm_inject_event` at `svm.c:1315-1321`): hardware exceptions in VMCS/VMCB have vector `< 32`, and `hvm_do_resume()` (`hvm.c:533`) checks `!hvm_event_pending(v)` before injecting stubdom `XEN_DMOP_inject_event`. If a vector `>= 32` reached the shift, x86 `shl` masks shift count mod 32 (`CONFIG_UBSAN` is off in Qubes) and only alters the vector injected into the target guest.
- Checked `pat_valid()` (`hvm.c:294-320`): vectorized 8-byte lane math on `uint64_t val`; `any_le_3 >> 1` shifts bit 2 to bit 1 within each byte with no cross-lane borrow, rejecting every byte outside `{0, 1, 4, 5, 6, 7}`.
- Checked `hvm_get_tsc_scaling_ratio()` (`hvm.c:338-366`, dom0-only): pre-division bound `gtsc_khz / cpu_khz > (max_ratio >> ratio_frac_bits)` (`hvm.c:352`) guarantees `(gtsc_khz << ratio_frac_bits) / cpu_khz < 2^64`, preventing `divq` `#DE`.
- Checked `hvm_scale_tsc()`, `hvm_set_guest_tsc_fixed()`, `hvm_set_guest_tsc_msr()`, `hvm_set_guest_tsc_adjust()`, and `hvm_get_guest_tsc_fixed()` (`hvm.c:368-446`): all unsigned 64-bit arithmetic and `mulq`/`shrdq` with early-clobber `"=&d"`.
- Checked `hvm_print_line()` (`hvm.c:552-586`): port handler registered for `(0xe9, size=1)` (`hvm.c:694`); `hvm_portio_accept()` (`intercept.c:75`) enforces `p->addr == 0xe9 && p->size == 1`; `isprint(c)` casts via `(unsigned char)` in `xen/include/xen/ctype.h:18`; `cd->pbuf_idx` stays `< DOMAIN_PBUF_SIZE - 1` across both `hvm_print_line()` (`hvm.c:575-582`) and `guest_console_write()` (`xen/drivers/char/console.c:681-696`) under `cd->pbuf_lock`.
- Checked `hvm_do_resume()` (`hvm.c:529-537`): checks only `v->arch.hvm.inject_event.vector >= 0` (`int16_t` populated from `uint8_t data->vector` in `dm.c:319`); neither `dm.c:inject_event` nor `hvm_do_resume()` bounds-checks `type`, `vector`, `error_code`, or `insn_len` (including `insn_len == 0` or `> 15`).
- Checked `hvm_load_tsc_adjust()`, `hvm_load_cpu_ctxt()`, `hvm_load_cpu_xsave_states()`, and `hvm_save_cpu_msrs()` (`hvm.c:796-814, 1007-1207, 1256-1376, 1392-1470`, all dom0-only `XSM_PRIV`): all check `vcpuid >= d->max_vcpus || !d->vcpu[vcpuid]`; `desc->length + sizeof(*desc)` (`hvm.c:1293`) promotes `uint32_t` to 64-bit `size_t` (no 32-bit wrap); `desc->length` minimum covers `xsave_hdr` (`hvm.c:1300-1301`) before `validate_xstate()`; trailing zero scan (`hvm.c:1336-1345`) stays within `desc_start + desc->length <= h->size`.
- Leads produced: `X43-0017-01`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing expression in lines 1-1470 (`cd->pbuf[cd->pbuf_idx]`, `d->arch.hvm.params[const]`, `v->arch.hvm.guest_cr[const]`, `v->arch.dr[const]`, `d->vcpu[vcpuid]`, `h->data[h->cur]`, `h->data[desc_start + i]`, `msrs_to_send[i]`, `ctxt->msr[i]`).
- `d->vcpu[vcpuid]` at `hvm.c:802, 1018, 1268` is only in dom0-only `XEN_DOMCTL_sethvmcontext` (`XSM_PRIV`) callbacks, where `vcpuid` comes from dom0 rather than a guest.
- All guest-reachable array accesses in lines 1-1470 use constant indices or Xen-maintained counters (`cd->pbuf_idx` incremented by 1 per byte and reset at `DOMAIN_PBUF_SIZE - 1`).
- Leads produced: none.

### c. Guest memory double fetch / unchecked guest handles
- Searched lines 1-1470 for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, and `hvm_copy_*`: none exist directly in lines 1-1470.
- Checked shared-memory reads through immediate callees: `hvm_do_resume()` calls `vcpu_ioreq_handle_completion()` (`hvm.c:522`, in `xen/common/ioreq.c`) and reads `v->arch.hvm.inject_event` (Xen-private memory populated by `dm.c:inject_event` with `smp_wmb()` paired with `smp_rmb()` at `hvm.c:531`).
- Leads produced: none.

### d. Locking (missing lock, lock order, dropped lock, RCU, teardown races, UAF)
- Checked `hvm_migrate_pirqs()` (`hvm.c:491-501`) and `hvm_migrate_pirq()` (`hvm.c:462-481`): acquires `read_lock(&d->event_lock)`, iterates `d->pirq_tree` via `pt_pirq_iterate()`, locks `desc->lock` with IRQs disabled via `pirq_spin_lock_irq_desc(dpci_pirq(pirq_dpci), NULL)`, checks `!desc`, calls `irq_set_affinity()`, and releases with `spin_unlock_irq(&desc->lock)` then `read_unlock(&d->event_lock)`. Called from `vmx_do_resume` / `svm_do_resume` and `pt_irq_create_bind` (under `pcidevs_lock()`) with IRQs enabled; lock order `d->event_lock` -> `desc->lock` matches Xen's global lock order.
- Checked `hvm_do_resume()` (`hvm.c:529-537`) producer-consumer synchronization with `dm.c:309-320`: producer uses `cmpxchg(UNSET -> UPDATING)`, writes fields, `smp_wmb()`, then publishes `vector >= 0`; consumer runs only on `v == current`, sees `vector >= 0`, runs `smp_rmb()`, reads fields in non-inline `hvm_inject_event()`, then resets `vector = HVM_EVENT_VECTOR_UNSET` (x86 TSO orders the final store after the prior loads).
- Checked `hvm_print_line()` (`hvm.c:574-583`): holds `spin_lock(&cd->pbuf_lock)` around all reads/writes of `cd->pbuf` and `cd->pbuf_idx`, matching `xen/drivers/char/console.c:681-696`.
- Checked `hvm_domain_relinquish_resources()` (`hvm.c:727-750`) and `hvm_domain_destroy()` (`hvm.c:752-785`) against concurrent stubdom `dm_op` and `XEN_DOMCTL_bind_pt_irq` during `domain_kill()` (`xen/common/domain.c:1018-1047`): `domain_kill()` pauses `d` and sets `d->is_dying = DOMDYING_dying` before `evtchn_destroy()` and `domain_relinquish_resources()`. Verified `ioreq_server_create()` -> `ioreq_server_add_vcpu()` -> `alloc_unbound_xen_event_channel()` -> `get_free_port()` (`xen/common/event_channel.c:243`) rejects `d->is_dying`, `ioreq_server_destroy_all()` holds `d->ioreq_server.lock`, `msixtbl_pt_cleanup()` holds `write_lock(&d->event_lock)`, and `hvm_domain_destroy()` runs post-RCU after `d->refcnt == DOMAIN_DESTROYED` and re-invokes idempotent `hvm_domain_relinquish_resources()` before freeing `io_handler`, `params`, `pl_time`, `irq`, `g2m_ioport_list`, and `vpci_mmcfg`.
- Leads produced: none.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_*`, grant map counts)
- No direct page, domain, RCU-domain, or grant refcount acquisitions/releases occur in lines 1-1470.
- Audited indirect refcount teardown in `hvm_domain_relinquish_resources()` (`hvm.c:727-750`): `viridian_domain_deinit()` unmaps global pages and puts page/type refs idempotently (`viridian.c:1084-1093`); `ioreq_server_destroy_all()` puts `s->emulator` refs (`ioreq.c:640`); `hvm_domain_destroy()` runs after `d->refcnt == DOMAIN_DESTROYED`.
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked `hvm_set_guest_pat()` (`hvm.c:322-331`): validates with `pat_valid()` before modifying VMCS/VMCB or `v->arch.hvm.pat_cr`.
- Checked `hvm_domain_initialise()` (`hvm.c:588-724`, dom0-only): unwind labels `fail2` -> `fail1` -> `fail0` -> `fail` free `vioapic`, `io_bitmap` (hwdom only; never freed by `hvm_domain_destroy`), `params`, `irq`, `cacheattr`, `perdomain_mapping`, call idempotent `hvm_domain_relinquish_resources(d)` (checked none of its callees dereference `params` or `irq`), and `XFREE` `io_handler` and `pl_time`.
- Checked `hvm_load_cpu_ctxt()` (`hvm.c:1007-1207`, dom0-only): validates all fields and `hvm_funcs.load_cpu_ctxt` before mutating vCPU registers/segments/FPU/pause flags.
- Checked `hvm_load_cpu_xsave_states()` (`hvm.c:1256-1376`, dom0-only): completes all descriptor, `validate_xstate()`, trailing-zero, compression, and size checks before mutating `v->arch.xcr0*` or calling `compress_xsave_states()`.
- Checked `hvm_save_cpu_msrs()` (`hvm.c:1392-1470`, dom0-only): returns `-ENXIO` on unexpected `guest_rdmsr()` return code (aborting `hvm_save()`) and rewinds `h->cur` when `ctxt->count == 0`.
- Leads produced: none.

### g. Hypercall continuations and preemption
- No hypercall continuation handlers exist in lines 1-1470.
- Checked all loops in lines 1-1470 for unbounded work without preemption:
  - `hvm_set_rdtsc_exiting()` (`hvm.c:279`): `for_each_vcpu(d, v)` (dom0-only, bounded by `HVM_MAX_VCPUS = 128`).
  - `hvm_migrate_pirqs()` (`hvm.c:499`): `pt_pirq_iterate()` bounded by bound passthrough PCI MSI PIRQs.
  - `hvm_domain_relinquish_resources()` (`hvm.c:748`): `for_each_vcpu(d, v)` (bounded by `d->max_vcpus`).
  - `hvm_domain_destroy()` (`hvm.c:777`): `g2m_ioport_list` cleanup on post-RCU destroy.
  - `hvm_load_cpu_xsave_states()` (`hvm.c:1336`): bounded by dom0-supplied `desc->length <= h->size`.
  - `hvm_save_cpu_msrs()` (`hvm.c:1407,1456`): bounded by `ARRAY_SIZE(msrs_to_send) == 10`.
- Leads produced: none.

### h. `ASSERT()` (compiled out in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Verified Qubes `xen/.config` has `# CONFIG_DEBUG is not set` (all `ASSERT()` / `ASSERT_UNREACHABLE()` compiled out; `BUG()` / `BUG_ON()` remain active).
- Checked every `ASSERT` / `BUG` in lines 1-1470 and immediate callees:
  - `hvm_migrate_pirq()` (`hvm.c:464,477`): `ASSERT(is_iommu_enabled...)` and `ASSERT(MSI_IRQ(desc - irq_desc))`, upheld by `hvm_migrate_pirqs()` (`hvm.c:495`) and `pt_irq_create_bind()` (`PT_IRQ_TYPE_MSI`).
  - `hvm_do_resume()` (`hvm.c:534`) -> `hvm_inject_event()` (`hvm.c:1751-1755`), `vmx_inject_event()` (`vmx.c:2078,2098-2099`), `__vmx_inject_exception()` (`vmx.c:1980`), `svm_inject_event()` (`svm.c:1309,1389`), and `vmx_vmexit_handler()` (`vmx.c:4457`) -> `get_instruction_length()` (`vmx.c:3087`): stubdom `XEN_DMOP_inject_event` values reach `hvm_inject_event()` unvalidated, hitting debug-only `ASSERT()`s on VMX/SVM AND the active release-build `BUG_ON((len < 1) || (len > MAX_INST_LEN))` at `vmx.c:3087` when `type=SW_INTERRUPT` (or `PRI_SW_EXCEPTION`/`SW_EXCEPTION`) and `insn_len=0` triggers a 32-bit IDT task-switch VM exit on Intel CPUs with `IA32_VMX_MISC[30] == 1`.
  - `hvm_print_line()` (`hvm.c:558`): `ASSERT(bytes == 1 && port == XEN_HVM_DEBUGCONS_IOPORT)`, enforced by `hvm_portio_accept()` (`intercept.c:75`).
  - `hvm_domain_initialise()` (`hvm.c:637-638`): `BUILD_BUG_ON` / `ASSERT` on `nr_gsis >= NR_ISAIRQS` (dom0-only).
  - `hvm_save_cpu_msrs()` (`hvm.c:1424,1454`): `ASSERT_UNREACHABLE()` and `ASSERT(ctxt->count <= ARRAY_SIZE(msrs_to_send))`; verified all 10 MSRs in `msrs_to_send[]` return only `X86EMUL_OKAY` or `X86EMUL_EXCEPTION` from `guest_rdmsr()` (`xen/arch/x86/msr.c:43-318`).
- Leads produced: `X43-0017-01`.

### i. Uninitialized data copied to a guest (padding, partial structures)
- Checked all functions in lines 1-1470 that serialize or return data:
  - `hvm_print_line()` (`hvm.c:566`): sets full `*val = XEN_HVM_DEBUGCONS_IOPORT` on `IOREQ_READ`.
  - `hvm_save_tsc_adjust()` (`hvm.c:789-793`), `hvm_save_cpu_ctxt()` (`hvm.c:822-928`), `hvm_save_cpu_xsave_states()` (`hvm.c:1216-1241`): dom0-only (`XSM_PRIV`); designated initializers and full `expand_xsave_states()` fill buffers.
  - `hvm_save_cpu_msrs()` (`hvm.c:1392-1470`, dom0-only `XSM_PRIV`): noted clear non-security dom0-only bug — `struct hvm_msr` (`xen/include/public/arch-x86/hvm/save.h:617-624`) has `uint32_t count` (offset 0) followed by 8-byte-aligned `struct hvm_one_msr msr[]` (offset 8), leaving 4 bytes of unnamed alignment padding at offsets 4..7. Both `XEN_DOMCTL_gethvmcontext` (`xen/arch/x86/domctl.c:430`) and `hvm_save_one()` (`xen/arch/x86/hvm/save.c:149`) allocate the buffer via `xmalloc_bytes()` (unzeroed heap), and `hvm_save_cpu_msrs()` writes only `ctxt->count` (`hvm.c:1405`) and `ctxt->msr[i].{index,val,_rsvd}` (`hvm.c:1450-1457`), leaving 4 uninitialized Xen heap bytes in the buffer copied to dom0. Not raised as a security lead because `XEN_DOMCTL_gethvmcontext[_partial]` is strictly dom0-only (`XSM_PRIV`) and dom0 is trusted under the Qubes threat model.
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- Checked `CONFIG_COMPAT=y` and `# CONFIG_PV32 is not set` in Qubes `xen/.config`.
- Checked `compat_vcpu_op(VCPUOP_initialise)` (`xen/common/compat/domain.c:56-86`): routes HVM/PVH vCPUs to `arch_set_info_hvm_guest()` (calling `hvm_cr4_guest_valid_bits()` and `hvm_efer_valid()`), not `arch_set_info_guest()` (`hvm_set_info_guest()`).
- Checked HVM vs PVH differences: PVH qubes (Qubes AppVM default) have `is_hvm_domain(d) == true`, lack emulated legacy devices and stubdoms, and still reach `hvm_print_line()`, `hvm_efer_valid()`, `hvm_cr4_guest_valid_bits()`, PAT/TSC helpers, and `hvm_do_resume()`. HVM qubes (Qubes `sys-net`, `sys-usb`, PCI-assigned qubes, and HVM AppVMs) run with a PV64 Linux stub domain that reaches `hvm_do_resume()` via `XEN_DMOP_inject_event` and (with PCI passthrough) `hvm_migrate_pirq()` / `hvm_migrate_pirqs()`.
- Checked cross-vCPU state in `hvm_do_resume()` (`hvm.c:529-537`): a stubdom vCPU writes `v->arch.hvm.inject_event` on a remote HVM vCPU `v` in `dm.c:301-322` and `hvm_do_resume()` consumes it on `v == current`; for `X43-0017-01`, the 32-bit protected-mode target vCPU state is what triggers `EXIT_REASON_TASK_SWITCH` on Intel VMX.
- Leads produced: `X43-0017-01`.

### k. XSM checks for stub domains and driver domains
- Verified Qubes `xen/.config` has `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`).
- Checked every domctl / dm_op caller reaching lines 1-1470:
  - `XEN_DOMCTL_createdomain`, `XEN_DOMCTL_settscinfo`, `XEN_DOMCTL_setvcpucontext`, `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, `XEN_DOMCTL_vm_event_op`, `XEN_DOMCTL_monitor_op`: all require `XSM_PRIV` (dom0 only).
  - `XEN_DOMCTL_bind_pt_irq` (`arch/x86/domctl.c:542`, `XSM_DM_PRIV` + `irq_access_permitted(currd, irq)`) reaches `hvm_migrate_pirq()` (`hvm.c:462`) for stub domains of PCI-passthrough HVM qubes; appropriately bounded to permitted IRQs.
  - `XEN_DMOP_inject_event` (`dm.c:362`, `XSM_DM_PRIV`) is intentionally permitted to a stub domain for its target HVM domain, but lacks input validation on event fields before `hvm_do_resume()` (`hvm.c:534`) injects them.
- Leads produced: `X43-0017-01`.

### l. Chunk XSA history (`xsa-history.tsv` for `xen/arch/x86/hvm/hvm.c`)
Checked all 29 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/hvm/hvm.c` (`XSA-27, 28, 34, 35, 45, 60, 63, 76, 77, 89, 92, 97, 108, 116, 166, 173, 191, 192, 220, 222, 238, 262, 273, 304, 305, 320, 336, 463, 491`). Most touched functions outside lines 1-1470 (`do_hvm_op`, `hvm_task_switch`, `hvm_msr_*`, `hvm_hap_nested_page_fault`, `hvm_cpuid`, `hvm_virtual_to_linear_addr`, `hvm_set_cr4`). Five directly touched or relate to lines 1-1470:
- **XSA-116 (`d3c151fd3a43`)** (`hvm_domain_relinquish_resources` / `hvm_domain_destroy`, `hvm.c:727-785`): moved `xfree` of `io_handler` and `params` from `hvm_domain_relinquish_resources()` to post-RCU `hvm_domain_destroy()` to prevent UAF during teardown. Verified intact in `r43` (`hvm.c:764-765`), and verified `pl_time`, `irq`, `g2m_ioport_list`, `cacheattr`, and `vpci_mmcfg` are also freed only post-RCU in `hvm_domain_destroy()`, while `viridian_domain_deinit()` / `ioreq_server_destroy_all()` / `msixtbl_pt_cleanup()` in `hvm_domain_relinquish_resources()` are idempotent and guarded against concurrent stubdom calls.
- **XSA-166 (`b452430a4cdf`)**: single-read ioreq state check (since moved to `xen/common/ioreq.c`, called from `hvm_do_resume()` at `hvm.c:522`).
- **XSA-220 (`de20bb6c4f65`)**: PKRU/BND state isolation (touched `hvm_set_guest_bndcfgs` near `hvm_set_guest_pat` and `hvm_set_cr4`); checked `hvm_cr4_guest_valid_bits()` (`hvm.c:974-1005`) and `hvm_load_cpu_ctxt()` (`hvm.c:1041-1047`): `hvm_cr4_guest_valid_bits()` properly gates `X86_CR4_PKE` on `p->feat.pku` (note caller-side `arch_set_info_hvm_guest()` in `hvm/domain.c` is outside this chunk).
- **XSA-336 (`8e76aef72820`)** (`hvm_domain_initialise`, `hvm.c:643`): initializes `rwlock_init(&d->arch.hvm.pl_time->pt_migrate)`; verified present in `r43`.
- **XSA-491 (`7787f8e9396d`)** (`hvm_domain_initialise`, `hvm.c:604`): initializes `rwlock_init(&d->arch.hvm.g2m_ioport_lock)`; verified present in `r43` and `hvm_domain_destroy()` (`hvm.c:777-782`) cleans up `g2m_ioport_list` post-RCU.
- Checked for recurrence of incomplete validation / host-crash `BUG_ON`/`ASSERT` classes across lines 1-1470: found `X43-0017-01` in `hvm_do_resume()`.
- Leads produced: `X43-0017-01`.
