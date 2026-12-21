# Bug-Class Audit Checklist: X44-0035 (`xen/arch/x86/hvm/hvm.c:1-1486`, tree `r44`)

Scope reviewed: all 1,486 lines and 37 functions of `xen/arch/x86/hvm/hvm.c` in `r44`, plus direct callers and callees needed to trace inputs and invariants.

Note on `scope.tsv`: `scope.tsv` describes `xen/arch/x86/hvm/hvm.c` as reached by every HVM or PVH qube with nested virtualisation and vPMU off by default. In lines 1-1486 specifically, two additional threat-model domain types reach functions here: PV64 Linux stub domains reach `hvm_do_resume()` via `XEN_DMOP_inject_event` (`v->arch.hvm.inject_event`) and `vcpu_ioreq_handle_completion()`, and driver domains with PCI passthrough reach `hvm_migrate_pirqs()`, `migrate_pirq()`, and `hvm_migrate_pirq()`. Conversely, 16 of the 37 functions in lines 1-1486 are boot-only (`__init` / `__initcall`), `vm_event`-gated, or dom0-only (`XSM_PRIV` domctls for domain creation, TSC configuration, and HVM save/restore).

---

## a. Sizes, counts, and indices from a guest
- Checked `hvm_combine_hw_exceptions()` (`hvm.c:254-284`): bit-shift tests `(1u << vec1)` (`hvm.c:274,278`) and `(1u << vec2)` (`hvm.c:279`) lack an explicit `< 32` check. Traced both callers (`vmx_inject_event` at `vmx.c:2118-2125` and `svm_inject_event` at `svm.c:1278-1284`): `vec1` comes from a pending `X86_ET_HW_EXC` in VMCS/VMCB (`< 32`), and traced `hvm_hap_nested_page_fault()` (`hvm.c:1995-2006`) -> `handle_mmio()` -> `x86_insn_is_mem_access()` (`util.c:25-108`) to confirm `INT n` (`0xcd`) is rejected by `validate` and returns `#GP` (13), while `hvm_do_resume()` (`hvm.c:544`) checks `!hvm_event_pending(v)` before calling `hvm_inject_event()`.
- Checked `hvm_get_tsc_scaling_ratio()` (`hvm.c:349-377`): `gtsc_khz / cpu_khz > (max_ratio >> ratio_frac_bits)` (`hvm.c:363`) prevents `#DE` overflow in `divq` for both VMX (`ratio_frac_bits=48, max_ratio=~0ULL`) and SVM (`ratio_frac_bits=32, max_ratio=(1ULL<<40)-1`), and the function is dom0-only (`arch_domain_create` / `XEN_DOMCTL_settscinfo`).
- Checked `hvm_scale_tsc()` (`hvm.c:379-394`): `mulq; shrdq` uses host-derived `ratio_frac_bits < 64` and early-clobber `=&d` so `ratio` cannot collide with `%rdx`.
- Checked `hvm_set_guest_tsc_fixed()` / `hvm_set_guest_tsc_msr()` / `hvm_set_guest_tsc_adjust()` / `hvm_get_guest_tsc_fixed()` (`hvm.c:396-457`): all arithmetic uses unsigned 64-bit modular operations.
- Checked `hvm_print_line()` (`hvm.c:564-599`): `cons->buf` is 256 bytes (`xen/include/xen/sched.h:384`). Verified both writers under `cons->lock`: `guest_console_write()` (`xen/drivers/char/console.c:799`) requires strict `cons->idx + (kout - kbuf) < ARRAY_SIZE(cons->buf) - 1` (`<= 254`), and `hvm_print_line()` (`hvm.c:588-595`) flushes and resets `cons->idx = 0` when `cons->idx == ARRAY_SIZE(cons->buf) - 1` (`255`) or `c == '\n'`. Verified `hvm_portio_accept()` (`intercept.c:74`) enforces `port == 0xe9 && bytes == 1`.
- Checked `hvm_load_tsc_adjust()` (`hvm.c:817`), `hvm_load_cpu_ctxt()` (`hvm.c:1035`), `hvm_load_cpu_xsave_states()` (`hvm.c:1285,1303-1383`), and `hvm_save_cpu_msrs()` (`hvm.c:1416-1484`): all check `vcpuid >= d->max_vcpus || !d->vcpu[vcpuid]`; `desc->length + sizeof(*desc)` (`hvm.c:1310`) promotes `uint32_t` to 64-bit `size_t` so it cannot wrap; `desc->length` minimum covers `xsave_hdr` before `validate_xstate()`; trailing zero-check loop (`hvm.c:1353-1362`) stays within `desc_start + desc->length <= h->size`. All are dom0-only (`XSM_PRIV`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array dereference in `hvm.c:1-1486`:
  - `d->vcpu[vcpuid]` at `hvm.c:817`, `1035`, `1285` does not use `domain_vcpu()` / `array_index_nospec()`, but all three are HVM restore handlers gated by `xsm_domctl(XSM_PRIV)` (`common/domctl.c:550`), so `vcpuid` is dom0-supplied rather than guest-controlled.
  - `cons->buf[cons->idx++]` (`hvm.c:589`) and `cons->buf[cons->idx]` (`hvm.c:592`) index with Xen-maintained sequential counter `cons->idx` (`0..255`), not an arbitrary guest-supplied index.
  - `h->data[h->cur]` / `h->data[desc_start + i]` (`hvm.c:1248,1302,1330,1355,1411,1420`) and `msrs_to_send[i]` / `ctxt->msr[ctxt->count]` (`hvm.c:1426,1466-1473`) are dom0-only save/restore buffers or fixed 10-entry loops.
  - `v->arch.hvm.guest_cr[0/2/3/4]`, `v->arch.dr[0..3]`, `d->arch.hvm.params[HVM_PARAM_*]` all use compile-time constant indices.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and `copy_from_guest` / `copy_to_guest`
- Searched `hvm.c:1-1486` for all `copy_from_guest*`, `copy_to_guest*`, `__copy_*`, `guest_handle_*`, and `hvm_copy_*` calls: none occur directly in lines 1-1486.
- Checked shared-memory / cross-vCPU read ordering in `hvm_do_resume()` (`hvm.c:540-548`): reads `v->arch.hvm.inject_event.vector >= 0`, executes `smp_rmb()`, calls `hvm_inject_event(&v->arch.hvm.inject_event)`, then resets `vector = HVM_EVENT_VECTOR_UNSET`. Producer `dm.c:inject_event()` (`dm.c:310-320`) locks out concurrent writers with `cmpxchg(UNSET -> UPDATING)` and publishes with `smp_wmb(); vector = data->vector`, so fields remain immutable while `vector >= 0`.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `hvm_migrate_pirqs()` (`hvm.c:502-512`) and `hvm_migrate_pirq()` (`hvm.c:473-492`): acquires `read_lock(&d->event_lock)`, calls `pt_pirq_iterate()` -> `pirq_spin_lock_irq_desc(dpci_pirq(pirq_dpci), NULL)` (acquires `desc->lock` with IRQs disabled), updates affinity, calls `spin_unlock_irq(&desc->lock)` on non-NULL `desc`, and releases `read_unlock(&d->event_lock)`. Called from `vmx_do_resume` / `svm_do_resume` with IRQs enabled; lock nesting (`d->event_lock` -> `desc->lock`) matches Xen's lock order.
- Checked `hvm_print_line()` (`hvm.c:586-596`): acquires and releases `cons->lock` across `cons->buf`/`cons->idx` updates and `guest_printk`, matching `guest_console_write()` (`console.c:796-811`) lock order (`cons->lock` -> `console_lock`).
- Checked `hvm_domain_relinquish_resources()` (`hvm.c:742-765`) and `hvm_domain_destroy()` (`hvm.c:767-800`) against concurrent stubdom `dm_op`: `domain_kill()` (`common/domain.c:1319-1333`) pauses `d` and sets `d->is_dying = DOMDYING_dying` before calling `domain_relinquish_resources()`. Verified `ioreq_server_create()` -> `ioreq_server_add_vcpu()` -> `alloc_unbound_xen_event_channel()` -> `get_free_port()` (`common/event_channel.c:255`) rejects `d->is_dying`, `ioreq_server_destroy_all()` holds `d->ioreq_server.lock`, `msixtbl_pt_cleanup()` holds `write_lock(&d->event_lock)`, and `hvm_domain_destroy()` runs post-RCU after `d->refcnt == DOMAIN_DESTROYED` and calls `hvm_domain_relinquish_resources()` idempotently before freeing `io_handler`, `params`, `pl_time`, `irq`, `g2m_ioport_list` (using `list_for_each_safe`), and `vpci_mmcfg`.
- Checked `hvm_set_info_guest()` (`hvm.c:459-465`): guest `VCPUOP_initialise` caller `default_initialise_vcpu()` (`common/domain.c:2006-2008`) holds `domain_lock(d)` and checks `!v->is_initialised`.
- Leads produced: none.

## e. Reference counts and resource allocation/cleanup
- Audited `hvm.c:1-1486` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant map refcounts: none are directly acquired or released in lines 1-1486.
- Checked `VCPU_MAP_XSAVE_AREA(v)` / `VCPU_UNMAP_XSAVE_AREA(v, xsave_area)` in `hvm_save_cpu_ctxt()` (`hvm.c:938-941`): paired with no intervening return or branch.
- Checked all heap allocations and unwind labels (`fail2`, `fail1`, `fail0`, `fail`) in `hvm_domain_initialise()` (`hvm.c:601-739`): `pl_time`, `params`, `io_handler`, `irq`, `io_bitmap` (hwdom), `vioapic`, `viridian`, perdomain mapping, cacheattr list, and `rtc` timers are unwound; `stdvga_init()` (`stdvga.c:90-104`) only claims a slot in `d->arch.hvm.io_handler` (freed at `fail:`); `arch_ioreq_server_destroy_all()` (`hvm/ioreq.c:260`) returns `false` if `fail:` is taken before `register_vpci_portio_handler()`, avoiding use of uninitialized `d->ioreq_server.lock`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `hvm_set_guest_pat()` (`hvm.c:333-342`): calls `pat_valid()` before updating VMCS/VMCB or `v->arch.hvm.pat_cr`.
- Checked `hvm_load_cpu_ctxt()` (`hvm.c:1024-1224`): performs all validation checks (`hvm.c:1035-1101`) before invoking `hvm_funcs.load_cpu_ctxt` (`hvm.c:1120`) or mutating `v`.
- Checked `hvm_load_cpu_xsave_states()` (`hvm.c:1273-1392`): performs all descriptor, length, `validate_xstate()`, trailing-zero, and compression checks (`hvm.c:1284-1384`) before writing `v->arch.xcr0`, `v->arch.xcr0_accum`, or calling `compress_xsave_states()` (`hvm.c:1386-1389`).
- Checked `hvm_save_cpu_msrs()` (`hvm.c:1408-1486`): returns `-ENXIO` on unexpected `guest_rdmsr` return code and rewinds `h->cur` when `ctxt->count == 0`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all functions in `hvm.c:1-1486`: none implement hypercall continuations.
- Checked all loops in `hvm.c:1-1486` for unbounded work:
  - `hvm_set_rdtsc_exiting()` (`hvm.c:290`): `for_each_vcpu(d, v)` (dom0-only).
  - `hvm_migrate_pirqs()` (`hvm.c:510`): `pt_pirq_iterate()` bounded by MSI PIRQs bound to passthrough PCI devices.
  - `hvm_domain_relinquish_resources()` (`hvm.c:763`): `for_each_vcpu(d, v)` (teardown).
  - `hvm_domain_destroy()` (`hvm.c:792`): `list_for_each_safe` over dom0-populated `g2m_ioport_list` (teardown).
  - `hvm_load_cpu_xsave_states()` (`hvm.c:1353`): bounded by dom0-supplied `desc->length <= h->size`.
  - `hvm_save_cpu_msrs()` (`hvm.c:1423,1472`): bounded by `ARRAY_SIZE(msrs_to_send)` (10).
- Leads produced: none.

## h. Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Audited every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, `domain_crash`, and `panic` in `hvm.c:1-1486` and in direct callees reached with untrusted data:
  - `hvm_do_resume()` (`hvm.c:540-548`): passes `v->arch.hvm.inject_event`, populated from stubdom-callable `XEN_DMOP_inject_event` (`xen/arch/x86/hvm/dm.c:302-323`) with no validation of `type`, `vector`, `error_code`, or `insn_len`, directly to `hvm_inject_event()` (`hvm.c:545` -> `hvm.c:1767-1805`). This reaches debug-only `ASSERT()` checks in `hvm_inject_event()` (`hvm.c:1775-1778`), `vmx_inject_event()` (`vmx.c:2108`), `__vmx_inject_exception()` (`vmx.c:2012`), and `svm_inject_event()` (`svm.c:1272,1352`), panicking `CONFIG_DEBUG=y` hosts (and crashing the target HVM guest on VM entry in release builds). Recorded as **LEAD X44-0035-01**.
  - `hvm_migrate_pirq()` (`hvm.c:475,488`): guarded by `hvm_migrate_pirqs()` (`hvm.c:506`) and `HVM_IRQ_DPCI_MACH_MSI`.
  - `hvm_print_line()` (`hvm.c:571,587`): guarded by `hvm_portio_accept()` (`intercept.c:74`) and `cons->lock` buffer invariant.
  - `hvm_domain_initialise()` (`hvm.c:649-650`): `BUILD_BUG_ON` + `ASSERT` on `nr_gsis >= NR_ISA_IRQS` (dom0-only).
  - `hvm_save_cpu_msrs()` (`hvm.c:1440,1470`): dom0-only; all 10 entries in `msrs_to_send[]` are handled by `guest_rdmsr()` (`xen/arch/x86/msr.c`) returning `X86EMUL_OKAY` or `X86EMUL_EXCEPTION`.
- Leads produced: **LEAD X44-0035-01**.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked `hvm_get_guest_pat()` (`hvm.c:294-298`): all 64 bits of `*guest_pat` written in both VMX/SVM and fallback paths.
- Checked `hvm_print_line()` (`hvm.c:579`): assigns full `uint32_t *val = XEN_HVM_DEBUGCONS_IOPORT`.
- Checked `hvm_save_tsc_adjust()` (`hvm.c:802-809`), `hvm_save_cpu_ctxt()` (`hvm.c:834-945`), `hvm_save_cpu_xsave_states()` (`hvm.c:1233-1258`), and `hvm_save_cpu_msrs()` (`hvm.c:1408-1486`) — all dom0-only (`XSM_PRIV`):
  - Observed dom0-only clear bug in `hvm_save_cpu_msrs()` (`hvm.c:1408-1486`): `struct hvm_msr` (`xen/include/public/arch-x86/hvm/save.h:617-624`) contains `uint32_t count` followed by 8-byte-aligned `struct hvm_one_msr msr[]`, leaving 4 bytes of unnamed alignment padding at offsets 4..7. `XEN_DOMCTL_gethvmcontext` (`xen/arch/x86/domctl.c:511`) allocates `c.data` with `xmalloc_bytes(c.size)` (uninitialized heap), and `hvm_save_cpu_msrs()` only writes `ctxt->count` (`hvm.c:1421`) and `ctxt->msr[i].{index,val,_rsvd}` (`hvm.c:1466-1473`), copying 4 uninitialized Xen heap bytes to dom0. Not filed as a security lead because `XEN_DOMCTL_gethvmcontext[_partial]` is dom0-only (`XSM_PRIV`) and dom0 is trusted under the Qubes threat model.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs' state
- Checked compat callers of chunk functions: `compat_vcpu_op(VCPUOP_initialise)` (`xen/common/compat/domain.c:64,82`) converts `compat_vcpu_guest_context` / `vcpu_hvm_context` before calling `arch_set_info_hvm_guest()` (`hvm_cr4_guest_valid_bits`, `hvm_efer_valid`) or `arch_set_info_guest()` (`hvm_set_info_guest`). `CONFIG_PV32` is off in Qubes `xen/.config`; `CONFIG_COMPAT=y` applies to 32-bit HVM guests.
- Checked HVM vs PVH differences: both have `is_hvm_domain(d) == true`; PVH lacks emulated legacy devices (`has_vpic/vioapic/vrtc/vvga/vpm/vhpet` false) and normally has no stub domain, whereas HVM qubes in Qubes OS (`sys-net`, `sys-usb`, HVM qubes) run a PV64 Linux stub domain that reaches `XEN_DMOP_inject_event` -> `hvm_do_resume()` and (with PCI passthrough) `hvm_migrate_pirqs()`.
- Checked cross-vCPU state access: `hvm_do_resume()` (`hvm.c:540-548`) consumes `v->arch.hvm.inject_event` written by a stub domain vCPU on another pCPU (`cmpxchg` + `smp_wmb`/`smp_rmb`); `hvm_set_rdtsc_exiting()` and save/load handlers run with domain paused.
- Leads produced: **LEAD X44-0035-01** (HVM stubdom cross-domain path into `hvm_do_resume`).

## k. XSM checks for stub domains and driver domains
- Audited XSM checks on every hypercall path into `hvm.c:1-1486`:
  - `XEN_DOMCTL_createdomain`, `XEN_DOMCTL_settscinfo`, `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, `XEN_DOMCTL_sethvmcontext`: all gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, `xen/include/xsm/dummy.h:151-175`); neither stub domains nor driver domains can invoke them.
  - `XEN_DMOP_inject_event`: gated by `xsm_dm_op(XSM_DM_PRIV, d)` (`xen/arch/x86/hvm/dm.c:363`, `xen/include/xsm/dummy.h:712-716`), which permits a PV64 stub domain (`current->domain->target == d`) to invoke `inject_event()` on its target HVM domain `d`. The missing validation on that stubdom-permitted interface feeds `hvm_do_resume()` (`hvm.c:545`).
  - `VCPUOP_initialise` and HVM intercepts (RDMSR/WRMSR, MOV CR4, port 0xe9, VM exits): self-domain operations.
- Leads produced: **LEAD X44-0035-01**.

## l. Chunk XSA history re-check
- Reviewed all 29 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/hvm/hvm.c` against the newest Xen git history (`/srv/qubes-lab/repos/xen` on `aws`). Most touched functions outside lines 1-1486 (`do_hvm_op`, `hvm_task_switch`, `hvm_do_hypercall`, `hvm_msr_{read,write}_intercept`, `hvm_hap_nested_page_fault`, `hvm_s3_suspend`, `hvm_set_cr4`, `hvm_set_uc_mode`, etc.).
- Checked the XSAs whose fixes touched lines 1-1486 directly:
  - **XSA-116 (`d3c151fd3a`)** (`hvm_domain_relinquish_resources` / `hvm_domain_destroy`, `hvm.c:742-800`): moved freeing of `d->arch.hvm.io_handler` and `d->arch.hvm.params` from `hvm_domain_relinquish_resources()` to post-RCU `hvm_domain_destroy()` to prevent UAF from concurrent `HVMOP_set_param` during teardown. Confirmed intact in `r44` (`hvm.c:779-780`); also checked `d->arch.hvm.pl_time`, `d->arch.hvm.irq`, `g2m_ioport_list`, `vpci_mmcfg`, and `cacheattr` are likewise freed only in `hvm_domain_destroy()`.
  - **XSA-336 (`8e76aef728`)** (`hvm_domain_initialise`, `hvm.c:655`): initializes `rwlock_init(&d->arch.hvm.pl_time->pt_migrate)` for timer migration (`hvm_migrate_timers` at `hvm.c:467-471`). Confirmed intact.
  - **XSA-491 (`7787f8e939`)** (`hvm_domain_initialise`, `hvm.c:616`): initializes `rwlock_init(&d->arch.hvm.g2m_ioport_lock)` for I/O port translation list traversal; teardown deletion in `hvm_domain_destroy()` (`hvm.c:792-797`) runs post-RCU when no domain/vCPU references remain. Confirmed intact.
  - **XSA-166 (`b452430a4c`)** and **XSA-220 (`de20bb6c4f`)**: code subsequently moved out of `hvm.c:1-1486` (to `xen/common/ioreq.c` and `xen/arch/x86/msr.c`).
- Checked for recurrence of XSA-116 (teardown race / UAF during relinquish) and XSA-305/assert-crash patterns in lines 1-1486: no UAF found in `hvm_domain_relinquish_resources()`; debug-only `ASSERT()` reachable from stubdom found in `hvm_do_resume()` -> `hvm_inject_event()` (**LEAD X44-0035-01**).
- Leads produced: **LEAD X44-0035-01**.
