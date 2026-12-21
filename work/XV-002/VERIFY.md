VERDICT X44-0011-01: refuted
VERDICT X44-0011-02: needs-lab
VERDICT X44-0011-03: duplicate tracker advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md
VERDICT X44-0011-04: code-note
VERDICT X44-0013-01: duplicate XSA-552 (QSB-131; stable-4.22 0f55dac2b9df, 59e7e39179; tracker note EXP-U67-N01)
VERDICT X44-0013-02: duplicate tracker EXP-U71-F01
VERDICT X44-0013-03: duplicate tracker EXP-U71-F02 (proofs/xen__x86-fred-pv-ibpb-entry)
VERDICT X44-0014-01: duplicate tracker EXP-U71-F01
VERDICT X44-0014-02: duplicate tracker EXP-U71-F02 (proofs/xen__x86-fred-pv-ibpb-entry)
VERDICT X44-0014-03: duplicate XSA-516 (CVE-2026-79609, fix 288fb615858e; Qubes XSA tracker: not affected)
VERDICT X44-0014-04: duplicate tracker EXP-U71-N02
VERDICT X44-0016-01: code-note
VERDICT X44-0016-02: code-note
VERDICT X44-0017-01: duplicate XSA-552 (QSB-131; stable-4.22 a00279bc19, 59e7e39179; tracker note EXP-U67-N01)
VERDICT X44-0017-02: duplicate tracker EXP-U19-02 (proofs/xenproject__xen__stime2tsc-overflow)
VERDICT X44-0018-01: code-note
VERDICT X44-0018-02: duplicate XSA-538 (QSB-130, CVE-2026-119787, fix 366ad1900b / stable-4.22 55c8f43cef; tracker EXP-U68)
VERDICT X44-0019-01: code-note
VERDICT X44-0019-02: duplicate tracker EXP-U56-N04
VERDICT X44-0019-03: code-note
VERDICT X44-0019-04: code-note
VERDICT X44-0020-01: needs-lab

XF44-0012 (chunk X44-0012) and XF44-0015 (chunk X44-0015) raised no leads: neither FINDINGS.md has a `## LEAD` line.

# XV-002: second review of the leads of XF44-0011 through XF44-0020

Reviewed lanes: XF44-0011 through XF44-0020 (all ten ran on `ai-gateway/gemini/gemini-4-neon`).
Models in this verification session (from `out.jsonl`): `anthropic/claude-opus-5-5` verified `X44-0011-01` through `X44-0019-04` and began tracing `X44-0020-01` before a provider safeguard stop; refusal fallbacks `ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon` completed `X44-0020-01` and wrote the deliverables. Source review only, no tests and no test code.

Trees checked: `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches) and `trees/r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, 84 patches). Newer upstream references: `QubesOS/xen` `dev-qubes` `119f9b8f47`, upstream `xen.git` `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. Line numbers refer to `r44` unless noted otherwise.

## Qubes configuration facts used for reachability

- Hypervisor build (`xen/.config` on both `r44` and `r43`): `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, and `CONFIG_SPECULATIVE_HARDEN_{ARRAY,BRANCH,GUEST_ACCESS,LOCK}=y`.
- Guest modes under Qubes defaults: standard AppVMs are PVH (`is_hvm_domain(d)` true, HAP enabled, no emulated device model, `emulation_flags == X86_EMU_LAPIC`, so `has_pirq(d)` is false). HVM qubes (`sys-net`, `sys-usb`, standalone HVMs) run with a separate PV64 Linux stub domain (`src->target == d`), for which the dummy XSM policy (`xen/include/xsm/dummy.h:93-95`) permits `XSM_DM_PRIV` hypercalls targeting `d`.
- 32-bit hypercall compatibility (`hvm_hypercall()` in `xen/arch/x86/hvm/hypercall.c:111-181`): any HVM or PVH guest kernel can switch a vCPU into 32-bit protected/PAE mode (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LMA=0`), where `hvm_guest_x86_mode(curr)` is not `X86_MODE_64BIT`, `curr->hcall_compat = true`, and `call_handlers_hvm32()` dispatches to the `compat_*` handlers enabled in `xen/include/hypercall-defs.c`.

---

## XF44-0011 (`xen/arch/x86/physdev.c`)

### X44-0011-01: `physdev_hvm_map_pirq()` indexing `girq[*index]` (`xen/arch/x86/physdev.c:48-65`)

`physdev_hvm_map_pirq()` checks `if ( *index < 0 || *index >= NR_HVM_DOMU_IRQS )` at line 48, calls out-of-line `domain_get_irq_dpci(d)` at line 56, and iterates `&hvm_irq_dpci->girq[*index]` at lines 62-65 without `array_index_nospec()`.

- Reach: `physdev_map_pirq()` calls `physdev_hvm_map_pirq()` only when `d == current->domain && is_hvm_domain(d) && has_pirq(d)` (`physdev.c:100-109`; in `r43`, `hvm_physdev_op()` also gates `PHYSDEVOP_map_pirq` on `has_pirq(currd)`). PVH guests never have `X86_EMU_USE_PIRQ`, and `libxl` defaults `b_info->u.hvm.pirq` to `false` for fresh HVM domains (`tools/libs/light/libxl_create.c:398`). A PV64 stub domain acting on its HVM target has `d != current->domain`, so it skips `physdev_hvm_map_pirq()`.
- Defect: none under Qubes build settings. Between the bounds check at line 48 and the `girq[*index]` address calculation at line 63 sits the out-of-line call `domain_get_irq_dpci(d)` (`xen/drivers/passthrough/x86/hvm.c:151-157`), which evaluates `if ( !d || !is_hvm_domain(d) )`. With `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` (`xen/.config:71`), `is_hvm_domain()` expands through `evaluate_nospec()`, emitting an `lfence` on both branch outcomes before returning `hvm_irq_dpci`. Because the base pointer `hvm_irq_dpci` depends on that return value, speculative execution past a mispredicted bounds branch at line 48 is serialised before `girq[*index]` can be dereferenced.
- Newer code and `r43`: `r43` and `dev-qubes` `119f9b8f47` have the same code.
- Why `refuted`: not reachable under default Qubes domain creation, and `domain_get_irq_dpci()` already places an `evaluate_nospec()` `lfence` between the bounds check and the array access.

### X44-0011-02: `allocate_and_map_msi_pirq()` leaks a host IRQ when the target `pirq` is already mapped (`xen/arch/x86/physdev.c:126`, `xen/arch/x86/irq.c:3020-3083`)

In `allocate_and_map_msi_pirq()` (`irq.c:3020-3083`), when `type` is `MAP_PIRQ_TYPE_MSI` with `index == -1` or `MAP_PIRQ_TYPE_MULTI_MSI`, line 3036 calls `create_irq(NUMA_NO_NODE, true)`, allocating a dynamic host IRQ descriptor and vector before taking `d->event_lock`. Line 3055 calls `allocate_pirq(d, index, *pirq_p, irq, type, &msi->entry_nr)`: when the caller supplies a positive `*pirq_p` (`0 < pirq < d->nr_pirqs`), `allocate_pirq()` (`irq.c:2958-2974`) checks whether `irq` is already mapped, not whether `pirq` is already bound to a different IRQ, and returns `pirq`. Line 3064 then calls `map_domain_pirq(d, pirq, irq, type, msi)`. At `irq.c:2209-2216`, `map_domain_pirq()` sees `old_irq > 0 && (old_irq != irq)` and returns `0` instead of an error code. Back in `allocate_and_map_msi_pirq()`, `destroy_irq(irq)` at lines 3071-3080 runs only `if ( ret )`, so `ret == 0` leaves the newly created host `irq` and vector allocated without binding it to any `pirq` or `pdev->msi_list`. Domain teardown (`free_domain_pirqs()`) iterates `d->nr_pirqs` and never sees the orphaned `irq`.

- Reach: `hvm_physdev_op()` allows `PHYSDEVOP_map_pirq` in `r44`, and PV64 domains reach `do_physdev_op()` directly in both `r43` and `r44`. In `physdev_map_pirq()` (`physdev.c:111-128`), `rcu_lock_domain_by_any_id(domid)` and `xsm_map_domain_pirq(XSM_DM_PRIV, d)` allow a PV64 device-model stub domain to invoke `MAP_PIRQ_TYPE_MSI` (`index = -1`) on its HVM target `d` whenever `d` has at least one mapped PIRQ (for example an emulated PIRQ or passthrough PIRQ in `sys-net` or `sys-usb`). No physical PCI device lookup occurs before line 2215 returns `0`, because `pci_get_pdev()` runs later inside `map_domain_pirq()` (`irq.c:2248`).
- Effect: each call that hits `old_irq != irq` permanently consumes one dynamic host IRQ slot (`nr_irqs_gsi .. nr_irqs - 1`) and vector until host reboot. Repeated calls can exhaust the dynamic host IRQ/vector pool so subsequent `create_irq()` calls for other domains fail with `-ENOSPC`.
- Newer code and `r43`: `r43`, `r44`, and `dev-qubes` `119f9b8f47` all return `0` at `map_domain_pirq()`. Upstream `xen.git` `staging` fixed this on 10 Dec 2026 in commit `3b5ad9efd286` (`x86/irq: Return -EEXIST from map_domain_pirq()`), whose commit message notes that returning `-EEXIST` makes `allocate_and_map_msi_pirq()` call `destroy_irq()` instead of leaking the IRQ. Not assigned an XSA (`xsa-history.tsv`).
- Earlier reports: none in `/srv/qubes-lab/tracker` or earlier lane records.
- Why `needs-lab` and what to observe: verify on a disposable Qubes 4.3 (`r43`) or 4.4 (`r44`) test host whether a stub domain (without needing passthrough on the stub domain itself, or for an HVM target with/without passthrough PIRQs) has at least one already-mapped `pirq` on `d` and can invoke `PHYSDEVOP_map_pirq` repeatedly until `create_irq()` returns `-ENOSPC` and subsequent MSI allocation in another domain fails, and confirm backporting `3b5ad9efd286` reclaims the IRQ via `destroy_irq()`.

### X44-0011-03: `physdev_unmap_pirq()` / `physdev_map_pirq()` MSI-X list updates vs RCU readers (`xen/arch/x86/physdev.c:126,161`)

`physdev_unmap_pirq()` calls `unmap_domain_pirq()` -> `msi_free_irq()`, which unlinks `entry->list` with plain `list_del()` and frees `entry` via `xfree()` without waiting for RCU readers in `xen/arch/x86/hvm/vmsi.c` (`msixtbl_addr_to_desc()`).

- Earlier reports: already covered by tracker advisory `advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (and upstream mail from `EXP-U39`), which documents the unsynchronised `pdev->msi_list` unlink/free against `msixtbl_addr_to_desc()`.
- Why `duplicate`: same root cause and subsystem as tracker advisory 85.

### X44-0011-04: `PHYSDEVOP_restore_msi` and `PHYSDEVOP_restore_msi_ext` lock and device lookup before `XSM_PRIV` (`xen/arch/x86/physdev.c:569-589`)

`do_physdev_op()` handles `PHYSDEVOP_restore_msi` (`562-575`) and `PHYSDEVOP_restore_msi_ext` (`577-590`) by taking `pcidevs_lock()`, calling `pci_get_pdev(NULL, ...)`, and Returning `-ENODEV` when `pdev == NULL`; only when `pdev != NULL` does `pci_restore_msi_state(pdev)` (`xen/arch/x86/msi.c:1344-1348`) run `xsm_resource_setup_pci(XSM_PRIV, ...)` and return `-EPERM`. Compare `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:91-97`), which checks `xsm_resource_setup_pci(XSM_PRIV, sbdf.sbdf)` before `pcidevs_lock()` and `pci_get_pdev()`.

- Reach: `hvm_physdev_op()` rejects both commands with `-ENOSYS` for HVM and PVH domains (`xen/arch/x86/hvm/hypercall.c:96-97`), so ordinary AppVMs and HVM qubes cannot reach this code. Only a PV64 stub domain reaches `do_physdev_op()` directly.
- Effect: a PV64 stub domain can distinguish populated host PCI SBDFs (`-EPERM`) from absent ones (`-ENODEV`) and briefly acquire `pcidevs_lock()` for a single list lookup, with no state modification.
- Newer code and `r43`: unchanged in `r43`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`.
- Why `code-note`: ordering inconsistency reachable only from a PV64 stub domain, exposing only host PCI SBDF presence with no cross-domain memory access or state corruption.

---

## XF44-0013 (`xen/arch/x86/x86_64/domain.c`, `entry-fred.S`)

### X44-0013-01: `compat_vcpu_op()` remote secondary time-area update without pausing target vCPU (`xen/arch/x86/x86_64/domain.c:109-111`)

In `r44`, `compat_vcpu_op(VCPUOP_register_vcpu_time_memory_area)` writes `v->arch.time_info_guest` and calls `force_update_vcpu_system_time(v)` without pausing `v` when `v != current`, racing with `v->arch.time_guest_area` teardown.

- Newer code and `r43`: this is XSA-552 (`QSB-131`, published 15 Dec 2026; upstream `stable-4.22` commits `a00279bc19` and `59e7e39179`, `staging` `0f55dac2b9` and `63ff34b475`). `r43` already carries `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`. The absence of XSA-552 from `qubes-vmm-xen` `main` (`4.22.0-1`, unreleased R4.4 branch) is already tracked in `EXP-U67-N01`.
- Why `duplicate`: duplicate of XSA-552 (QSB-131) and tracker note `EXP-U67-N01`.

### X44-0013-02: `eretu_exit_to_guest()` omits `EFLAGS.IF` enforcement after PV64 `SYSENTER` (`xen/arch/x86/x86_64/entry-fred.S:35-54`)

Under FRED (`fred=1` on Intel; AMD Long Mode raises `#UD` on `SYSENTER`), `entry_from_pv()` (`xen/arch/x86/traps.c:2458`) clears `X86_EFLAGS_IF` on `SYSENTER`, `restore_all_guest` (`entry.S:184`) jumps to `eretu_exit_to_guest`, and `eretu` returns to Ring-3 PV64 guest code with hardware `RFLAGS.IF == 0`.

- Earlier reports: already found, verified on emulated FRED (`wildcat_lake` Bochs), and documented in `EXP-U71-F01` (`/srv/qubes-lab/runs/completion-20261212/EXP-U71/SUMMARY.md`).
- Why `duplicate`: duplicate of `EXP-U71-F01`.

### X44-0013-03: FRED PV entry/exit stubs omit `SPEC_CTRL`, `VERW`, and XPTI transitions (`xen/arch/x86/x86_64/entry-fred.S:13-71`)

`entry_FRED_R3`, `eretu_exit_to_guest`, and `entry_FRED_R0` omit the `SPEC_CTRL_ENTRY_FROM_PV`, `SPEC_CTRL_EXIT_TO_PV`, `VERW`, and XPTI CR3 sequences present on the IDT paths.

- Earlier reports: already reported and documented in `EXP-U71-F02` and tracker proof `proofs/xen__x86-fred-pv-ibpb-entry/README.md` (not present in `r43`, which predates FRED support).
- Why `duplicate`: duplicate of `EXP-U71-F02`.

---

## XF44-0014 (`xen/arch/x86/x86_64/entry.S`)

### X44-0014-01: `restore_all_guest` `ALTERNATIVE` jump to `eretu_exit_to_guest` skips `EFLAGS.IF` enforcement (`xen/arch/x86/x86_64/entry.S:184`)

Caller side in `entry.S:184` of the same FRED `SYSENTER` `RFLAGS.IF=0` return path as `X44-0013-02`.

- Earlier reports: covered by `EXP-U71-F01`.
- Why `duplicate`: duplicate of `EXP-U71-F01`.

### X44-0014-02: `restore_all_guest` `ALTERNATIVE` jump to `eretu_exit_to_guest` skips PV `SPEC_CTRL`, `VERW`, and XPTI (`xen/arch/x86/x86_64/entry.S:184`)

Caller side in `entry.S:184` of the same FRED PV mitigation bypass as `X44-0013-03`.

- Earlier reports: covered by `EXP-U71-F02` (`proofs/xen__x86-fred-pv-ibpb-entry`).
- Why `duplicate`: duplicate of `EXP-U71-F02`.

### X44-0014-03: XPTI L4 root page-table copy in `restore_all_guest` reads `VCPU_cr3` via PV directmap (`xen/arch/x86/x86_64/entry.S:191-215`)

`restore_all_guest` converts `VCPU_cr3(%rbx)` to a directmap pointer and copies L4 entries during XPTI exit to a 64-bit PV guest, which fails when host physical RAM extends past the 5 TiB PV directmap limit.

- Newer code and Qubes status: this is XSA-516 (`CVE-2026-79609`, fixed upstream by `288fb615858e`, `x86/pv: map each vCPU's root page table in its per-domain area`). On the official Qubes XSA tracker (`qubes-xsa.html`), Qubes OS explicitly marks XSA-516 as *not affected* ("No, the security of Qubes OS is not affected by XSA-516").
- Why `duplicate`: duplicate of published XSA-516.

### X44-0014-04: `create_bounce_frame` reads 64-bit `UREGS_ss` including upper FRED `ssx` bits (`xen/arch/x86/x86_64/entry.S:573`)

`create_bounce_frame` loads `movq UREGS_ss+8(%rsp), %rax` and pushes `%rax` onto the PV64 guest exception frame; under FRED, bits 63:16 of `regs->ssx` hold FRED event metadata rather than zero.

- Earlier reports: already documented and observed on Bochs in `EXP-U71-N02` (`/srv/qubes-lab/runs/completion-20261212/EXP-U71/notes/note-fred-bounce-ss.md`), affecting only the PV guest's own bounce stack slot.
- Why `duplicate`: duplicate of `EXP-U71-N02`.

---

## XF44-0016 (`xen/common/domain.c` part 1)

### X44-0016-01: `rcu_lock_remote_domain_by_id()` returns `-ESRCH` before caller XSM check (`xen/common/domain.c:1278-1290`)

`rcu_lock_remote_domain_by_id()` returns `-EPERM` when `d == current->domain` (`1286`) and `-ESRCH` when `domid_to_domain(dom)` is `NULL` (`1283`), before callers such as `dm_op()` (`xen/arch/x86/hvm/dm.c:355,363`) and `XENMEM_acquire_resource` (`xen/common/memory.c:1433,1437`) run their `XSM_DM_PRIV` check.

- Reach: any HVM, PVH, or PV64 guest can call `__HYPERVISOR_dm_op` or `__HYPERVISOR_memory_op(XENMEM_acquire_resource)` with an arbitrary `domid_t`.
- Effect: return-code distinction (`-ESRCH` vs `-EINVAL`/`-EPERM`) lets an unprivileged guest learn which numeric `domid`s currently exist (and, via `dm_op()`'s `!is_hvm_domain(d)` check at `dm.c:360`, whether a live `domid` is HVM/PVH or PV). No domain state or memory is exposed or modified.
- Newer code and `r43`: unchanged in `r43`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`.
- Why `code-note`: minor domain-ID existence leak via error-code ordering, with no memory disclosure, state change, or denial of service.

### X44-0016-02: `rcu_lock_live_remote_domain_by_id()` checks `d->is_dying` before caller XSM check (`xen/common/domain.c:1292-1305`)

`rcu_lock_live_remote_domain_by_id()` wraps `rcu_lock_remote_domain_by_id()` and returns `-EBUSY` (`r43` / `mem_access` path) or `-EINVAL` (`domain.c:1301`: `if ( (*d)->is_dying ) { rcu_unlock_domain(*d); return -EINVAL; }`) before callers such as `mem_access_memop()` (`xen/common/mem_access.c:42,46`) invoke `xsm_mem_access(XSM_DM_PRIV, d)`.

- Reach: `hvm_memory_op()` forwards `XENMEM_access_op` to `do_memory_op()` -> `mem_access_memop()`, so HVM, PVH, and PV64 domains reach `rcu_lock_live_remote_domain_by_id()`.
- Effect: an unprivileged guest polling `XENMEM_access_op` during another domain's teardown can observe `-EINVAL` instead of `-EPERM` while `d->is_dying` is set. No state is modified and the RCU lock is released immediately on line 1300.
- Newer code and `r43`: unchanged in `r43`, `dev-qubes`, and `staging`.
- Why `code-note`: minor error-code ordering leak of a foreign `domid`'s `is_dying` transition, with no cross-domain data access or availability effect.

---

## XF44-0017 (`xen/common/domain.c` part 2)

### X44-0017-01: `map_guest_area()` remote vCPU area replacement and unlocked `force_update_vcpu_system_time(v)` (`xen/common/domain.c:1848-1958`)

 Native counterpart in `map_guest_area()` (`domain.c:1944`) of the remote vCPU physical guest-area registration race fixed by XSA-552 (`QSB-131`; `stable-4.22` commits `a00279bc19` and `59e7e39179`). Patched in `r43` (`0513`/`0514`); tracked for `r44` under `EXP-U67-N01`.

- Why `duplicate`: duplicate of XSA-552 (QSB-131) and tracker note `EXP-U67-N01`.

### X44-0017-02: `VCPUOP_set_singleshot_timer` passes unbounded `set.timeout_abs_ns` to `set_timer()` (`xen/common/domain.c:2253-2277`)

`common_vcpu_op(VCPUOP_set_singleshot_timer)` checks `set.timeout_abs_ns < NOW()` (`2262`) without an upper bound and calls `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`2275`), reaching `reprogram_timer()` -> `stime2tsc()` -> `scale_delta()`, where `delta <<= sys_to_tsc.shift` wraps on far-future timestamps.

- Earlier reports: already verified, reported upstream on 16 Dec 2026, and published in `proofs/xenproject__xen__stime2tsc-overflow/README.md` (`EXP-U19-02`).
- Why `duplicate`: duplicate of `EXP-U19-02`.

---

## XF44-0018 (`xen/common/domctl.c`)

### X44-0018-01: Pre-XSM checks in lockless `do_domctl()` sub-ops (`xen/common/domctl.c:340-552`)

`__HYPERVISOR_domctl` is wired in both `pv64` and `hvm64`/`hvm32` hypercall tables (`xen/include/hypercall-defs.c:236`, where `do_domctl` sits in `pv64` and `-` in `hvm`, so PV64 stub domains reach `do_domctl()`, whereas HVM/PVH guests get `-ENOSYS`). Before the main `xsm_domctl(XSM_PRIV, d, op)` call at line 550, the preliminary `switch ( op->cmd )` (`345-539`, introduced largely by XSA-492 to avoid taking `domctl_lock` on unprivileged calls) resolves `d = rcu_lock_domain_by_id(op->domain)` (`358`) and performs early sub-op checks on `XEN_DOMCTL_iomem_permission`, `memory_mapping`, `ioport_mapping`, `pin_mem_cacheattr`, `set_ext_vcpucontext`, `set_target`, `vm_event_op` (`XEN_VM_EVENT_GET_VERSION`), `iommu_do_domctl`, and `arch_do_domctl` (`bind_pt_irq`, `ioport_permission`, `irq_permission`, `gsi_permission`).

- Reach: PV64 stub domains (not HVM or PVH AppVMs, for which `__HYPERVISOR_domctl` is not in `call_handlers_hvm64`/`hvm32`). Every sub-op in the pre-switch either enforces its own `XSM_DM_PRIV`/`XSM_PRIV` check before mutating state (`409`, `449`, `508`, `arch/x86/domctl.c:237,269,309,683`) or only returns `XEN_VM_EVENT_INTERFACE_VERSION` (`362`, when `CONFIG_VM_EVENT=y`; `# CONFIG_VM_EVENT is not set` in Qubes `xen/.config`).
- Effect: error-code variations (`-ESRCH`, `-EINVAL`, `-EOPNOTSUPP`, `-EPERM`) let a PV64 stub domain infer foreign `domid` existence, PV vs HVM type, IOMMU presence, `paging_max_paddr_bits(d)`, and whether a GSI maps to a valid `irq`. No state is changed without passing the sub-op's own XSM hook.
- Newer code and `r43`: present in `r43`, `r44`, `dev-qubes`, and `staging`.
- Why `code-note`: pre-authorization return-code metadata leak reachable only from PV64 stub domains, with no unauthorized state change or memory disclosure.

### X44-0018-02: `XEN_DOMCTL_memory_mapping` omits an upper-bound check on `first_gfn` (`xen/common/domctl.c:427-488`)

`XEN_DOMCTL_memory_mapping` bounds `mfn_end` against `paging_max_paddr_bits(d)` (`442`) and checks `gfn + nr_mfns - 1 < gfn` (`439`), without bounding `gfn + nr_mfns - 1` against `paging_max_paddr_bits(d)`, then calls `map_mmio_regions(d, _gfn(gfn), nr_mfns, _mfn(mfn))` (`479`) -> `set_mmio_p2m_entry()` -> `p2m_pt_set_entry()`. On AMD NPT without XSA-538, `p2m_pt_set_entry()` truncates high GFN bits when walking the 4-level NPT table.

- Newer code and `r43`: XSA-538 (`QSB-130`, `CVE-2026-119787`, published 15 Dec 2026) fixes this at the sink in `p2m_pt_set_entry()` (`staging` `366ad1900b`, `stable-4.22` `55c8f43cef`), guarding every caller including `map_mmio_regions()`. `r43` carries `0512-xsa538.patch`; the missing patch on the unreleased `r44` branch was already audited and live-tested in `EXP-U68`. (Moreover, under Qubes defaults a stub domain's `currd->iomem_caps` is empty, so `iomem_access_permitted(currd, mfn, mfn_end)` at line 457 rejects `XEN_DOMCTL_memory_mapping` from a stub domain.)
- Why `duplicate`: duplicate of XSA-538 (QSB-130) and tracker record `EXP-U68`.

---

## XF44-0019 (`xen/common/multicall.c`)

### X44-0019-01: `do_multicall()` omits `hypercall_cancel_continuation()` if `__copy_field_to_guest()` fails (`xen/common/multicall.c:93-108`)

In `do_multicall()`, when a sub-call preempts (`curr->hcall_preempted == true`), lines 93-95 run `else if ( unlikely(__copy_field_to_guest(call_list, &mcs->call, result)) ) rc = -EFAULT;` before the `else if ( curr->hcall_preempted )` branch at lines 96-108. Unlike line 106 (which calls `hypercall_cancel_continuation(curr)` when copying the full continuation entry fails), line 95 leaves `curr->hcall_preempted == true`. When `do_multicall()` then returns `-EFAULT` (line 118), `_pv_hypercall()` / `hvm_hypercall()` sees `curr->hcall_preempted == true`, rewinds the guest instruction pointer by 2/3 bytes without writing `-EFAULT` to `rax`, and re-enters the hypercall instruction with `rax` holding whatever value `hypercall_create_continuation()` wrote (or the guest's old register on a multicall sub-call, where `hypercall_create_continuation()` wrote `mcs->call.args[]` without touching `regs->rax`, re-running `__HYPERVISOR_multicall` or returning `-ENOSYS`).

- Reach: any PV64, PVH, or HVM guest (for example by mapping `call_list` read-only in its own page tables or changing the mapping from another vCPU of the same domain between `__copy_from_guest` at line 59 and `__copy_field_to_guest` at line 93).
- Effect: strictly confined to the calling guest vCPU's own register/retry state; `mcs->flags` is cleared to `0` at line 117 before returning, and no hypervisor invariant or other domain is affected.
- Newer code and `r43`: present in `r43`, `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`.
- Why `code-note`: real cleanup omission on an error path whose effect stays entirely inside the calling guest vCPU.

### X44-0019-02: `do_multicall()` passes 64-bit `nr_calls - i` with 32-bit `"hi"` continuation format (`xen/common/multicall.c:123-124`)

`do_multicall()` takes `unsigned long nr_calls` (changed in `d2bbb0d455`) and passes `nr_calls - i` to `hypercall_create_continuation(__HYPERVISOR_multicall, "hi", call_list, nr_calls - i)`, where `'i'` reads `va_arg(args, unsigned int)` (`xen/arch/x86/hypercall.c:16`), truncating `nr_calls - i` modulo `2^32` on preemption.

- Earlier reports: already recorded and verified in `EXP-U56-N04` (`/srv/qubes-lab/runs/completion-20261212/EXP-U56-ver/SUMMARY.md`).
- Why `duplicate`: duplicate of `EXP-U56-N04`.

### X44-0019-03: `do_multicall()` stores 64-bit `mcs->call.result` in 32-bit `int rc` on `mc_exit` (`xen/common/multicall.c:42,88-92`)

`do_multicall()` declares `int rc = 0;` (line 42) despite returning `ret_t` (`long` in native 64-bit `multicall.c`). When a PV64 guest invokes `__HYPERVISOR_iret` inside a multicall (`pv_do_multicall_call()` returns `mc_exit` at `xen/arch/x86/pv/hypercall.c:114-115`), `do_iret()` (`xen/arch/x86/pv/iret.c:133`) returns the restored 64-bit `regs->rax` in `mcs->call.result`, line 92 assigns `rc = mcs->call.result` (truncating to 32 bits), and line 118 returns `rc` sign-extended to `long`, overwriting `_pv_hypercall()`'s `regs->rax` with `sext32(rax)`.

- Reach: PV64 domains only (`__HYPERVISOR_iret` is absent from HVM hypercall tables), so only PV64 stub domains and dom0 under Qubes defaults.
- Effect: sign-extends bit 31 into bits 63:32 of the calling PV64 guest's own `%rax` when returning via a multicalled `HYPERVISOR_iret`. No hypervisor state outside the calling vCPU's `%rax` is affected.
- Newer code and `r43`: present in `r43`, `r44`, `dev-qubes`, and `staging`.
- Why `code-note`: real 64-to-32-bit return-type truncation whose effect is confined to the calling PV64 guest's own `%rax`.

### X44-0019-04: `do_multicall()` takes `goto preempted` on `disp == mc_preempt` even when `rc == -EFAULT` (`xen/common/multicall.c:93-114`)

When `arch_do_multicall_call(mcs)` returns `mc_preempt` (which happens if the sub-call transitioned the calling vCPU out of kernel mode: `!guest_kernel_mode()` in `pv_do_multicall_call()` at `pv/hypercall.c:116` or `hvm_get_cpl(curr) != 0` in `hvm_do_multicall_call()` at `hvm/hypercall.c:217`) AND `__copy_field_to_guest(call_list, &mcs->call, result)` fails at line 93, `rc` is set to `-EFAULT` without advancing `call_list` (`guest_handle_add_offset(call_list, 1)` at line 110 is skipped), while the `for`-loop increment still runs `i++`. Line 113 then checks `if ( unlikely(disp == mc_preempt) && i < nr_calls ) goto preempted;` without checking `!rc`, creating a continuation at `(call_list, nr_calls - i)` that drops `-EFAULT` and points at the already-run entry `i - 1` with one fewer count.

- Reach: requires a sub-call other than `HYPERVISOR_iret` (which returns `mc_exit`) to transition `current` to CPL > 0 (for example `VCPUOP_initialise` on `current` isn't allowed once initialised, or an HVM sub-call changing guest CS/SS DPL if any exists) while `call_list` simultaneously faults on writeback.
- Effect: even if triggered, the continuation only affects the calling vCPU's own multicall registers (`call_list` and remaining count).
- Newer code and `r43`: present in `r43`, `r44`, `dev-qubes`, and `staging`.
- Why `code-note`: missing `!rc` guard on `if ( unlikely(disp == mc_preempt) )`, confined strictly to the calling guest's own continuation arguments.

---

## XF44-0020 (`xen/common/sched/compat.c`)

### X44-0020-01: `compat_poll()` widens 32-bit `ports` handle without 32-bit wrap or bounds check, reaching out-of-range PAE `guest_l3_table_offset()` (`xen/common/sched/compat.c:24-34`, `xen/arch/x86/include/asm/guest_pt.h:174`, `xen/arch/x86/mm/guest_walk.c:225`)

Every step of the call chain holds in `r44` and `r43`:

1. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:154,174-176`) disables the emulation read cache (`hvmemul_cache_disable(curr)`), sets `curr->hcall_compat = true` when the HVM/PVH vCPU is not in 64-bit mode, and dispatches `__HYPERVISOR_sched_op` (`SCHEDOP_poll`) through `call_handlers_hvm32()` (`xen/include/hypercall-defs.c:267`) to `compat_sched_op()` -> `compat_poll()`.
2. `compat_poll()` (`xen/common/sched/compat.c:24-34`) widens 32-bit `compat->ports.c` into 64-bit `native.ports.p` via `guest_from_compat_handle()` (`xen/include/xen/compat.h:44-46`) and calls `do_poll(&native)`.
3. `do_poll()` (`xen/common/sched/core.c:1458-1495`) caps `nr_ports <= 128` and checks `guest_handle_okay(sched_poll->ports, sched_poll->nr_ports)`, which evaluates to `true` unconditionally for HVM and PVH domains because `paging_mode_external(current->domain)` is true (`xen/arch/x86/include/asm/guest_access.h:41-43`). Line 1493 then runs `__copy_from_guest_offset(&port, sched_poll->ports, i, 1)`, computing `s_ + i * sizeof(evtchn_port_t)` in 64-bit `unsigned long` arithmetic (`xen/include/xen/guest_access.h:148-155`), and `__hvm_copy()` (`xen/arch/x86/hvm/hvm.c:3359,3401`) likewise increments 64-bit `paddr_t addr += count` across page boundaries without truncating to 32 bits. Thus `ports.c = 0xfffffffc` with `nr_ports = 2` (or unaligned `ports.c = 0xfffffffd..0xffffffff` with `nr_ports = 1`) passes `va = 0x100000000UL` to `hvm_translate_get_page()` -> `paging_gva_to_gfn()`.
4. When the HVM or PVH vCPU has 32-bit PAE paging enabled (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LMA=0`), `hap_paging_get_mode()` (`xen/arch/x86/mm/hap/hap.c:774-778`) selects `hap_paging_pae_mode`, whose `.gva_to_gfn` callback is `hap_gva_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:28-82`). Both `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4204-4206`, with `vmx_load_pdptrs()` at `1663` allowing any 32-byte-aligned `cr3 & ~(PAGE_MASK | 0x1f)`) and `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2520-2521`) preserve bits 11:5 of `v->arch.hvm.guest_cr[3]`. `hap_p2m_ga_to_gfn_3_levels()` maps `top_mfn` via `map_domain_page(top_mfn)` (which returns `mfn_to_virt(mfn_x(top_mfn))` on `NDEBUG` release builds and for all non-PV vCPUs at `xen/arch/x86/domain_page.c:71-78`) and adds `cr3 & ~(PAGE_MASK | 31)` (up to `0xfe0`) to `top_map` (`hap/guest_walk.c:78`).
5. In `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:221-226`), `hvmemul_read_cache()` returns `false` (cache disabled by `hvm_hypercall`), so line 225 reads `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]`. Because `xen/arch/x86/include/asm/guest_pt.h:90,174` defines `GUEST_L3_PAGETABLE_ENTRIES` as `4` in the `GUEST_PAGING_LEVELS == 3` block while aliasing `#define guest_l3_table_offset(a) l3_table_offset(a)` (`(((a) >> 30) & 511)` from `xen/arch/x86/include/asm/page.h:198-199`), `va = 0x100000000UL` yields `guest_l3_table_offset(va) == 4` instead of `0`. With `(cr3 & 0xfe0) == 0xfe0`, `top_map + 4 * 8` points to `mfn_to_virt(mfn_x(top_mfn)) + 0x1000`, reading 8 bytes past `top_mfn` into the adjacent directmap address.

- Reach: any unprivileged HVM or PVH guest kernel under stock Qubes OS 4.3 (`r43`) and 4.4 (`r44`) defaults (`CONFIG_HVM=y`, `CONFIG_COMPAT=y`, HAP and PAE enabled, no XSM privilege needed for `SCHEDOP_poll`).
- Effect: 8-byte out-of-bounds read past the mapped `top_mfn` page in Xen's directmap. Depending on what lies at `mfn_to_virt(mfn_x(top_mfn)) + 0x1000` in Xen's directmap (an unmapped E820/PDX hole vs an adjacent mapped RAM frame whose first 8 bytes happen to have `_PAGE_PRESENT` set and PAE PDPTE reserved bits clear, `0xfff00000000001e6UL`), the read can either fault in Xen supervisor mode or be interpreted as a PAE PDPTE whose GFN field is then looked up in the calling domain's own P2M (`map_domain_gfn(p2m, guest_l3e_get_gfn(gw->l3e), ...)` at `guest_walk.c:243`), affecting whether `do_poll()` returns `-EFAULT` vs `0`/`-EINVAL`. (As noted in `VARIANTS.md`, sibling 32-bit PAE paths reach `guest_l3_table_offset(va)` values up to `19` via `compat_memory_op` and `511` via `hvmemul_linear_to_phys`.)
- Newer code and `r43`: `r43`, `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8` all have identical `compat_poll()`, `__hvm_copy()`, and `#define guest_l3_table_offset(a) l3_table_offset(a)` definitions. Not covered by XSA-173 or XSA-176 (`xsa-history.tsv`).
- Earlier reports: none in `/srv/qubes-lab/tracker` or any lane prior to `XF44-0020` (`XF44-0020` completed at `00:19 UTC` on 21 Dec; later chunk lane `XF44-0066`, reviewing `guest_pt.h`, independently found the same `guest_l3_table_offset` macro defect at `01:28 UTC` as `X44-0066-01`).
- Why `needs-lab` and what to observe: source analysis proves the out-of-bounds read at `guest_walk.c:225`, while host-level consequences depend on physical page placement relative to directmap holes or neighbouring frames. On an isolated nested test Xen instance (with a diagnostic trace or `ASSERT(guest_l3_table_offset(va) < GUEST_L3_PAGETABLE_ENTRIES)` in `guest_walk_tables_3_levels()`, or an adjacent guest-controlled frame placed at `top_mfn + 1`), run a 32-bit PAE PVH/HVM guest with `(cr3 & 0xfe0) == 0xfe0` calling `SCHEDOP_poll` with `ports.c = 0xfffffffc, nr_ports = 2` and observe `guest_l3_table_offset(va) == 4` reading from `mfn_to_virt(top_mfn) + 0x1000` (and verify whether unmapped directmap boundary frames are obtainable by a domU allocator request); then confirm masking `guest_l3_table_offset` by `GUEST_L3_PAGETABLE_ENTRIES - 1` (and wrapping/checking 32-bit linear addresses) eliminates the out-of-bounds read.
