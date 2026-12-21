VERDICT X44-0002-01: code-note
VERDICT X44-0002-02: duplicate XSA-548 (CVE-2026-142565, fix 13bb384d4a / stable-4.22 c12ce0d13f)
VERDICT X44-0003-01: needs-lab
VERDICT X44-0003-02: needs-lab
VERDICT X44-0003-03: duplicate XSA-552 (CVE-2026-142569 / QSB-131, fix 0f55dac2b9 + 63ff34b475 / stable-4.22 59e7e39179; tracker H3-xen-boundary/publish/11327-02-vcpu-time-area-race.md and EXP-U67-N01)
VERDICT X44-0004-01: needs-lab
VERDICT X44-0005-01: needs-lab
VERDICT X44-0005-02: duplicate XSA-509 (CVE-2026-62437, fix 328a146143 / stable-4.22 cad43d95a2)
VERDICT X44-0005-03: needs-lab
VERDICT X44-0005-04: needs-lab
VERDICT X44-0005-05: confirmed-source
VERDICT X44-0007-01: confirmed-source
VERDICT X44-0008-01: code-note
VERDICT X44-0010-01: code-note

XF44-0001 (chunk X44-0001), XF44-0006 (chunk X44-0006), and XF44-0009 (chunk X44-0009) raised no leads: their FINDINGS.md files contain no `## LEAD` lines.

# XV-001B: independent source review of leads from XF44-0001 through XF44-0010

Reviewer model note: This lane started on `anthropic/claude-opus-5-5` (21 setup/tool turns) until Anthropic safeguards declined turn 22 (`stopReason=error`). Per the user's 21 Dec instruction for `XV-001B`, the refusal fallback reran the verification pass on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`), which performed all 14 lead verifications, the variant searches, the 24 clean-row spot checks, and all deliverable drafts. Because the original finder lanes `XF44-0001` through `XF44-0010` also ran on `ai-gateway/gemini/gemini-4-neon`, this pass is a fresh independent source review (reading only the finder `## LEAD` headers, not their bodies), **not** cross-family verification; any lead forwarded to lab runs, patches, or upstream reports still requires a second model family. Source review and binary disassembly only; no tests or test code were written.

Code checked:
- `r44`: `/srv/lanes/xenwave/trees/r44` (Xen `RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and its compiled objects under `XEN-WAVE-SETUP-20261219/work/build-r44/xen`.
- `r43`: `/srv/lanes/xenwave/trees/r43` (Xen `RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` patches) and `build-r43/xen`.
- Newer code on `aws`: `QubesOS/xen` `dev-qubes` `119f9b8f47` (`/srv/qubes-lab/repos/xen`), upstream `xen.git` `staging` `4d908c5ec8` (18 Dec 2026) and `stable-4.22` `59e7e39179` (`XEN-WAVE-SETUP-20261219/work/xen.git`).

Line numbers below are `r44` unless stated otherwise.

## Qubes defaults that govern reach

- Hypervisor build (`trees/r44/xen/.config`, identical to `r43`): `CONFIG_X86_64=y`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HAS_PCI=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`. Off: `CONFIG_PV32`, `CONFIG_SHADOW_PAGING`, `CONFIG_XSM`, `CONFIG_DEBUG`, `CONFIG_MEM_SHARING`, `CONFIG_MEM_PAGING`, `CONFIG_ARGO`, `CONFIG_LIVEPATCH`.
- Domain types: ordinary AppVMs are PVH (`is_hvm_domain(d) == true`). HVM qubes (including PCI driver domains `sys-net` and `sys-usb`) run with a PV64 Linux device-model stub domain whose `max_vcpus` is `1` (`tools/libs/light/libxl_dm.c:2085`). Qubes supports non-default `virt_mode=pv` qubes (which can have `>= 2` vCPUs) and allows assigning `> 32` vCPUs to HVM/PVH qubes on hosts with enough cores (`HVM_MAX_VCPUS = 128`).
- XSM dummy policy (`xen/include/xsm/dummy.h:78-105`): `XSM_PRIV` allows only control domains (`dom0`); `XSM_DM_PRIV` allows `src->target == target` (a stub domain acting on its HVM target) and `dom0`.
- Hypercall table (`xen/include/hypercall-defs.c:244,245,260,278`): `domctl`, `memory_op`, `multicall`, and `vcpu_op` are all exposed to PV64, HVM64, and HVM32 domains.
- PCI passthrough permissions (`tools/libs/light/libxl_pci.c:1352,1362,1405,2099,2107`): on attach, `libxl` grants `xc_domain_ioport_permission(..., 1)`, `xc_domain_iomem_permission(..., 1)`, and `xc_domain_irq_permission(..., 1)` to both the HVM target and its stub domain; on detach, `libxl` revokes `ioport_permission(..., 0)` and `iomem_permission(..., 0)` and relies on QEMU in the stub domain to unmap port and MMIO mappings.

---

## X44-0002-01 (`xen/arch/x86/domain.c:1091`)

`VERDICT X44-0002-01: code-note`

- **Reach**: `arch_domain_soft_reset()` (`xen/arch/x86/domain.c:1003-1103`) is called only by `domain_soft_reset()` (`xen/common/domain.c:1805`) from `XEN_DOMCTL_soft_reset` / `XEN_DOMCTL_soft_reset_cont` (`xen/common/domctl.c:730-753`), gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`). Only dom0 invokes it, under `domctl_lock`, and `domain_soft_reset()` rejects any domain whose vCPUs are not all paused for shutdown (`xen/common/domain.c:1781-1788`).
- **Defect**: Two real code defects exist here:
  1. **Lock-order inversion**: `get_gfn_query(d, gfn_x(gfn), &p2mt)` (`domain.c:1052`) acquires host `p2m_lock` (`mm_write_lock`). While still holding `p2m_lock` until `put_gfn()` at line 1095, line 1091 calls `unmap_guest_area(v, &v->arch.time_guest_area)`, which acquires `domain_lock(d)` (`xen/common/domain.c:1974`). Elsewhere, `hvm_vcpu_reset_state()` (`xen/arch/x86/hvm/hvm.c:3966` -> `paging_update_paging_modes` at `4030`) and `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1637` -> `arch_set_info_hvm_guest` -> `paging_update_paging_modes` at `xen/arch/x86/hvm/domain.c:317`) acquire `domain_lock(d)` before `hap_update_paging_modes()` -> `get_gfn()` (`xen/arch/x86/mm/hap/hap.c:790`, taking `p2m_lock`). However, a runtime ABBA deadlock does not arise because `domain_soft_reset()` holds `domctl_lock` and requires every vCPU of `d` to be paused for shutdown (stopping `hvm_vcpu_reset_state` and `VCPUOP_initialise`), and no off-domain path outside `domctl_lock` acquires `p2m_lock` inside `domain_lock(d)` (`vlapic_accept_irq` NMI only touches `pause_flags`, and `hvm_s3_suspend` only resets HVM vCPUs without taking `p2m_lock`). `_check_lock_level()` in `mm-locks.h` does not track `domain_lock`.
  2. **Skipped time-area teardown**: When `d->shared_info` is not mapped in the p2m (`gfn_eq(gfn, INVALID_GFN)` at line 1049 — e.g., an HVM guest that registered a time area without mapping `shared_info` or removed it via `XENMEM_remove_from_physmap`), the function jumps straight to `exit_put_page` (`return 0` in `staging`), skipping the loop at lines 1088-1092 that clears `v->arch.time_info_guest` and unmaps `v->arch.time_guest_area`.
- **Effect**: Stale `time_info_guest` and `time_guest_area` remain across soft reset inside domain `d` (causing Xen to continue writing time updates to the pre-reset guest page/address until domain destruction, where `domain_relinquish_resources()` at `domain.c:2545` unmaps `time_guest_area`). Effect stays inside `d`, and only dom0 triggers soft reset.
- **Newer code / earlier reports**: Both defects remain in `r43` (`domain.c:1017-1064`), `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8` (even after XSA-548 `13bb384d4a` changed line 1049 to `return 0;`). No XSA or tracker entry covers these two issues.

---

## X44-0002-02 (`xen/arch/x86/domain.c:1038`)

`VERDICT X44-0002-02: duplicate XSA-548 (CVE-2026-142565, fix 13bb384d4a / stable-4.22 c12ce0d13f)`

- **Reach / Defect**: At `xen/arch/x86/domain.c:1038-1039`, `owner = page_get_owner_and_reference(page); ASSERT( owner == d );` ignores a `NULL` or mismatched return value in release builds (`CONFIG_DEBUG=n`) and unconditionally executes `put_page(page)` at line 1097. Before commit `1c07278d90`, a guest could drop the allocation reference on its `shared_info` page via `XENMEM_decrease_reservation`, leaving `page_get_owner_and_reference()` returning `NULL` and causing `put_page()` to underflow the page reference count on soft reset.
- **Newer code / earlier reports**: Published as **XSA-548 / CVE-2026-142565**, fixed upstream in `staging` `13bb384d4a` (with follow-up `1c07278d90` blocking special pages in `guest_remove_page()`), `stable-4.22` `c12ce0d13f`, and `stable-4.19` `02c59001cd`. Unpatched in both `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`), already listed in `xsa-history.tsv` and tracked in `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-detail.txt:108`.

---

## X44-0003-01 (`xen/arch/x86/domain.c:1509`)

`VERDICT X44-0003-01: needs-lab`

- **Reach**: Any 64-bit PV guest with `>= 2` vCPUs invoking `VCPUOP_initialise` on an uninitialised secondary vCPU (`common_vcpu_op` -> `arch_initialise_vcpu` -> `default_initialise_vcpu` -> `arch_set_info_guest`, `xen/common/domain.c:1991-2013,2159-2168`; `CONFIG_PV=y` in Qubes `xen/.config`). Under default Qubes settings, AppVMs are PVH, HVM qubes are HVM, and PV64 Linux stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`, so vCPU 0 already has `v->is_initialised == 1`); thus default Qubes AppVMs and 1-vCPU stub domains do not reach it. Non-default multi-vCPU PV64 qubes (`virt_mode=pv`) and all multi-vCPU PV64 guests in upstream Xen (`SUPPORT.md`: x86/PV domU Supported) reach it directly without privilege.
- **Defect**: In `arch_set_info_guest()` (`xen/arch/x86/domain.c:1504-1584`), the `old_guest_table` fast-reuse check at line 1509 omits `!v->arch.old_guest_table_partial`:
  ```c
  else if ( cr3_page == v->arch.old_guest_table )
  {
      v->arch.old_guest_table = NULL;
      put_page(cr3_page);
  }
  ```
  A multi-vCPU PV64 guest drives `v->arch.old_guest_table` into a partially demoted state (`old_guest_table_partial == true`, `PGT_partial` set, `PGT_validated` clear) across three invocations/continuations of `VCPUOP_initialise(vcpu=1, &ctxt)` (note `default_initialise_vcpu()` copies `ctxt` fresh from guest memory on every restart, and a guest can alter `ctxt.ctrlreg[3]` via a running vCPU or a PV event callback delivered on return to guest during continuation):
  1. Call 1 passes valid L4 page `L4_A` in `ctrlreg[3]` and a deep L4 page `L4_B` in `ctrlreg[1]`. `L4_A` validates (`v->arch.guest_table = L4_A` at line 1543); `L4_B` preempts with `-ERESTART` at line 1553, so lines 1565-1569 stash `v->arch.old_guest_table = L4_A`, `v->arch.old_guest_table_partial = false`, `v->arch.guest_table = pagetable_null()`, and return `-ERESTART`.
  2. Call 2 changes `ctxt.ctrlreg[3]` to a different page `L4_C != L4_A`. Line 1517 calls `put_old_guest_table(v)` (`xen/arch/x86/mm.c:3178-3195`), which invokes `_put_page_type(L4_A, PTF_preemptible, NULL)`. `_put_page_type()` clears `PGT_validated` (`mm.c:2836`) and starts `demote_l4_table(L4_A)` (`mm.c:1961-1999`), dropping `PGT_l3_page_table` type refs from upper L4 slots **without zeroing `pl4e[i]`**. When `demote_l4_table()` preempts with `-ERESTART`, `_put_final_page_type()` sets `PGT_partial` (`mm.c:2779`), and `put_old_guest_table()` sets `v->arch.old_guest_table_partial = true` (`mm.c:3193`) while keeping `v->arch.old_guest_table = L4_A`.
  3. Call 3 flips `ctxt.ctrlreg[3]` back to `L4_A` (with `ctrlreg[1] = 0`). Line 1509 matches `cr3_page == v->arch.old_guest_table` without checking `old_guest_table_partial`, clears `v->arch.old_guest_table = NULL`, drops the transient ref, installs `v->arch.guest_table = pagetable_from_page(L4_A)` (`domain.c:1543`), sets `v->is_initialised = 1` (`1608`), and loads `L4_A` into hardware CR3 via `update_cr3(v)` (`1613`).
- **Effect**: Two severe hypervisor consequences:
  1. **Host crash (`BUG_ON`)**: The first subsequent `put_page_type` on `v->arch.guest_table` (e.g., `MMUEXT_NEW_BASEPTR` -> `new_guest_cr3()` or `vcpu_destroy_pagetables()`) calls `_put_page_type(L4_A, PTF_preemptible, NULL)` without `PTF_partial_set`, hitting `BUG_ON((x & PGT_partial) || !((x & PGT_validated) || ...))` at `xen/arch/x86/mm.c:2814` and panicking Xen.
  2. **Arbitrary host physical memory access**: Because `demote_l4_table()` leaves the raw hardware L4 entries in `L4_A` intact above `nr_validated_ptes` while releasing the `PGT_l3_page_table` type counts of those L3 pages, the guest can re-type an already-demoted L3 page as `PGT_writable_page`, write arbitrary L3/L2/L1 PTEs pointing to arbitrary host MFNs, and traverse them with vCPU 1's active hardware CR3 (`L4_A`).
- **Newer code / earlier reports**: Identical in `r43` (`domain.c:1414`), `r44` (`domain.c:1509`), `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8` (`domain.c:1529`). No XSA, tracker entry, or earlier lane covers it.
- **What a lab test should observe**: On a 2-vCPU PV64 guest executing the 3-step `VCPUOP_initialise(vcpu=1)` preemption sequence (`ctrlreg[3]=L4_A, ctrlreg[1]=L4_B` -> preempt -> `ctrlreg[3]=L4_C` -> preempt inside `demote_l4_table(L4_A)` -> `ctrlreg[3]=L4_A, ctrlreg[1]=0`), `VCPUOP_initialise` returns `0` with `L4_A` installed in `v->arch.guest_table` while `PGT_partial` is set; subsequently switching CR3 on vCPU 1 (or destroying the domain while not yet dying-exempt) triggers `Xen BUG at arch/x86/mm.c:2814`, or remapping a demoted L3 slot as writable while vCPU 1 runs on `L4_A` succeeds and translates guest accesses through guest-written PTEs.

---

## X44-0003-02 (`xen/arch/x86/domain.c:1543`)

`VERDICT X44-0003-02: needs-lab`

- **Reach**: Same as `X44-0003-01`: any 64-bit PV guest with `>= 2` vCPUs calling `VCPUOP_initialise` on an uninitialised secondary vCPU (not default Qubes PVH/HVM AppVMs or 1-vCPU stub domains; reachable by multi-vCPU `virt_mode=pv` qubes and upstream multi-vCPU PV64 domUs, plus dom0 `XEN_DOMCTL_setvcpucontext`).
- **Defect**: At `xen/arch/x86/domain.c:1543`, `v->arch.guest_table = pagetable_from_page(cr3_page);` stores the newly validated kernel L4 page (holding 1 general ref + 1 `PGT_l4_page_table | PGT_validated` type ref). If `c.nat->ctrlreg[1]` is non-zero and fails with a non-preemption error — either `!cr3_page` (`-EINVAL` at line 1550) or `get_page_type_preemptible(cr3_page, PGT_root_page_table)` returning an error other than `-EINTR`/`-ERESTART` (`default:` at line 1571) — `v->arch.guest_table` is neither saved into `v->arch.old_guest_table` nor released. Lines 1594-1599 drop only the failed `ctrlreg[1]` page, call `pv_destroy_gdt(v)`, and return `rc`, leaving `v->is_initialised == 0` with `v->arch.guest_table` still populated. On the next `VCPUOP_initialise(vcpu=1, ...)` call (`v->is_initialised` is still `0`), line 1543 overwrites `v->arch.guest_table` without releasing the previous page's general ref or `PGT_l4_page_table` type ref.
- **Effect**: Repeating failed `VCPUOP_initialise` calls with distinct valid L4 pages in `ctrlreg[3]` and an invalid MFN in `ctrlreg[1]` permanently leaks 1 general ref and 1 `PGT_l4_page_table` type ref per call. On `domain_kill()`, `vcpu_destroy_pagetables(v)` drops only the last `v->arch.guest_table`, and `relinquish_memory()` (`domain.c:2361-2425`) devalidates `PGT_l4_page_table` children without dropping the leaked general ref (`count_info` remains `>= 1`), pinning both the leaked host RAM pages and the zombie `struct domain` forever until host reboot.
- **Newer code / earlier reports**: Identical in `r43` (`domain.c:1447`), `r44` (`domain.c:1543`), `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8` (`domain.c:1563`). No XSA, tracker entry, or earlier lane covers it.
- **What a lab test should observe**: A 2-vCPU PV64 guest calls `VCPUOP_initialise(1, ctxt)` `N` times (`N >= 2`) with distinct valid L4 pages in `ctrlreg[3]` and an invalid `ctrlreg[1]` (expecting `-EINVAL` each time); after `xl destroy`, the domain persists as a zombie (`dying` with `tot_pages >= N-1` in `xl debug-keys q` / `xl list`) and those pages never return to the free heap.

---

## X44-0003-03 (`xen/arch/x86/domain.c:1705`)

`VERDICT X44-0003-03: duplicate XSA-552 (CVE-2026-142569 / QSB-131, fix 0f55dac2b9 + 63ff34b475 / stable-4.22 59e7e39179; tracker H3-xen-boundary/publish/11327-02-vcpu-time-area-race.md and EXP-U67-N01)`

- **Reach / Defect**: At `xen/arch/x86/domain.c:1703-1705`, `VCPUOP_register_vcpu_time_memory_area` calls `force_update_vcpu_system_time(v)` on a remote vCPU `v != current` without pausing `v` or synchronizing against concurrent `map_guest_area()` / `unmap_guest_area()` on `v->arch.time_guest_area`, allowing a stale write through `time_guest_area.map` after the page has been unmapped and released.
- **Newer code / earlier reports**: Published as **XSA-552 / CVE-2026-142569** (**QSB-131**). Fixed upstream in `staging` (`0f55dac2b9`, `63ff34b475`) and `stable-4.22` (`a00279bc19`, `59e7e39179`), already patched in `r43` (`0513-xsa552-4.19-1.patch`, `0514-xsa552-4.19-2.patch`), and previously recorded in tracker `H3-xen-boundary/publish/11327-02-vcpu-time-area-race.md` and `EXP-U67/SUMMARY.md` (`EXP-U67-N01`, noting `r44` `4.22.0-1` does not yet carry XSA-552).

---

## X44-0004-01 (`xen/arch/x86/domain.c:2646`)

`VERDICT X44-0004-01: needs-lab`

- **Reach**: Any unprivileged HVM or PVH domain (or PV64 domain using `EVTCHNOP_bind_vcpu`/`EVTCHNOP_bind_ipi` + `EVTCHNOP_send`) configured with `max_vcpus >= 33` (`vcpu_id >= XEN_LEGACY_MAX_VCPUS == 32`). Ordinary Qubes AppVMs default to 2 vCPUs, so this requires a non-default `> 32`-vCPU guest configuration (allowed by Xen up to `HVM_MAX_VCPUS = 128`).
- **Defect**: `xen/common/domain.c:137` declares a single global mutable `vcpu_info_t dummy_vcpu_info;` shared by every domain on the host. `vcpu_info_reset()` (`xen/common/domain.c:314-322`) sets `v->vcpu_info_area.map = &dummy_vcpu_info` for every vCPU with `vcpu_id >= 32` until the domain calls `VCPUOP_register_vcpu_info` (and again on `unmap_guest_area`). `vcpu_mark_events_pending(v)` (`xen/arch/x86/domain.c:2644-2656`) executes `test_and_set_bit(0, (unsigned long *)&vcpu_info(v, evtchn_upcall_pending))` without checking `v->vcpu_info_area.map == &dummy_vcpu_info`. When Domain A binds/sends an event to its vCPU 32 before registering `vcpu_info_area`, bit 0 of global `dummy_vcpu_info.evtchn_upcall_pending` is set to `1` and is **never cleared** (no guest maps `dummy_vcpu_info`). (Note: `vcpu_info_populate()` at `xen/common/domain.c:2120` zeroes the newly mapped page rather than copying `dummy_vcpu_info`, so there is no direct data disclosure via `vcpu_info_populate`.)
- **Effect**: Cross-domain interference against any other domain B with `>= 33` vCPUs while B's vCPU `>= 32` still points to `&dummy_vcpu_info`:
  1. `vcpu_mark_events_pending()` sees `already_pending == 1` and skips `hvm_assert_evtchn_irq(v)` / `vcpu_kick(v)`, permanently dropping event notifications (e.g., FIFO event interrupts on an HVM vCPU `>= 32` that did not register `vcpu_info_area`).
  2. `hvm_vcpu_has_pending_irq()` (`xen/arch/x86/hvm/irq.c:531-533`) checks `plat->irq->callback_via_type == HVMIRQ_callback_vector && vcpu_info(v, evtchn_upcall_pending)`, continuously injecting spurious `HVMIRQ_callback_vector` interrupts into Domain B's vCPU `>= 32` (preventing `hvm_hlt()` from halting and causing an interrupt storm before B registers `vcpu_info_area`), and `vlapic_reg_write()` (`xen/arch/x86/hvm/vlapic.c:844-846`) injects a spurious per-vCPU upcall vector on vLAPIC enable.
- **Newer code / earlier reports**: Identical in `r43` (`domain.c:2580`), `r44`, `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8`. No XSA, tracker entry, or earlier lane covers it.
- **What a lab test should observe**: With two HVM/PVH domains A and B each configured with `33` vCPUs, Domain A binds an IPI/event to vCPU 32 (without calling `VCPUOP_register_vcpu_info`) and fires `EVTCHNOP_send`; subsequently, Domain B's vCPU 32 (before registering `vcpu_info_area`) either receives continuous spurious `HVMIRQ_callback_vector` interrupts (with `hvm_hlt` failing to block) or loses FIFO event-channel IRQ delivery because `vcpu_mark_events_pending()` returns early on `already_pending == 1`.

---

## X44-0005-01 (`xen/arch/x86/domctl.c:255`)

`VERDICT X44-0005-01: needs-lab`

- **Reach**: Any HVM driver domain with a passthrough PCI device that exposes an I/O port BAR together with its PV64 Linux stub domain (`XSM_DM_PRIV`). On attach, `libxl_pci.c:1352` grants `xc_domain_ioport_permission(..., 1)` to both the stub domain and the target HVM domain, and QEMU in the stub domain calls `XEN_DOMCTL_ioport_mapping(add=1)`. On detach, `libxl_pci.c:2099` calls `xc_domain_ioport_permission(..., 0)` (`XEN_DOMCTL_ioport_permission(allow=0)`).
- **Defect**: Two coupled defects let an HVM domain keep direct hardware I/O port access after dom0 revokes permission:
  1. **Unchecked `g2m_portio` / unrevoked `g2m_ioport_list` (still unfixed in `staging`)**: `XEN_DOMCTL_ioport_permission(allow=0)` (`xen/arch/x86/domctl.c:255`) calls only `ioports_deny_access(d, fp, fp + np - 1)` on `d->arch.ioport_caps` and never removes or trims matching entries from `d->arch.hvm.g2m_ioport_list`. Meanwhile, `g2m_portio_read()` and `g2m_portio_write()` (`xen/arch/x86/hvm/io.c:183-249`) translate guest `addr` to host `mport` via `g2m_ioport_list` and immediately execute raw hardware `inb/w/l` and `outb/w/l` without ever checking `ioports_access_permitted(current->domain, mport, mport + size - 1)`. If a compromised (or crashed) stub domain omits `XEN_DOMCTL_ioport_mapping(add=0)` when dom0 detaches a PCI device, dom0's `XEN_DOMCTL_ioport_permission(allow=0)` leaves the mapping active in `g2m_ioport_list`.
  2. **Overlapping/subrange mismatch in `XEN_DOMCTL_ioport_mapping` (`r44`/`r43`/`stable-4.22`)**: At `xen/arch/x86/domctl.c:728-774`, add/remove matches entries strictly on `g2m_ioport->mport == fmp` without checking overlaps or `np`. Adding overlapping entries (e.g., `[mport, np]` then `[mport+1, np-1]`) causes a later compliant `add=0` for `[mport, np]` to delete only the first entry while leaving `[mport+1, np-1]` active in `g2m_ioport_list` even after `ioports_deny_access()` runs.
- **Effect**: After dom0 detaches a PCI device with an I/O port BAR and revokes `ioport_permission(allow=0)` (and potentially reassigns the device to another qube or returns it to dom0), the previous HVM guest retains live hardware `in`/`out` access to the revoked host I/O ports, breaking cross-domain / host device isolation.
- **Newer code / earlier reports**: Sub-defect (2) was fixed in upstream `staging` and `dev-qubes` `119f9b8f47` by `3845d3854d` + `fa61af950b` + `d86a8d8276` (not backported to `stable-4.22`, `r44`, or `r43`). **Sub-defect (1) remains completely unfixed in `r43`, `r44`, `stable-4.22`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`** (`io.c:183-249` still omits `ioports_access_permitted()`, and `domctl.c:255` still does not touch `g2m_ioport_list`). No XSA, tracker entry, or earlier lane covers it.
- **What a lab test should observe**: Map a host I/O port range `[mport, mport+np)` into an HVM guest via `XEN_DOMCTL_ioport_mapping(add=1)`, then revoke permission via `XEN_DOMCTL_ioport_permission(allow=0)` without calling `ioport_mapping(add=0)` (or on `r44`/`r43`, after adding an overlapping entry at `mport+1` and calling `add=0` on `mport`); confirm that guest `in`/`out` instructions to the mapped `gport` still read/write the host hardware `mport` instead of returning all-ones / being ignored.

---

## X44-0005-02 (`xen/arch/x86/domctl.c:639`)

`VERDICT X44-0005-02: duplicate XSA-509 (CVE-2026-62437, fix 328a146143 / stable-4.22 cad43d95a2)`

- **Reach / Defect**: `XEN_DOMCTL_bind_pt_irq` (`xen/arch/x86/domctl.c:616-651`, `XSM_DM_PRIV`) calls `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:220-255`), which checks neither `d->is_dying` nor teardown completion. If a stub domain invokes `XEN_DOMCTL_bind_pt_irq` while `d` is dying after `pci_release_devices()` / `arch_pci_clean_pirqs()`, `pt_irq_create_bind()` allocates `hvm_domain_irq(d)->dpci` anew (or re-binds PIRQs) after cleanup has already run, causing memory leaks and teardown races.
- **Newer code / earlier reports**: Published as **XSA-509 / CVE-2026-62437**, fixed upstream in `staging` `328a146143`, `dev-qubes` `328a146143`, `stable-4.22` `cad43d95a2`, and `stable-4.19` `439228f517`. Unpatched in both `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`), already listed in `xsa-history.tsv` and tracked in `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-detail.txt:11`.

---

## X44-0005-03 (`xen/arch/x86/domctl.c:638`)

`VERDICT X44-0005-03: needs-lab`

- **Reach**: Any compromised PV64 Linux stub domain servicing an HVM qube with PCI passthrough (e.g., `sys-net-dm`, `sys-usb-dm` under Qubes defaults). `do_domctl()` dispatches `XEN_DOMCTL_bind_pt_irq` before `xsm_domctl()` (`xen/common/domctl.c:539`), `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` permits `currd->target == d`, `libxl_pci.c:1405` grants `irq_access_permitted(currd, irq)`, and `is_iommu_enabled(d)` is true.
- **Defect**: In `arch_do_domctl()` (`xen/arch/x86/domctl.c:632-641`), `XEN_DOMCTL_bind_pt_irq` acquires `read_lock(&currd->caps_lock)` and `pcidevs_lock()` (global host PCI spinlock in `r44`/`r43`/`stable-4.22`; changed to `read_lock(&d->pci_lock)` in `staging` `d70db94288` / `dev-qubes`), then calls `pt_irq_create_bind(d, bind)` (`xen/drivers/passthrough/x86/hvm.c:220-278`) with local IRQs enabled. Inside `pt_irq_create_bind()`, lines 273-278 wait for any active DPCI softirq with a bare spin loop:
  ```c
  if ( pt_pirq_softirq_active(pirq_dpci) )
  {
      write_unlock(&d->event_lock);
      cpu_relax();
      goto restart;
  }
  ```
  It never calls `process_pending_softirqs()` and never returns `-ERESTART`. When a hardware interrupt for that passthrough PCI device arrives on the **same physical CPU** executing `XEN_DOMCTL_bind_pt_irq` (including on an already-mapped PIRQ, where `pt_irq_create_bind` accepts repeated calls), `hvm_do_IRQ_dpci()` -> `raise_softirq_for(pirq_dpci)` (`passthrough/x86/hvm.c:73-87,768-782`) sets `STATE_SCHED`, queues `pirq_dpci` onto `this_cpu(dpci_list)` on **that pCPU**, and raises `HVM_DPCI_SOFTIRQ`. Returning from the hard IRQ to Xen Ring-0 (`ret_from_intr` -> `restore_all_xen`, `xen/arch/x86/x86_64/entry.S:701-704`) does **not** run softirqs. `pt_irq_create_bind()` resumes on the same pCPU, observes `STATE_SCHED`, and spins forever because `dpci_softirq()` (`passthrough/x86/hvm.c:1072-1113`) can never execute on that pCPU while `pt_irq_create_bind()` never yields. (On Intel VT-d with Posted Interrupts, a stubdom can ensure `hvm_do_IRQ_dpci()` runs by binding an INTx PIRQ or setting MSI `gflags` to a broadcast/logical destination so `dest_vcpu_id < 0` and `posted = false`.)
- **Effect**: Permanent same-pCPU live-lock / host deadlock leading to NMI watchdog host panic. On `r44`/`r43`/`stable-4.22`, the hung pCPU also permanently holds the global `pcidevs_lock()`, freezing all host PCI operations; on `staging`/`dev-qubes` (`d70db94288`), the pCPU still deadlocks permanently while holding `currd->caps_lock` and `d->pci_lock`.
- **Newer code / earlier reports**: Unfixed in `r43`, `r44`, `stable-4.22`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8` (`passthrough/x86/hvm.c:281-286`). Commit `d70db94288` replaced `pcidevs_lock()` with `read_lock(&d->pci_lock)` in `domctl.c`, leaving the same-pCPU softirq spin deadlock intact. Not covered by any XSA or earlier tracker item (Advisory 37 covered `u.pci.device`/`intx` OOB bounds in `pt_irq_create_bind`, a separate defect).
- **What a lab test should observe**: With a passthrough PCI device actively firing interrupts routed to pCPU `P` (non-PI MSI or INTx), a stub domain pinned to pCPU `P` loops `XEN_DOMCTL_bind_pt_irq` on that PIRQ; once a hard IRQ preempts the hypercall on pCPU `P`, pCPU `P` hangs indefinitely in `pt_irq_create_bind()`, `pcidevs_lock()` (on `r44`/`r43`) stalls other PCI operations, and Xen's watchdog panics with RIP inside `pt_irq_create_bind`.

---

## X44-0005-04 (`xen/arch/x86/domctl.c:302`)

`VERDICT X44-0005-04: needs-lab`

- **Reach**: Any unprivileged guest on the host — HVM, PVH, or PV64 (`xen/include/hypercall-defs.c:278` exposes `domctl` to all guest types; `xen/common/domctl.c:538-543` dispatches `XEN_DOMCTL_gsi_permission` to `arch_do_domctl()` before `xsm_domctl()`). The caller passes any live `domid` (including its own `domid` or `0`) and `interface_version = XEN_DOMCTL_INTERFACE_VERSION`.
- **Defect**: At `xen/arch/x86/domctl.c:298-311`, `XEN_DOMCTL_gsi_permission` validates `flags` and calls `irq = gsi_2_irq(gsi)` **before** calling `xsm_irq_permission(XSM_PRIV, d, irq, flags)` at line 309. Inside `gsi_2_irq()` (`xen/arch/x86/io_apic.c:997-1014`):
  - If `gsi > highest_gsi()`, it returns `-ERANGE` immediately.
  - Otherwise it calls `mp_find_ioapic(gsi)` (`xen/arch/x86/mpparse.c:851-865`), which scans `mp_ioapic_routing[0..nr_ioapics-1]`; for any `gsi <= highest_gsi()` falling in a gap between IO-APIC `[gsi_base, gsi_end]` ranges, it logs an un-rate-limited **`printk(KERN_ERR "ERROR: Unable to locate IOAPIC for GSI %u\n", gsi)`** (not `XENLOG_G_ERR`) and returns `-EINVAL`.
  - Only when `irq > 0` does control reach `xsm_irq_permission()` -> `-EPERM`.
- **Effect**:
  1. Any unprivileged guest learns the host's `highest_gsi()` and IO-APIC GSI gaps (`-ERANGE` / `-EINVAL` vs `-EPERM`), and can probe whether any `domid` exists (`gsi = 0xffffffff` returns `-ERANGE` for live domains vs `-EPERM` from `xen/common/domctl.c:372` for non-existent domains).
  2. On multi-IO-APIC hosts whose MADT has a GSI gap below `highest_gsi()`, any unprivileged guest can emit un-rate-limited `KERN_ERR` lines to Xen's console/dmesg ring in a tight loop (host console flooding / log DoS).
- **Newer code / earlier reports**: Identical in `r43`, `r44`, `stable-4.22`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8` (`domctl.c:302`). No XSA, tracker entry, or earlier lane covers it.
- **What a lab test should observe**: From an unprivileged HVM/PVH qube calling `HYPERVISOR_domctl(XEN_DOMCTL_gsi_permission)` against its own `domid` (or `domid=0`) while sweeping `gsi`: return code transitions from `-EPERM` to `-ERANGE` at `highest_gsi() + 1` (and returns `-EINVAL` with un-rate-limited `ERROR: Unable to locate IOAPIC for GSI <n>` lines in `xl dmesg` on any host/nested-VM with a GSI gap between two IO-APICs).

---

## X44-0005-05 (`xen/arch/x86/domctl.c:696`)

`VERDICT X44-0005-05: confirmed-source`

- **Reach**: Any unprivileged HVM, PVH, or PV64 guest (`xen/include/hypercall-defs.c:278`). `do_domctl()` (`xen/common/domctl.c:370-373`) looks up `d = rcu_lock_domain_by_id(op->domain)` and explicitly masks missing domains as `-EPERM` for non-control callers (`is_control_domain(current->domain) ? -ESRCH : -EPERM`), then dispatches 7 sub-ops directly to `arch_do_domctl()` (`xen/common/domctl.c:535-543`) without calling `xsm_domctl()`.
- **Defect**: Six of those seven `arch_do_domctl()` sub-ops perform parameter checks, domain-type checks, or per-domain state lookups **before** their XSM check (only `XEN_DOMCTL_getpageframeinfo3` calls `xsm_domctl()` first at line 334):
  1. `XEN_DOMCTL_ioport_permission` (`domctl.c:242` before `xsm_ioport_permission` at `245`): invalid port range returns `-EINVAL` for any live `d` vs `-EPERM` for non-existent `domid`.
  2. `XEN_DOMCTL_irq_permission` (`domctl.c:268` before `xsm_irq_permission` at `275`): `pirq >= currd->nr_pirqs` returns `-EINVAL` for live `d` vs `-EPERM` for non-existent `domid`.
  3. `XEN_DOMCTL_gsi_permission` (`domctl.c:298-307` before `xsm_irq_permission` at `309`): invalid `flags` returns `-EINVAL` and `gsi > highest_gsi()` returns `-ERANGE` for live `d` vs `-EPERM` for non-existent `domid`.
  4. `XEN_DOMCTL_bind_pt_irq` (`domctl.c:622` before `xsm_bind_pt_irq` at `625`): `!is_hvm_domain(d)` returns `-EINVAL` for live PV domains vs `-EPERM` for HVM/PVH or non-existent domains.
  5. `XEN_DOMCTL_unbind_pt_irq` (`domctl.c:656-660` before `xsm_unbind_pt_irq` at `663`): calls `domain_pirq_to_irq(d, bind->machine_irq)` (acquiring `read_lock(&d->event_lock)` and walking the target domain's `pirq_tree`!) and returns `-EINVAL` for live PV domains before XSM runs.
  6. `XEN_DOMCTL_ioport_mapping` (`domctl.c:696-710` before `xsm_ioport_mapping` at `711`): returns `-EOPNOTSUPP` if `!is_hvm_domain(d)` (live PV domain) and `-EINVAL` if `np == 0` (live HVM/PVH domain), vs `-EPERM` for non-existent `domid`.
- **Effect**: Complete bypass of `do_domctl()`'s live-domid hiding: a single unprivileged HVM/PVH/PV64 call to `XEN_DOMCTL_ioport_mapping(domain=id, nr_ports=0)` partitions all `domid`s (`0..32751`) into non-existent (`-EPERM`), live PV (`-EOPNOTSUPP` — dom0 and stub domains), and live HVM/PVH (`-EINVAL` — AppVMs and HVM qubes). Because Qubes allocates domids sequentially without reuse (patch 1011), any untrusted qube can track live qube counts, qube starts/stops, and which qubes are HVM (having paired PV stubdoms). Additionally, `XEN_DOMCTL_unbind_pt_irq` lets any unprivileged guest contend on any other domain's `d->event_lock` before XSM rejection.
- **Why no test is needed (`confirmed-source`)**: Every step from `hypercall-defs.c:278` through `do_domctl()` (`xen/common/domctl.c:322-373,535-543`) into `arch_do_domctl()` (`xen/arch/x86/domctl.c:695-713`) is straight-line deterministic code with zero concurrency, timing, or hardware dependency; the exact error-code partition (`-EPERM` / `-EOPNOTSUPP` / `-EINVAL`) is established beyond doubt from source alone.
- **Newer code / earlier reports**: Unfixed in `r43`, `r44`, `stable-4.22`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8` (`domctl.c:240-312,620-705`). No XSA, tracker entry, or earlier lane covers it. (See `VARIANTS.md` `V-001B-01` and `V-001B-02` for parallel pre-XSM oracles in `xen/common/domctl.c`, `xen/drivers/passthrough/iommu.c`, and `xen/arch/x86/physdev.c`.)

---

## X44-0007-01 (`xen/arch/x86/hvm/hypercall.c:26`)

`VERDICT X44-0007-01: confirmed-source`

- **Reach**: Any unprivileged 64-bit HVM or PVH guest (every default Qubes AppVM and HVM qube!). `hypercall-defs.c:244` routes HVM `memory_op` to `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-38`).
- **Defect**: `hvm_memory_op()` explicitly blocks `XENMEM_machphys_mapping` (`return -ENOSYS;` at lines 28-29) because HVM/PVH domains are auto-translated and have no M2P mapping, but fails to block `XENMEM_machphys_mfn_list` (`5`). For any 64-bit HVM/PVH caller (`!current->hcall_compat`), `hvm_memory_op()` calls `do_memory_op()` (`xen/common/memory.c:1550`) -> `default: arch_memory_op()` (`xen/common/memory.c:2030`, `xen/arch/x86/mm.c:4757`) -> `default: subarch_memory_op()` (`xen/arch/x86/mm.c:4977`, `xen/arch/x86/x86_64/mm.c:937-987`). There is no `is_pv_domain()`, `is_control_domain()`, or XSM check anywhere on this path. (32-bit HVM callers go to `compat_arch_memory_op()` at `xen/arch/x86/x86_64/compat/mm.c:116-123`, which returns `-EOPNOTSUPP` under Qubes because `CONFIG_PV32` is off.)
- **Effect**: `subarch_memory_op()` walks Xen's `idle_pg_table` over `[RDWR_MPT_VIRT_START, machine_to_phys_mapping + max_page)` in 2 MiB strides and copies the raw host physical MFN bases of every 2 MiB extent backing Xen's machine-to-phys (M2P) table directly into guest memory, along with `xmml.nr_extents` (revealing `max_page` / total host RAM size and the exact host physical addresses of the M2P table to unprivileged auto-translated guests that should not learn host MFNs).
- **Why no test is needed (`confirmed-source`)**: The full call chain (`hvm_hypercall` -> `call_handlers_hvm64` -> `hvm_memory_op` -> `do_memory_op` -> `arch_memory_op` -> `subarch_memory_op`) has been read line by line with zero blocking checks, zero config guards, and zero concurrency or hardware conditions; any 64-bit HVM/PVH guest passing a valid `xen_machphys_mfn_list_t` buffer deterministically receives the host M2P MFNs.
- **Newer code / earlier reports**: Identical in `r43` (`hvm/hypercall.c:26`), `r44`, `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8`. No XSA, tracker entry, or earlier lane covers it.

---

## X44-0008-01 (`xen/arch/x86/hypercall.c:41`)

`VERDICT X44-0008-01: code-note`

- **Reach**: `hypercall_create_continuation()` is reachable from any guest via preemptible hypercalls inside `do_multicall()`, **but** auditing all callers across `xen/` confirms that only a single call site passes an `op` different from the invoking hypercall: `XEN_DOMCTL_shadow_op` at `xen/arch/x86/domctl.c:229-230`, which passes `__HYPERVISOR_paging_domctl_cont`. `XEN_DOMCTL_shadow_op` is gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`), so only **dom0** can reach this bug.
- **Defect**: Inside `if ( mcs->flags & MCSF_in_multicall )` (`xen/arch/x86/hypercall.c:41-48`), `hypercall_create_continuation()` updates `mcs->call.args[i]` but never assigns `mcs->call.op = op;` (unlike the non-multicall branch at line 53, which sets `regs->rax = op;`). When `do_multicall()` (`xen/common/multicall.c:97-105`) writes `mcs->call` back to guest memory and restarts, the subcall re-invokes `__HYPERVISOR_domctl` instead of `__HYPERVISOR_paging_domctl_cont`, calling `paging_domctl(..., resuming=0)` instead of `resuming=1`.
- **Effect**: If dom0 submits `XEN_DOMCTL_shadow_op` inside a multicall and it preempts, the continuation re-enters `paging_domctl(..., resuming=0)` while `d->arch.paging.preempt.dom` is set, returning `-EBUSY` (`xen/arch/x86/mm/paging.c:678-690`) and leaving the target domain's paging preemption state stuck. Dom0-only.
- **Newer code / earlier reports**: Identical in `r43` (`hypercall.c:41`), `r44`, `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8`. No XSA, tracker entry, or earlier lane covers it.

---

## X44-0010-01 (`xen/arch/x86/lib/copy-guest.c:50`)

`VERDICT X44-0010-01: code-note`

- **Reach**: Any PV64 guest (in Qubes: PV64 Linux stub domain, dom0, or PV qube) supplying an unmapped/faulting linear address to `copy_from_guest_pv()` / `copy_from_guest_ll()` triggers the `.fixup` handler at `xen/arch/x86/lib/copy-guest.c:49-55`.
- **Defect**: Real inline-assembly constraint defect in `copy_from_guest_ll()` (`copy-guest.c:49-61`):
  1. `xchg %%eax, %[aux]` (`50`) and `xchg %[aux], %%eax` (`53`) are 32-bit writes to `%eax`, which unconditionally zero-extend `%rax[63:32]` to zero even if `%[aux]` is a different register, yet `%rax` is not declared as an output or clobber.
  2. `[aux] "=&r" (dummy)` (`59`) does not exclude `%eax` (`a`). Inspecting the actual compiled Qubes `r44` object (`build-r44/xen/arch/x86/lib/copy-guest.o` via `objdump -dr`) proves GCC 14 allocated `%eax` for `%[aux]` in both `copy_from_guest_ll` and its inlined copy inside `copy_from_guest_pv`, emitting `87 c0: xchg %eax,%eax; 31 c0: xor %eax,%eax; f3 aa: rep stos; 87 c0: xchg %eax,%eax` — zeroing all 64 bits of `%rax` on fault.
- **Effect in shipped Qubes builds (`r44` and `r43`)**: **None.** Disassembly of `build-r44/xen/arch/x86/lib/copy-guest.o` (and `build-r43/xen/arch/x86/usercopy.o`) confirms that `copy_from_guest_ll` and `copy_from_guest_pv` are standalone non-LTO functions in `lib.a`, `%rax` is dead across the inline asm in both, and the very next instruction after `2b:` (`clac`) is `mov %ecx, %eax; [pop %rbx;] jmp __x86_return_thunk`, overwriting `%rax` with the return value `n`. Runtime corruption could only occur under LTO or if a future change/compiler held a live value in `%rax` across the inline asm.
- **Newer code / earlier reports**: Identical in `r43` (`xen/arch/x86/usercopy.c:50`), `r44`, `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, and `staging` `4d908c5ec8`. No XSA, tracker entry, or earlier lane covers it. (See `VARIANTS.md` `V-001B-05` for the compiled `copy_from_unsafe_ll` copy.)
