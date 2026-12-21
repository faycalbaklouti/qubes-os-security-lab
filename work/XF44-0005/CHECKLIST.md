# Chunk X44-0005 Bug-Class Checklist

Chunk: `X44-0005` (`r44`, `xen/arch/x86/domctl.c:1-1446`, 5 functions: `update_domain_cpu_policy`, `vcpu_set_vmce`, `arch_get_domain_info`, `do_vmtrace_op`, `arch_do_domctl`).

Reachability note check against `scope.tsv`: `scope.tsv` describes reachability as "the domctl subset a stub domain may use on its target (XSM_DM_PRIV)". Checking `xen/common/domctl.c:377-553` and `xen/include/xsm/dummy.h:78-175` shows two additional facts:
- `arch_get_domain_info` (`xen/arch/x86/domctl.c:144-152`) is reached by a PV64 stub domain targeting its HVM domain via `XEN_DOMCTL_getdomaininfo` (`xen/common/domctl.c:379-389`, `xsm_getdomaininfo(XSM_XS_PRIV, d)` falling through to `XSM_DM_PRIV`).
- All seven sub-ops dispatched at `xen/common/domctl.c:535-543` (`XEN_DOMCTL_ioport_permission`, `XEN_DOMCTL_ioport_mapping`, `XEN_DOMCTL_irq_permission`, `XEN_DOMCTL_gsi_permission`, `XEN_DOMCTL_bind_pt_irq`, `XEN_DOMCTL_unbind_pt_irq`, `XEN_DOMCTL_getpageframeinfo3`) enter `arch_do_domctl()` before `xsm_domctl()`, so any unprivileged domain (HVM, PVH, PV64 stub domain, or driver domain) executes the pre-XSM code in those cases on arbitrary existing domain IDs (e.g. dom0 = 0). Only `bind_pt_irq`, `unbind_pt_irq`, and `ioport_mapping` continue past XSM for a stub domain (`XSM_DM_PRIV`).
- `update_domain_cpu_policy`, `vcpu_set_vmce`, `do_vmtrace_op`, and all remaining `arch_do_domctl` cases run only after `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` (dom0-only under `CONFIG_XSM=n`).

---

## a. Sizes, counts and indices from a guest

Checked:
- `xen/arch/x86/domctl.c:236-242` (`XEN_DOMCTL_ioport_permission`): `unsigned int fp, np`; checked `(fp + np) <= fp || (fp + np) > MAX_IOPORTS` (catches `np == 0`, 32-bit unsigned wrap, and upper bound `0x10000`).
- `xen/arch/x86/domctl.c:263-268` (`XEN_DOMCTL_irq_permission`): `unsigned int pirq`; checked `pirq >= currd->nr_pirqs`.
- `xen/arch/x86/domctl.c:294-307` (`XEN_DOMCTL_gsi_permission`): `unsigned int gsi` passed to `gsi_2_irq(gsi)` (`xen/arch/x86/io_apic.c:997-1014`, which bounds-checks `gsi > highest_gsi()`); `uint32_t flags` checked against `~XEN_DOMCTL_GSI_ACTION_MASK` (`1`).
- `xen/arch/x86/domctl.c:328-343` (`XEN_DOMCTL_getpageframeinfo3`, dom0-only after line 334): `uint64_aligned_t num` narrowed to `unsigned int` and checked `num > 1024 || num != domctl->u.getpageframeinfo3.num`.
- `xen/arch/x86/domctl.c:628-635` (`XEN_DOMCTL_bind_pt_irq`): `int irq = domain_pirq_to_irq(d, bind->machine_irq)` (`uint32_t machine_irq` looked up in radix tree); `if ( irq <= 0 ) ret = -EPERM;` lacks `break` and falls through to `irq_access_permitted(currd, irq)` (where `0` and sign-extended negative values are absent from `currd->irq_caps`). `bind->u.pci.{bus,device,intx}` are forwarded to `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:446-452`), where `hvm_pci_intx_gsi()` masks to `[16..47] < NR_HVM_DOMU_IRQS` and `hvm_pci_intx_link()` masks to `[0..3]`, while `hvm_irq_dpci->link_cnt[link]` is `uint8_t` with no duplicate/upper bound in `pt_irq_create_bind()` (callee file outside this chunk).
- `xen/arch/x86/domctl.c:656-679` (`XEN_DOMCTL_unbind_pt_irq`): `int irq = domain_pirq_to_irq(d, bind->machine_irq)` passed directly to `irq_access_permitted(currd, irq)` without an explicit `irq <= 0` guard.
- `xen/arch/x86/domctl.c:687-710` (`XEN_DOMCTL_ioport_mapping`): `unsigned int fgp, fmp, np`; checked `((fgp | fmp | (np - 1)) >= MAX_IOPORTS) || ((fgp + np) > MAX_IOPORTS) || ((fmp + np) > MAX_IOPORTS)`, preventing `np == 0`, wrap, and out-of-range ports. However, range overlap checks against existing `hvm->g2m_ioport_list` entries are absent: lines 729 and 768 test only exact `g2m_ioport->mport == fmp` and ignore `np` and overlapping sub-ranges.
- `xen/arch/x86/domctl.c:106-142` (`vcpu_set_vmce`, dom0-only): caller at line 845 enforces `evc->size >= offsetof(typeof(*evc), vmce)` before subtracting at line 126.
- `xen/arch/x86/domctl.c:578, 794, 921, 952, 1163` (dom0-only sub-ops): `vcpu >= d->max_vcpus` checked before `d->vcpu[...]`.
- `xen/arch/x86/domctl.c:1033-1076` (`setvcpuextstate`, dom0-only): `evc->size` bounded between `PV_XSAVE_HDR_SIZE` and `PV_XSAVE_SIZE(xfeature_mask)` and checked against `PV_XSAVE_SIZE(_xcr0_accum)`.

Leads produced: `X44-0005-01`.

---

## b. Guest-controlled array indices without nospec barriers

Checked:
- Grepped `xen/arch/x86/domctl.c` for `array_index_nospec` and `evaluate_nospec`: none present in the chunk.
- `xen/arch/x86/domctl.c:267-270` (`XEN_DOMCTL_irq_permission`, pre-XSM): `pirq >= currd->nr_pirqs` checked without `evaluate_nospec` before `domain_pirq_to_irq(currd, pirq)` (which performs a radix-tree walk where each level masks slot index with `& RADIX_TREE_MAP_MASK`, bounding array access to `[0..63]`).
- `xen/arch/x86/domctl.c:302` (`XEN_DOMCTL_gsi_permission`, pre-XSM): `gsi` passed to `gsi_2_irq(gsi)` -> `mp_find_ioapic(gsi)` linear loop over `nr_ioapics` and `apic_pin_2_gsi_irq(ioapic, pin)` loop over `mp_irq_entries`.
- `xen/arch/x86/domctl.c:628, 656` (`bind_pt_irq`, `unbind_pt_irq`): `bind->machine_irq` passed to `domain_pirq_to_irq(d, ...)` (radix tree with masked slot indices).
- `xen/arch/x86/domctl.c:166` (`do_vmtrace_op`, dom0-only): uses `domain_vcpu(d, op->vcpu)` (which applies `array_index_nospec`).
- `xen/arch/x86/domctl.c:579, 795, 922, 953, 1164` (`sendtrigger`, `get/set_ext_vcpucontext`, `debug_op`, `get/setvcpuextstate`, `get/set_vcpu_msrs`, all dom0-only): index `d->vcpu[...]` directly without `domain_vcpu()` / `array_index_nospec`.

Leads produced: none.

---

## c. Guest memory double fetch and guest handle copies

Checked:
- Entry copy: `xen/common/domctl.c:322` copies `struct xen_domctl` once into stack-local `curop` (`op`) via checked `copy_from_guest(op, u_domctl, 1)` before `arch_do_domctl()` runs.
- Exit copyback: `xen/arch/x86/domctl.c:1442` uses `__copy_to_guest(u_domctl, domctl, 1)` (safe because `u_domctl` was range-checked by `copy_from_guest` on entry) and `copyback` is `false` for all 7 pre-XSM / stubdom-reachable cases (`getpageframeinfo3` writes directly to `array`, others have `copyback = false`).
- `xen/arch/x86/domctl.c:351, 397, 414` (`getpageframeinfo3`, dom0-only after line 334): uses checked `raw_copy_from_guest` at line 351 before `__raw_copy_to_guest` on the identical address and width at line 397; line 414 uses `__copy_to_guest(u_domctl, domctl, 1)` on the already-checked `u_domctl`.
- `xen/arch/x86/domctl.c:469, 519, 986, 992, 1014, 1043, 1215, 1239` (dom0-only): all use checked `copy_from_guest*` / `copy_to_guest*` into private `xmalloc` buffers or stack locals; `setvcpuextstate` (`1043-1084`) validates and restores from the private `receive_buf` copy (no double fetch).
- `xen/arch/x86/domctl.c:65-70, 1392-1405` (`update_domain_cpu_policy`, `get_cpu_policy`, dom0-only): delegate to `x86_cpuid_copy_{from,to}_buffer` and `x86_msr_copy_{from,to}_buffer`.

Leads produced: none.

---

## d. Locking, RCU, teardown races, and use-after-free

Checked:
- `xen/arch/x86/domctl.c:615-651` (`XEN_DOMCTL_bind_pt_irq`, `XSM_DM_PRIV`, dispatched without `domctl_lock` at `xen/common/domctl.c:539-542`):
  - No `d->is_dying` check in `do_domctl()`, `arch_do_domctl()`, `pt_irq_create_bind()`, or `pirq_guest_bind()`. After `domain_kill(d)` runs `domain_relinquish_resources(d)` -> `pci_release_devices(d)` -> `arch_pci_clean_pirqs(d)` (`xen/arch/x86/domain.c:2483`), `d` remains in `domlist` with `is_iommu_enabled(d) == true` and its `pirq_tree` intact while `currd->target` holds a reference on `d` (or during `domain_relinquish_resources` continuations). Calling `XEN_DOMCTL_bind_pt_irq` re-allocates `hvm_domain_irq(d)->dpci` and re-binds a hardware PIRQ via `pirq_guest_bind(d->vcpu[0], ...)`. When `currd` exits and `complete_domain_destroy(d)` runs, `hvm_domain_destroy(d)` (`xen/arch/x86/domain.c:963`) executes `XFREE(d->arch.hvm.irq)` without freeing `dpci`/`girq`/`digl` and before `free_domain_pirqs(d)` (`xen/arch/x86/domain.c:968`) unbinds the hardware IRQ, causing a permanent heap leak and a NULL-pointer dereference (`hvm_do_IRQ_dpci` -> `domain_get_irq_dpci(d)`) or `get_knownalive_domain(d)` refcount bypass -> `dpci_softirq`/`hvm_dirq_assist` UAF.
  - Holds `read_lock(&currd->caps_lock)` (line 632) and global `pcidevs_lock()` (line 638) across `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:273-278`), which busy-waits on `pt_pirq_softirq_active(pirq_dpci)` with `cpu_relax(); goto restart;` without processing softirqs or returning `-ERESTART`. If the bound hardware IRQ interrupts the same pCPU during `bind_pt_irq`, `ret_from_intr` (`xen/arch/x86/x86_64/entry.S:701-704`) returns directly to Xen without running `dpci_softirq`, causing an unrecoverable same-pCPU livelock while holding global `pcidevs_lock()`.
  - Checked lock ordering of `caps_lock`, `pcidevs_lock`, `d->event_lock`, `d->irq_caps->lock`, and `hvm->g2m_ioport_lock` across the tree: `caps_lock` is always outermost (ordered by `domain_id` in `iocaps_double_lock`), never taken inside `pcidevs_lock`, `event_lock`, or `g2m_ioport_lock`.
- `xen/arch/x86/domctl.c:270, 628, 656` (`domain_pirq_to_irq` without `event_lock`): `do_domctl` holds RCU read lock via `rcu_lock_domain_by_id`, and both `radix_tree_node_free` (`xen/common/radix-tree.c:74`) and `free_pirq_struct` (`xen/common/domain.c:2429`) defer frees with `call_rcu`, preventing node/struct UAF during lookup. Note TOCTOU between line 628/656 lookup and `pt_irq_{create,destroy}_bind`, though `currd` can only map IRQs permitted to it.
- `xen/arch/x86/domctl.c:234-259, 685-785` (`XEN_DOMCTL_ioport_permission` and `XEN_DOMCTL_ioport_mapping`):
  - `XEN_DOMCTL_ioport_permission(allow=0)` (`domctl.c:255`) calls `ioports_deny_access(d, fp, fp + np - 1)` under `iocaps_double_lock(d, true)` without touching `d->arch.hvm.g2m_ioport_list`.
  - `XEN_DOMCTL_ioport_mapping(add=1)` (`domctl.c:727-758`) drops `g2m_ioport_lock` at line 749 before calling `ioports_permit_access(d, ...)` at line 751 (brief window where `g2m_portio_{read,write}` can use an entry whose `ioports_permit_access` has not yet succeeded).
  - `hvm_domain_destroy()` (`xen/arch/x86/hvm/hvm.c:792`) frees `g2m_ioport_list` only after `domlist_remove(d)` + RCU grace period (`complete_domain_destroy`), so `rcu_lock_domain_by_id` prevents racing with `g2m_ioport_list` teardown.
- `xen/arch/x86/domctl.c:144-152` (`arch_get_domain_info`): reads immutable/atomic fields of RCU-locked `d`.

Leads produced: `X44-0005-01`, `X44-0005-02`, `X44-0005-03`.

---

## e. Reference counts

Checked:
- `do_domctl()` (`xen/common/domctl.c:370, 958`): `rcu_lock_domain_by_id()` paired with `rcu_unlock_domain()` on all exit paths of `arch_do_domctl()` (including direct `return` at lines 229, 419, 1133).
- `xen/arch/x86/domctl.c:357, 394-395` (`getpageframeinfo3`, dom0-only): `get_page_from_gfn()` paired with `if ( page ) put_page(page);` on every iteration before the `-EFAULT` / preemption checks.
- `xen/arch/x86/domctl.c:433-451` (`hypercall_init`, dom0-only): `get_page_from_gfn()` + `get_page_type(page, PGT_writable_page)` paired with `put_page(page)` on type failure and `put_page_and_type(page)` on success.
- `xen/arch/x86/domctl.c:1135, 1141` (`set_broken_page_p2m`, dom0-only): `get_gfn_query()` paired with `put_gfn()` on both branches; early `return -EINVAL` at line 1133 happens before `get_gfn_query()`.
- `xen/arch/x86/domctl.c:639` -> `pt_irq_create_bind()` -> `hvm_do_IRQ_dpci()` -> `raise_softirq_for()` (`xen/drivers/passthrough/x86/hvm.c:80`): calls `get_knownalive_domain(pirq_dpci->dom)`, which does `atomic_inc(&d->refcnt)` with only a debug `ASSERT(!(atomic_read(&d->refcnt) & DOMAIN_DESTROYED))` (`xen/include/xen/sched.h:739-743`). When `XEN_DOMCTL_bind_pt_irq` binds a PIRQ to a dying/dead `d` after `arch_pci_clean_pirqs(d)`, a firing IRQ after `d->refcnt` transitions to `DOMAIN_DESTROYED` breaks domain refcounting in release builds (`CONFIG_DEBUG=n`).

Leads produced: `X44-0005-02`.

---

## f. Error paths that leave state half-updated

Checked:
- `xen/arch/x86/domctl.c:727-758` (`XEN_DOMCTL_ioport_mapping`, `add != 0`, stubdom-reachable):
  - When an existing entry matches `g2m_ioport->mport == fmp` (`found = 1`), lines 731-732 overwrite `g2m_ioport->gport = fgp` and `g2m_ioport->np = np` before calling `ioports_permit_access(d, fmp, fmp + np - 1)` at line 751. If `ioports_permit_access()` fails (e.g. `-ENOMEM`), line 752 (`if ( ret && !found && g2m_ioport )`) skips rollback because `found == 1`, leaving `g2m_ioport` permanently updated to the new `(fgp, np)` while `d->arch.ioport_caps` was not updated.
  - When `found == 0`, lines 747-749 insert the entry and drop `g2m_ioport_lock` before `ioports_permit_access()`, leaving a transient window before line 755 removes it on error.
- `xen/arch/x86/domctl.c:766-781` (`XEN_DOMCTL_ioport_mapping`, `add == 0`, stubdom-reachable): deletes only the first `g2m_ioport` with exact `mport == fmp` (ignoring `np` and any overlapping entries in `[fmp, fmp + np - 1]`), then calls `ioports_deny_access(d, fmp, fmp + np - 1)`, leaving `g2m_ioport_list` and `d->arch.ioport_caps` out of sync.
- `xen/arch/x86/domctl.c:255` (`XEN_DOMCTL_ioport_permission`, `allow == 0`): revokes `d->arch.ioport_caps` via `ioports_deny_access()` without updating `d->arch.hvm.g2m_ioport_list`.
- `xen/arch/x86/domctl.c:852-878` (`XEN_DOMCTL_set_ext_vcpucontext`, dom0-only): updates PV `sysenter_*`/`syscall32_*` fields before calling `vcpu_set_vmce(v, evc)`; if `vcpu_set_vmce` fails, those PV fields remain modified.
- `xen/arch/x86/domctl.c:44-104` (`update_domain_cpu_policy`, dom0-only): builds a duplicate `new` and swaps into `d->arch.cpu_policy` only after full validation.
- `xen/arch/x86/domctl.c:1236-1276` (`set_vcpu_msrs`, dom0-only): returns partial progress via `vmsrs->msr_count = i` on error by contract.
- `xen/arch/x86/domctl.c:1388-1408` (`get_cpu_policy`, dom0-only): if `x86_cpuid_copy_to_buffer` succeeds and `x86_msr_copy_to_buffer` fails, guest CPUID buffer was written while `copyback` stays `false`.

Leads produced: `X44-0005-01`.

---

## g. Hypercall continuations and preemption

Checked:
- `xen/arch/x86/domctl.c:227-231` (`XEN_DOMCTL_shadow_op`, dom0-only): creates continuation `__HYPERVISOR_paging_domctl_cont` on `-ERESTART`.
- `xen/arch/x86/domctl.c:338-422` (`XEN_DOMCTL_getpageframeinfo3`, dom0-only after line 334): caps `num <= 1024`, checks `hypercall_preempt_check()` on translated domains, writes remaining `num` and advanced `array.p` before creating `__HYPERVISOR_domctl` continuation.
- `xen/arch/x86/domctl.c:638-640` (`XEN_DOMCTL_bind_pt_irq`, stubdom-reachable): no `-ERESTART` continuation path; holds `read_lock(&currd->caps_lock)` and `pcidevs_lock()` while `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:273-278`) executes an unbounded `cpu_relax(); goto restart;` busy-wait on `pt_pirq_softirq_active(pirq_dpci)` without calling `process_pending_softirqs()`.
- `xen/arch/x86/domctl.c:728, 767` (`XEN_DOMCTL_ioport_mapping`, stubdom-reachable): iterates `hvm->g2m_ioport_list` under `write_lock(&hvm->g2m_ioport_lock)` without preemption; list length is bounded by distinct machine ports permitted to `currd` (`<= 65536`, typically `<= 256` per PCI I/O BAR).
- `xen/arch/x86/domctl.c:673` (`XEN_DOMCTL_unbind_pt_irq`, stubdom-reachable): `pt_irq_destroy_bind()` walks `hvm_irq_dpci->girq[guest_gsi]` and `pirq_dpci->digl_list` under `write_lock(&d->event_lock)` without preemption (bounded by prior `bind_pt_irq` calls, which themselves are unbounded in `xen/drivers/passthrough/x86/hvm.c:426-453`, outside this chunk).

Leads produced: `X44-0005-03`.

---

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths

Checked:
- `xen/arch/x86/domctl.c:56, 164, 557, 570, 1203`: `ASSERT_UNREACHABLE()` / `ASSERT()` all lie in dom0-only paths (`update_domain_cpu_policy`, `do_vmtrace_op`, `set_address_size`, `get_address_size`, `get_vcpu_msrs`) and are backed by explicit error returns (`-EOPNOTSUPP`, `-ENXIO`) or impossible conditions (`is_hvm_domain` / `is_pv_domain` exhaustive on x86).
- `xen/arch/x86/domctl.c:129, 131`: compile-time `BUILD_BUG_ON`.
- No direct `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in lines 1-1446.
- Indirectly reachable from `xen/arch/x86/domctl.c:639` (`XEN_DOMCTL_bind_pt_irq`, stubdom-reachable) -> `pt_irq_create_bind()` -> `hvm_do_IRQ_dpci()` -> `raise_softirq_for()` (`xen/drivers/passthrough/x86/hvm.c:80`): `get_knownalive_domain(pirq_dpci->dom)` (`xen/include/xen/sched.h:739-743`) relies solely on `ASSERT(!(atomic_read(&d->refcnt) & DOMAIN_DESTROYED))`, which is compiled out in Qubes release builds (`CONFIG_DEBUG=n`), allowing `dpci_softirq` to proceed against a destroyed/freed domain.
- Indirectly reachable from `xen/arch/x86/domctl.c:638-640`: same-pCPU livelock holding `pcidevs_lock()` triggers the Xen NMI watchdog panic.

Leads produced: `X44-0005-02`, `X44-0005-03`.

---

## i. Uninitialized data copied to a guest

Checked:
- `xen/arch/x86/domctl.c:144-152` (`arch_get_domain_info`, stubdom-reachable): `getdomaininfo()` zeroes `*info` via `memset(info, 0, sizeof(*info))` at `xen/common/domctl.c:60` before calling `arch_get_domain_info()`.
- All 7 pre-XSM / stubdom-reachable cases in `arch_do_domctl`: `copyback` remains `false` (except `getpageframeinfo3`, which is dom0-only after line 334 and writes initialized `unsigned long type`).
- `xen/arch/x86/domctl.c:1349-1357` (`domctl_psr_get_val` in `XEN_DOMCTL_psr_alloc`, dom0-only): `uint32_t v_;` is uninitialized; when `psr_get_val()` returns an error (`xen/arch/x86/psr.c:874, 878, 882, 887`) without writing `*val`, line 1354 assigns `(domctl)->u.psr_alloc.data = v_;` and line 1355 sets `copyback = true`, copying 4 bytes of uninitialized Xen stack back to dom0. (Not a guest security issue because `XEN_DOMCTL_psr_alloc` is behind `xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`; fixed post-4.22 in upstream commit `015aa2e11f`.)
- `xen/arch/x86/domctl.c:803-838` (`get_ext_vcpucontext`, dom0-only): zeroes PV fields on HVM and fills all vmce fields; input `domctl` came from guest copy.
- `xen/arch/x86/domctl.c:1149` (`get_vcpu_msrs`, dom0-only): `struct xen_domctl_vcpu_msr msr = {};` zero-initialized.

Leads produced: none (dom0-only uninitialized `v_` at line 1350 noted above).

---

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs

Checked:
- `xen/include/hypercall-defs.c:278`: `domctl` dispatches to `do_domctl` across all modes (no separate `compat_domctl` because `struct xen_domctl` uses fixed-width / `uint64_aligned_t` / `XEN_GUEST_HANDLE_64` ABI). `CONFIG_PV32` is off and `CONFIG_COMPAT=y` in `r44/xen/.config`; 32-bit HVM guests invoke `do_domctl` directly and reach the same 7 pre-XSM paths as 64-bit guests.
- `xen/arch/x86/domctl.c:329` (`getpageframeinfo3`, dom0-only): switches element width (`4` vs `8`) via `has_32bit_shinfo(currd)`.
- PV vs HVM/PVH differences in pre-XSM checks: `bind_pt_irq` (`621`), `unbind_pt_irq` (`659`), and `ioport_mapping` (`696`) check `is_hvm_domain(d)` before their `xsm_*` hooks, returning `-EINVAL` or `-EOPNOTSUPP` for PV domains (dom0 and PV64 stub domains) versus `-EPERM` (or `-EINVAL` with invalid range) for HVM/PVH domains (note PVH domains have `is_hvm_domain(d) == true`).
- Other vCPUs: `bind_pt_irq` (`domctl.c:639` -> `pt_irq_create_bind` at `hvm.c:310, 521`) passes `d->vcpu[0]` to `pirq_guest_bind()` and accesses `d->vcpu[dest_vcpu_id]` (`hvm.c:371`); `d`'s vCPUs are not destroyed until `complete_domain_destroy()`, after `domlist_remove(d)` + RCU grace period, so `d->vcpu[0]` stays allocated while RCU-locked. `ioport_mapping` (`domctl.c:727-774`) synchronizes against concurrent HVM vCPUs running `g2m_portio_{accept,read,write}` via `hvm->g2m_ioport_lock`, except during the window between line 749 (`write_unlock`) and line 751 (`ioports_permit_access`).
- `vcpu_pause`/`domain_pause` self-pause guards in dom0-only ops (`do_vmtrace_op:161`, `sethvmcontext:460`, `gethvmcontext:490`, `gethvmcontext_partial:530`, `get_ext_vcpucontext:800`, `set_ext_vcpucontext:842`, `gettscinfo:884`, `settscinfo:899`, `debug_op:926`, `set/getvcpuextstate:957`, `audit_p2m:1115`, `get/set_vcpu_msrs:1168`, `set_cpu_policy:1411`): all present.

Leads produced: `X44-0005-05`.

---

## k. XSM checks for stub domains and driver domains

Checked:
- Verified all XSM hooks in `xen/include/xsm/dummy.h` (`CONFIG_XSM=n` in Qubes `r44/xen/.config`) and all 3 `arch_do_domctl` call sites in `xen/common/domctl.c:542, 580, 951`:
  - `XEN_DOMCTL_ioport_permission` (`244`): `xsm_ioport_permission(XSM_PRIV, ...)` — dom0 only, but range check at line 241 runs before XSM.
  - `XEN_DOMCTL_irq_permission` (`274`): `xsm_irq_permission(XSM_PRIV, ...)` — dom0 only, but `pirq >= currd->nr_pirqs` (`267`) and `domain_pirq_to_irq(currd, pirq)` (`270`) run before XSM.
  - `XEN_DOMCTL_gsi_permission` (`309`): `xsm_irq_permission(XSM_PRIV, ...)` — dom0 only, but `flags` check (`299`) and `gsi_2_irq(gsi)` (`302`, which calls `mp_find_ioapic(gsi)` with un-rate-limited `printk(KERN_ERR)` at `xen/arch/x86/mpparse.c:862`) run before XSM.
  - `XEN_DOMCTL_getpageframeinfo3` (`334`): `xsm_domctl(XSM_PRIV, d, domctl)` runs first before any parameter check or guest access.
  - `XEN_DOMCTL_bind_pt_irq` (`624`): `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` — stub domain reaches post-XSM path; `is_hvm_domain(d)` (`621`) runs before XSM.
  - `XEN_DOMCTL_unbind_pt_irq` (`662`): `xsm_unbind_pt_irq(XSM_DM_PRIV, d, bind)` — stub domain reaches post-XSM path; BOTH `domain_pirq_to_irq(d, bind->machine_irq)` (`656`) and `is_hvm_domain(d)` (`659`) run before XSM.
  - `XEN_DOMCTL_ioport_mapping` (`712`): `xsm_ioport_mapping(XSM_DM_PRIV, d, ...)` — stub domain reaches post-XSM path; `is_hvm_domain(d)` (`696`) and range check (`703`) run before XSM. Post-XSM, `ioport_mapping(add=1)` checks only `ioports_access_permitted(currd, ...)` (`719`) and implicitly grants `ioports_permit_access(d, ...)` (`751`) without checking `ioports_access_permitted(d, ...)` (unlike `XEN_DOMCTL_memory_mapping` at `xen/common/domctl.c:473`), allowing a stub domain to re-grant `d` I/O port access during detach after dom0 has revoked `d`'s `ioport_caps`.
  - All other `arch_do_domctl` cases and `update_domain_cpu_policy`, `vcpu_set_vmce`, `do_vmtrace_op`: gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` before entering `arch_do_domctl`.
  - Driver domains (`sys-net`, `sys-usb`) have `currd->target == NULL` and `is_control_domain(currd) == false`, so they pass neither `XSM_PRIV` nor `XSM_DM_PRIV`, but they still reach all pre-XSM code in lines 234-336 and 615-714 like any unprivileged domain.

Leads produced: `X44-0005-01`, `X44-0005-04`, `X44-0005-05`.

---

## l. Chunk XSA history re-check

Checked all 12 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/domctl.c`:
- **XSA-7** (`73db9f65daca`): canonical address check for PV `sysenter`/`syscall32` callbacks in `set_ext_vcpucontext` (`domctl.c:849-851`). Intact (dom0-only).
- **XSA-46** (`545607eb3cfe`): host-IRQ permission check (`irq <= 0 || !irq_access_permitted(...)`) in `bind_pt_irq` and `unbind_pt_irq`. When XSA-492 refactored `bind_pt_irq` (`domctl.c:628-635`), the `break` after `if ( irq <= 0 ) ret = -EPERM;` was dropped (fallthrough still caught by `irq_access_permitted(currd, irq)` since IRQ 0 and negative values are absent from `irq_caps`), and in `unbind_pt_irq` (`domctl.c:656`) `domain_pirq_to_irq(d, ...)` was placed before `xsm_unbind_pt_irq`.
- **XSA-72** (`41d8869003e9`): `gethvmcontext` copies `c.cur` instead of `c.size` (`domctl.c:519`). Intact (dom0-only).
- **XSA-74** (`19f027cc5daf`): restricted `XEN_DOMCTL_getmemlist` (sub-op later removed from `domctl.c`).
- **XSA-77** (`53f808a3880d`): `domain_pause(d)` and `d == currd` check in `set_ext_vcpucontext` (`domctl.c:842-878`). Intact (dom0-only).
- **XSA-97** (`95e6d8222468`): preemption continuation on `XEN_DOMCTL_shadow_op` (`domctl.c:228-230`). Intact (dom0-only). Same class (missing preemption/continuation on a stubdom-reachable op) exists at `XEN_DOMCTL_bind_pt_irq` (`domctl.c:638-640` -> `pt_irq_create_bind` busy-wait loop).
- **XSA-125** (`518ae14973a4`): `XEN_DOMCTL_getpageframeinfo3` / p2m bounds; current `getpageframeinfo3` (`domctl.c:326-425`) checks `xsm_domctl(XSM_PRIV)` first and caps `num <= 1024`.
- **XSA-127** (`131a0ea637e3`): `d == currd` guard against self-`domain_pause` in `gettscinfo`/`settscinfo` (`domctl.c:884, 899`) and verified across all other `domain_pause`/`vcpu_pause` sites in this chunk.
- **XSA-132** (`4ff3449f0e9d`): uninitialized hypervisor stack copyback (`gettscinfo`). Same class recurred at `domctl_psr_get_val` (`domctl.c:1350`, dom0-only; fixed post-4.22 in `015aa2e11f`).
- **XSA-273** (`fd9823faf9df`): `MSR_FLUSH_CMD` policy handling (subsequently moved to `update_domain_cpu_policy` / `domain_cpu_policy_changed`).
- **XSA-491** (`7787f8e9396d`): added `hvm->g2m_ioport_lock` to `XEN_DOMCTL_ioport_mapping` (`domctl.c:727-774`) and `g2m_portio_*` (`xen/arch/x86/hvm/io.c:147-249`) specifically because DM stub domains can call `XEN_DOMCTL_ioport_mapping`. The fix did not address stale `g2m_ioport_list` entries left behind by `XEN_DOMCTL_ioport_permission(allow=0)` (`domctl.c:255`) or partial/offset `XEN_DOMCTL_ioport_mapping(add=0)` (`domctl.c:768`), nor missing `ioports_access_permitted(d, ...)` checks in `ioport_mapping(add=1)` and `g2m_portio_{read,write}`, nor the `found == 1` error-path rollback gap (`domctl.c:731-752`).
- **XSA-492** (`6b71151cd84c`, `9f54e10bf3`, `e263eeaf71`, `9ac94138a5`): moved `ioport_permission`, `ioport_mapping`, `irq_permission`, `gsi_permission`, `bind_pt_irq`, `unbind_pt_irq`, and `getpageframeinfo3` out from under `domctl_lock` and ahead of `xsm_domctl()`. This introduced pre-XSM execution of `gsi_2_irq()` (`domctl.c:302`), pre-XSM domid-existence / PV-vs-HVM type checks (`241, 267, 299, 621, 656-659, 696-704`), and lockless concurrency between `XEN_DOMCTL_bind_pt_irq` (`615-651`, which lacks `d->is_dying`) and `domain_kill(d)` -> `pci_release_devices(d)` -> `arch_pci_clean_pirqs(d)`.

Leads produced: `X44-0005-01`, `X44-0005-02`, `X44-0005-03`, `X44-0005-04`, `X44-0005-05`.
