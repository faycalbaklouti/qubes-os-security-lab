VERDICT X44-0058-01: duplicate XV-003 X44-0021-01 (xen/common/sched/core.c:1429 / vmx.c:121, opt-in iommu=intpost)
VERDICT X44-0058-02: code-note
VERDICT X44-0059-01: needs-lab
VERDICT X44-0060-01: needs-lab
VERDICT X44-0060-02: code-note
VERDICT X44-0061-01: duplicate X44-0060-01 (vmx.c:4562 caller of get_instruction_length)
VERDICT X44-0061-02: code-note
VERDICT X44-0062-01: code-note
VERDICT X44-0062-02: code-note
VERDICT X44-0062-03: code-note
VERDICT X44-0062-04: code-note
VERDICT X44-0062-05: code-note
VERDICT X44-0062-06: code-note
VERDICT X44-0062-07: code-note
VERDICT X44-0063-01: duplicate X44-0062-05 (nvmx_handle_vmxoff / nvmx_handle_vmptrld calling nvmx_purge_vvmcs)
VERDICT X44-0063-02: code-note
VERDICT X44-0063-03: code-note
VERDICT X44-0063-04: code-note
VERDICT X44-0063-05: code-note
VERDICT X44-0063-06: code-note
VERDICT X44-0063-07: code-note
VERDICT X44-0063-08: code-note
VERDICT X44-0063-09: code-note
VERDICT X44-0063-10: code-note
VERDICT X44-0063-11: code-note
VERDICT X44-0063-12: code-note
VERDICT X44-0063-13: code-note
VERDICT X44-0064-01: duplicate tracker advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md (Patch 0001 / H3-xen-boundary/publish/p1-0001-vpic-poll-race.md / XK-e2e2)
VERDICT X44-0064-02: needs-lab
VERDICT X44-0064-03: duplicate tracker advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md (Patch 0004)
VERDICT X44-0064-04: needs-lab
VERDICT X44-0064-05: needs-lab
VERDICT X44-0064-06: code-note
VERDICT X44-0064-07: duplicate tracker proofs/xenproject__xen__hpet-isr-race (fixed upstream in staging/dev-qubes ad987b59ba and stable-4.22 00e5a9ff05)
VERDICT X44-0065-01: code-note
VERDICT X44-0066-01: duplicate XV-002 X44-0020-01 (and V-002-01 / V-002-02)
VERDICT X44-0067-01: code-note
VERDICT X44-0067-02: code-note

# XV-007: independent source review of leads from XF44-0058 through XF44-0067

Reviewer model note: This lane started on `anthropic/claude-opus-5-5` (9 tool turns during setup and initial trace of `X44-0058-01`) until Anthropic safeguards declined turn 10 (`stopReason=error`). The refusal fallback reran the verification pass on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`), which executed all 38 lead verifications, all 106 `xenidx.py` variant searches, all 30 clean-row spot checks, ledger audits, and all deliverable drafts. Because finder lanes `XF44-0058`..`XF44-0067` also ran on `ai-gateway/gemini/gemini-4-neon`, this pass is a fresh independent same-family source review (reading only the finder `## LEAD` header lines, not their bodies), **not** cross-family verification; any lead taken to lab testing, patching, or upstream reporting still needs cross-family review.

Trees and upstream references checked:
- `r44`: `/srv/lanes/xenwave/trees/r44` (Xen `RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches).
- `r43`: `/srv/lanes/xenwave/trees/r43` (Xen `RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches).
- Newer code on `aws`: `QubesOS/xen` `dev-qubes` `119f9b8f47` (`/srv/qubes-lab/repos/xen`), upstream `xen.git` `staging` `4d908c5ec8` and `stable-4.22` `59e7e39179`.
- `xsa-history.tsv` (no entries for these 11 files) and public XSA list through XSA-552 (21 Dec 2026).

Line numbers below refer to `r44` unless stated otherwise.

## Qubes defaults that govern reach

- Build (`xen/.config`, identical in `r44` and `r43`): `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_ALTP2M=y` (default `y` in `xen/arch/x86/hvm/Kconfig:66`), `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set` (`ASSERT()` compiled out; `BUG()`/`BUG_ON()` active).
- Guests: standard AppVMs are PVH (HAP, `emulation_flags == X86_EMU_LAPIC`, no vPIC/vIOAPIC/vPIT/vHPET/vRTC). HVM qubes (`sys-net`, `sys-usb`, standalone HVMs) have full emulated legacy devices and a 1-vCPU PV64 Linux stub domain (`src->target == d`, permitted `XSM_DM_PRIV` and `XSM_TARGET` hypercalls under dummy XSM `xen/include/xsm/dummy.h:93-95`).
- Non-default / opt-in features: `iommu_intpost` defaults to `false` (`xen/drivers/passthrough/x86/iommu.c:58`, not enabled on Qubes Xen cmdline); nested virtualization (`nestedhvm`) is off by default (`qubes-core-admin/templates/libvirt/xen.xml:24-27` disables `vmx`/`svm`, and `HVM_PARAM_NESTEDHVM` is deprecated/rejected `-EINVAL` at `hvm.c:4166`); `altp2m` is disabled by default (`HVM_PARAM_ALTP2M` is dom0-settable only); `opt_vpid_enabled` and `opt_unrestricted_guest_enabled` default to `true` (`vmcs.c:37,40`).
- Memory/PoD: in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:11-19`, `qubesvm.py:2472-2501`), HVM domains with `maxmem > memory` (without PCI passthrough and without `memory-hotplug`) have `<memory>` = `maxmem` and `<currentMemory>` = `memory`, causing libxl/libxc (`tools/libs/guest/xg_dom_x86.c:1369-1370`) to populate the domain with `XENMEMF_populate_on_demand` (PoD). Standard PVH AppVMs with a dom0-provided kernel use memory hotplug when supported, while HVM domains (without PCI passthrough) and PVH domains without memory-hotplug support use PoD.
- Grading convention for opt-in features: real defects gated behind non-default host/domain options (`iommu=intpost`, `nestedhvm`, `altp2m`, `vpid=0`, `unrestricted_guest=0`) are recorded as `code-note` (matching `XV-003`), noting their effect if the option is enabled.

---

## XF44-0058 (`xen/arch/x86/hvm/vmx/vmx.c:1-1475`)

### X44-0058-01 | `xen/arch/x86/hvm/vmx/vmx.c:121` | `duplicate XV-003 X44-0021-01`
- Reach: None under Qubes defaults (`iommu_intpost` defaults to `false`, `drivers/passthrough/x86/iommu.c:58`). With `iommu=intpost` on VT-d posted-interrupt hardware, an HVM domain with a passed-through PCI device (`vmx_pi_hooks_assign()`, `vmx.c:315-349`) installs `vmx_vcpu_block` in `d->arch.hvm.pi_ops.vcpu_block`.
- Defect and effect: `do_poll()` (`xen/common/sched/core.c:1468`) calls `arch_vcpu_block(v)` -> `vmx_vcpu_block()` (`vmx.c:101-133`), inserting `v->arch.hvm.vmx.pi_blocking.list` into `per_cpu(vmx_pi_blocking, v->processor).list`, and on early error exits (`-EFAULT` / `-EINVAL` from `evtchn_port_poll()`, `core.c:1493-1501`) jumps to `out:` without removing the vCPU from the blocking list. A multicall with two `SCHEDOP_poll` sub-calls invokes `vmx_vcpu_block()` twice without returning through `vmx_vmenter_helper()` -> `vmx_pi_do_resume()`, executing `list_add_tail()` on an already-linked node (`vmx.c:121`; `ASSERT(old_lock == NULL)` at `119` is compiled out in release builds), creating a self-loop / corrupted per-CPU list that hangs or crashes Xen in `pi_wakeup_interrupt()` (`vmx.c:2922-2951`).
- Newer code and earlier reports: Unchanged in `r43`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. Already verified and filed as `code-note` in `XV-003` under `X44-0021-01` (`xen/common/sched/core.c:1429`).

### X44-0058-02 | `xen/arch/x86/hvm/vmx/vmx.c:184` | `code-note`
- Reach: None under Qubes defaults (`iommu_intpost` is `false`). Even with `iommu=intpost`, triggering requires a physical CPU offline event (`vmx_cpu_dead()` -> `vmx_pi_desc_fixup()`, `vmcs.c:715`, `vmx.c:201-265`), which is a privileged dom0/host operation, racing concurrently with `vmx_pi_unblock_vcpu()` (`vmx.c:156-192`).
- Defect: `vmx_pi_unblock_vcpu()` loads `pi_blocking_list_lock = v->arch.hvm.vmx.pi_blocking.lock` (`169`), acquires `spin_lock_irqsave(pi_blocking_list_lock, flags)` (`178`), and then checks only `if ( v->arch.hvm.vmx.pi_blocking.lock != NULL )` (`184`). If `vmx_pi_desc_fixup()` moved `v` from `old_lock` to `new_lock` (`258-260`) while `vmx_pi_unblock_vcpu()` waited on `old_lock`, `v->arch.hvm.vmx.pi_blocking.lock` is now `new_lock` (non-NULL and != `pi_blocking_list_lock`). In release builds `ASSERT(v->arch.hvm.vmx.pi_blocking.lock == pi_blocking_list_lock)` (`186`) is compiled out, and line `187` runs `list_del(&v->arch.hvm.vmx.pi_blocking.list)` while holding `old_lock` instead of `new_lock`.
- Effect: Concurrent unlocked `list_del` on `new_cpu`'s `vmx_pi_blocking.list` (racing with `pi_wakeup_interrupt()` or another `vmx_vcpu_block()` on `new_cpu`), risking host list corruption or crash on `iommu=intpost` + CPU hot-unplug.
- Newer code and earlier reports: Identical in `r43`, `dev-qubes`, `staging`, and `stable-4.22`. No XSA or tracker entry found.

---

## XF44-0059 (`xen/arch/x86/hvm/vmx/vmx.c:1476-2951`)

### X44-0059-01 | `xen/arch/x86/hvm/vmx/vmx.c:1641` | `needs-lab`
- Reach: Any Intel VMX HVM or PVH guest whose domain has Populate-on-Demand (PoD) pages (`p2m_populate_on_demand`). In Qubes (`qubes-core-admin/templates/libvirt/xen.xml:11-19`, `qubesvm.py:2472-2501`), domains with `maxmem > memory` that do not use memory hotplug (HVM qubes without PCI passthrough, and PVH qubes without `memory-hotplug`) are created with `XENMEMF_populate_on_demand` (`tools/libs/guest/xg_dom_x86.c:1369-1370`).
- Defect: `hap_update_paging_modes()` (`xen/arch/x86/mm/hap/hap.c:780-812`) computes `cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT` using the full 64-bit `guest_cr[3]` (`783`), calls `get_gfn(d, cr3_gfn, &t)` (`790`, acquiring host `p2m_lock` at `MM_LOCK_ORDER_p2m = 16`), then acquires `paging_lock(d)` (`791`, `MM_LOCK_ORDER_paging = 64`), and calls `hap_update_cr3(v, false)` -> `vmx_update_guest_cr(v, 3, ...)` -> `vmx_load_pdptrs(v)` (`vmx.c:1868`). Inside `vmx_load_pdptrs()` (`vmx.c:1639-1683`), line `1641` truncates `uint32_t cr3 = v->arch.hvm.guest_cr[3]`, and line `1650` calls `get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC)`.
  1. When a guest sets `guest_cr[3]` to a 64-bit value `(hi << 32) | lo` (allowed by `hvm_set_cr3()` at `hvm.c:2413` whenever `value >> maxphysaddr == 0`, e.g., `hi = 1`, `lo = pod_gfn << 12`) while in 64-bit mode or with paging off (`CR0.PG=0`), and then transitions into 32-bit PAE mode (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LMA=0`), `hap_update_paging_modes()` runs `get_gfn()` on `cr3_gfn = (hi << 20) | pod_gfn` (does not populate `pod_gfn`) and holds `p2m_lock` (`level 16`) followed by `paging_lock` (`level 64`).
  2. Then `vmx_load_pdptrs()` calls `p2m_get_page_from_gfn()` (`p2m.c:381-419`) on the truncated `pod_gfn`. Because `p2m_locked_by_me(p2m)` is true (`p2m.c:394`), it takes the slow path `get_gfn_type_access(..., P2M_ALLOC)` -> `ept_get_entry()` -> `p2m_pod_demand_populate()` (`p2m-ept.c:1064,1085`), which calls `pod_lock(p2m)` (`p2m-pod.c:1174`, `MM_LOCK_ORDER_pod = 48`).
  3. Because `this_cpu(mm_lock_level)` is currently `64` (`paging_lock`) and `_lock_level(d, 48)` is `48` (unprivileged domain), `_check_lock_level()` (`mm-locks.h:61-70`) sees `64 > 48` and executes `printk("mm locking order violation: %i > %i\n", ...); BUG();` — which is compiled into **release builds** (`# CONFIG_DEBUG is not set`).
- Effect: Deterministic host `BUG()` panic (DoS of Xen and all domains) from an unprivileged HVM/PVH guest kernel on Intel VMX whenever the domain has at least one PoD GFN below 4 GiB.
- Newer code and earlier reports: Same truncation (`uint32_t cr3 = v->arch.hvm.guest_cr[3]`) and lock sequence in `r43` (`vmx.c:1598`), `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. No XSA or tracker entry found.
- What a lab test should observe: In an Intel VMX HVM/PVH guest created with PoD memory (e.g., `memory < maxmem` without memory hotplug, leaving an untouched PoD GFN below 4 GiB), have the guest load a 64-bit CR3 with upper bits set (e.g. `0x1_0000_0000 | (pod_gfn << 12)`) and clear `CR0.PG`/`EFER.LME`, then enable `CR0.PG=1` with `CR4.PAE=1` (via `MOV CR0`, triggering `hvm_set_cr0` -> `hap_update_paging_modes`). Observe Xen serial console printing `mm locking order violation: 64 > 48` followed by a host `Xen BUG at arch/x86/mm/mm-locks.h:68`.

---

## XF44-0060 (`xen/arch/x86/hvm/vmx/vmx.c:2952-4174`)

### X44-0060-01 | `xen/arch/x86/hvm/vmx/vmx.c:3209` | `needs-lab`
- Reach: Any PV64 Linux stub domain of an HVM qube (`sys-net`, `sys-usb`, standalone HVMs) on Intel VMX. Dummy XSM allows a stub domain (`src->target == d`) to invoke `XEN_DMOP_inject_event` (`xen/arch/x86/hvm/dm.c:302-323,523-534`), targeting its HVM guest.
- Defect: `inject_event()` (`dm.c:302-323`) stores `data->type`, `data->vector`, and `data->insn_len` verbatim into `v->arch.hvm.inject_event` with zero validation. On guest resume (`hvm_do_resume()`, `hvm.c:540-548` -> `vmx_inject_event()`, `vmx.c:2071-2148`), when `type >= X86_ET_SW_INT` (`4`, `5`, or `6`), line `2128` writes `__vmwrite(VM_ENTRY_INSTRUCTION_LEN, _event.insn_len)` directly with `0` (per Intel SDM Vol. 3 §<public-ip>, `VM_ENTRY_INSTRUCTION_LEN == 0` is legal on CPUs supporting `VMX_BASIC` bit or software event injection; or if the CPU rejects 0 on VM-entry it fails VM-entry, which is why lab testing on real Intel hardware is required). If VM-entry accepts `VM_ENTRY_INSTRUCTION_LEN == 0` for `X86_ET_SW_INT` (type 4) or `X86_ET_SW_EXC` (type 6) and the target IDT vector is a 32-bit protected-mode task gate, event delivery causes `EXIT_REASON_TASK_SWITCH` with `source == 3` (IDT), `idtv_info` valid with `IntrType > 3`, and `VM_EXIT_INSTRUCTION_LEN` copying `VM_ENTRY_INSTRUCTION_LEN == 0`. `vmx_vmexit_handler()` (`vmx.c:4559-4562`) then calls `get_instruction_length()` (`vmx.c:3204-3211`), which executes `BUG_ON((len < 1) || (len > MAX_INST_LEN))` (`3209`) — active in release builds. (Note: the tracker's earlier `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening/staging-05-xen-dmop-inject-event-validate.patch` validated `type`, `vector`, and `error_code` for debug `ASSERT`s, but did **not** validate `insn_len` for `sw_int`/`pri_sw_exc`/`sw_exc`.)
- Effect: If Intel VT-x hardware allows `VM_ENTRY_INSTRUCTION_LEN == 0` on `X86_ET_SW_INT`/`X86_ET_SW_EXC` (on CPUs where `IA32_VMX_MISC[bit 30]` / zero-length injection is set), a compromised stub domain cooperating with (or injecting into) its HVM guest triggers a release-build host `BUG_ON` panic in `get_instruction_length()`. On CPUs without zero-length injection support, VM-entry fails with `INVALID_CONTROL_STATE` and only crashes the target HVM domain.
- Newer code and earlier reports: Unchanged in `r43` (`vmx.c:3087`, `4457`), `dev-qubes`, `staging`, and `stable-4.22`. Distinct from the earlier `hvm-s3-vioapic-dmop-hardening` debug-assert note because this targets a release-build `BUG_ON` via `insn_len = 0` (which that patch did not block).
- What a lab test should observe: On a real Intel VMX host (check `IA32_VMX_MISC` bit 30), put an HVM guest in 32-bit protected mode with a valid IDT task gate at vector `V` (DPL=3), and from its stub domain issue `XEN_DMOP_inject_event` with `type = XEN_DMOP_EVENT_sw_int` (4), `vector = V`, `insn_len = 0`, `error_code = ~0u`. Observe whether VM-entry succeeds and hits `EXIT_REASON_TASK_SWITCH` -> `Xen BUG at arch/x86/hvm/vmx/vmx.c:3209`, or fails VM-entry (`VMRESUME error: 0x7`) and crashes only the guest.

### X44-0060-02 | `xen/arch/x86/hvm/vmx/vmx.c:3255` | `code-note`
- Reach: Requires either `unrestricted_guest=0` (non-default; `opt_unrestricted_guest_enabled = true`, `vmcs.c:40`) so `vmx_realmode()` emulates `INVLPG` before the vCPU's first `vmx_vmenter_helper()` assigns a non-zero `n1asid.asid`, OR `asid=0` (`opt_asid_enabled = false`, `asid.c:17`, non-default) while `vpid=1` (so `cpu_has_vmx_vpid` is true while `hvm_asid_handle_vmenter()` sets `n1asid.asid = 0` at `asid.c:138`). Under Qubes defaults on modern Intel CPUs (both `unrestricted_guest=1` and `asid=1`), every vCPU runs `vmx_vmenter_helper()` (`vmx.c:4955`) before any guest instruction executes, giving `n1asid.asid >= 1`, so `n1asid.asid` is never `0` when `vmx_invlpg()` is reached. (PV-only `mm.c:3767,4551` paths cannot call `hvm_invlpg()` for HVM guests.)
- Defect: `vmx_invlpg()` (`vmx.c:3253-3257`) calls `vpid_sync_vcpu_gva(v, linear)` whenever `cpu_has_vmx_vpid` is true, without checking `v->arch.hvm.n1asid.asid != 0`. `vpid_sync_vcpu_gva()` (`vmx.h:455-477`) passes `v->arch.hvm.n1asid.asid` to `__invvpid(INVVPID_INDIVIDUAL_ADDR / INVVPID_SINGLE_CONTEXT, 0, gva)`. Per Intel SDM, `INVVPID` with type 0 or 1 and `VPID == 0` fails with `VMfailValid`, hitting `vmfail: BUG();` (`vmx.h:445`) in release builds.
- Effect: Host `BUG()` panic from an HVM/PVH guest issuing `INVLPG` (when emulated) if the host is booted with `asid=0` (with `vpid=1`) or `unrestricted_guest=0` (emulated `INVLPG` in `vmx_realmode` before first VM-entry). Not reachable under Qubes defaults.
- Newer code and earlier reports: Identical in `r43`, `dev-qubes`, `staging`, and `stable-4.22`. Note `xen-devel` had an RFC/patch series "vmx: Refactor vpid_sync_vcpu_gva()" in 2025–2026 (unmerged in `staging` `4d908c5ec8`).

---

## XF44-0061 (`xen/arch/x86/hvm/vmx/vmx.c:4175-5043`)

### X44-0061-01 | `xen/arch/x86/hvm/vmx/vmx.c:4562` | `duplicate X44-0060-01`
- Exact same defect and trigger path as `X44-0060-01`: `vmx_vmexit_handler()` `case EXIT_REASON_TASK_SWITCH:` at `vmx.c:4559-4562` is the call site that invokes `get_instruction_length()` (`vmx.c:3209`) when `source == 3` and `IntrType > 3` after a stub domain injects a software interrupt/exception with `insn_len = 0` via `XEN_DMOP_inject_event`. See `X44-0060-01`.

### X44-0061-02 | `xen/arch/x86/hvm/vmx/vmx.c:4947` | `code-note`
- Reach: Only when the host runs EPT without VPID (`cpu_has_vmx_ept && !cpu_has_vmx_vpid`), which requires either ancient CPUs lacking VPID or the non-default boot parameter `vpid=0` (`vmcs.c:37-38`: `opt_vpid_enabled = true` by default). Under Qubes defaults on Intel CPUs supporting EPT+VPID, `cpu_has_vmx_vpid` is true and the jump is not taken.
- Defect: In `vmx_vmenter_helper()` (`vmx.c:4930-5033`), line `4947-4948` executes `if ( !cpu_has_vmx_vpid ) goto out;`. The `out:` label is at line `5022`, **past** the entire `if ( paging_mode_hap(curr->domain) )` EPT invalidation block (`4980-5020`). Since `ept_sync_domain()` (`p2m-ept.c:1268-1286`) sets `ept->invalidate` and relies strictly on `vmx_vmenter_helper()` to execute `__invept()`, skipping lines `4980-5020` means no runtime `INVEPT` is ever issued after boot (`ept_sync_all()` only runs once at CPU up, `vmcs.c:784`).
- Effect: With `vpid=0` (non-default), stale EPT translations survive unmap/reclaim/balloon/grant-unmap across the host, breaking guest-to-host and guest-to-guest physical memory isolation. Not reachable under Qubes defaults (`vpid=1`).
- Newer code and earlier reports: Identical in `r43` (`vmx.c:4837`), `dev-qubes`, `staging`, and `stable-4.22`. No XSA or tracker entry found.

---

## XF44-0062 (`xen/arch/x86/hvm/vmx/vvmx.c:1-1492`)

All 7 leads in `XF44-0062` (and all 13 in `XF44-0063`) reside in nested VMX (`vvmx.c`). Under Qubes defaults, nested virtualization is disabled for all domains (`qubes-core-admin/templates/libvirt/xen.xml:24-27` explicitly disables `vmx`/`svm`; `HVM_PARAM_NESTEDHVM` is deprecated and rejected with `-EINVAL` at `hvm.c:4166`; `nestedhvm_vcpu_initialise()` is only called when `nestedhvm_enabled(d)` is true at `hvm.c:1649`; `nvmx_handle_vmx_insn()` at `vvmx.c:2071-2079` and `nvmx_msr_read_intercept()` at `vvmx.c:2169` reject all guests when `!nestedhvm_enabled(d)`). Thus none of the 20 `vvmx.c` leads are reachable under Qubes defaults; each real defect is classified as `code-note` (except the internal duplicate `X44-0063-01`). All 20 exist identically in `r43`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179` unless noted.

### X44-0062-01 | `xen/arch/x86/hvm/vmx/vvmx.c:159` | `code-note`
- Reach: Nested VMX only (off by default in Qubes). Reached on `nvmx_vcpu_destroy()` (`vvmx.c:144-184`, called via `hvm_vcpu_destroy()`, `hvm.c:1698`).
- Defect: When `nvcpu->nv_n2vmcx_pa` is non-zero, lines `156-164` overwrite `v->arch.hvm.vmx.vmcs_pa = nvcpu->nv_n1vmcx_pa` and then call `__vmpclear(nvcpu->nv_n2vmcx_pa)` directly on the destroying pCPU and immediately `free_domheap_page(maddr_to_page(nvcpu->nv_n2vmcx_pa))`. If `v` last ran in L2 mode on a *different* pCPU, `nv_n2vmcx_pa` is still active/cached in that remote pCPU's VMCS cache and `per_cpu(current_vmcs, remote_cpu)` still equals `nv_n2vmcx_pa`. Calling `vmx_destroy_vmcs()` later (`hvm.c:1703` -> `vmcs.c:1827`) only clears `v->arch.hvm.vmx.vmcs_pa` (now restored to `nv_n1vmcx_pa`), never `nv_n2vmcx_pa`.
- Effect: With nested VMX enabled, freeing a remotely active L2 VMCS page can cause stale VMCS cache writebacks into a reallocated domheap page or stale `current_vmcs` on the remote pCPU (host memory corruption/crash).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0062-02 | `xen/arch/x86/hvm/vmx/vvmx.c:435` | `code-note`
- Reach: Nested VMX only (off by default in Qubes). Reached by L1 guest VMX instructions (`decode_vmx_inst()`, `vvmx.c:395-469`).
- Defect: Line `435` computes `size = 1 << (info.fields.addr_size + 1)` — using the instruction's *address size* (2, 4, or 8 bytes) instead of the VMX instruction's architectural *operand size* (e.g., 8 bytes for `VMPTRLD`/`VMCLEAR`/`VMXON`/`VMPTRST`, 4 or 8 bytes for `VMREAD`/`VMWRITE`, 16 bytes for `INVEPT`/`INVVPID`). When an L1 guest uses a 16-bit or 32-bit address-size override (`0x67`), `hvm_copy_from_guest_linear(poperandS, base, size, ...)` (`450`) only fills `2` or `4` bytes of the caller's 8-byte `*poperandS`. For callers with uninitialized stack variables (`operand` in `nvmx_handle_vmwrite`, `vvmx.c:1971`; `eptp` in `nvmx_handle_invept`, `vvmx.c:2015`), the upper 4–6 bytes stay uninitialized hypervisor stack data.
- Effect: With nested VMX enabled, `nvmx_handle_vmwrite` writes 4–6 uninitialized Xen stack bytes into the vVMCS, readable back by L1 via `VMREAD` (hypervisor stack infoleak); also corrupts operand sizes on `VMPTRLD`/`VMPTRST`/`VMREAD`/`INVEPT`.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0062-03 | `xen/arch/x86/hvm/vmx/vvmx.c:717` | `code-note`
- Reach: Nested VMX only (off by default in Qubes). Reached during `virtual_vmentry()` -> `load_shadow_control()` -> `nvmx_update_apic_access_address()` (`vvmx.c:705-724`) and `nvmx_update_virtual_apic_address()` (`vvmx.c:726-745`).
- Defect: Both functions call `get_page_from_gfn(v->domain, gpfn, &p2mt, P2M_ALLOC)` (`717`, `738`), check the result only with `ASSERT(pg && !p2m_is_paging(p2mt))` (`718`, `739`, compiled out in release builds), immediately dereference `page_to_maddr(pg)` (`719`, `740`) without a NULL check or writability check (`p2m_ram_rw` vs `p2m_ram_ro`), and immediately release the reference with `put_page(pg)` (`720`, `741`) while the physical MFN remains programmed into the active N2 VMCS (`APIC_ACCESS_ADDR` / `VIRTUAL_APIC_PAGE_ADDR`).
- Effect: With nested VMX enabled, an invalid/MMIO GFN causes a NULL pointer dereference in `page_to_maddr()` (host crash); a valid RAM GFN that is then ballooned/decreased (`XENMEM_decrease_reservation`) leaves hardware writing virtual APIC updates to a freed/reallocated host page (host UAF / DMA-like write to another domain's page).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0062-04 | `xen/arch/x86/hvm/vmx/vvmx.c:652` | `code-note`
- Reach: Nested VMX only (off by default in Qubes). Reached during `virtual_vmentry()` -> `load_shadow_control()` (`vvmx.c:641-674`) and `load_shadow_guest_state()` (`vvmx.c:879,1088`).
- Defect: `nvmx_update_secondary_exec_control()` (`652-659`) clears `apicv_bit` and `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` from `host_cntrl` (`650-651`) but NOT from the guest-controlled `shadow_cntrl = get_vvmcs(v, SECONDARY_VM_EXEC_CONTROL)` (`652`), relying only on `ASSERT(!(shadow_cntrl & apicv_bit))` (`655`, stripped in release builds) and not masking `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` or other unexposed bits at all. Likewise `nvmx_update_pin_control()` (`662-674`) relies only on `ASSERT(!(shadow_cntrl & PIN_BASED_POSTED_INTERRUPT))` (`670`). And `vmcs_gstate_field[]` (`879`) copies raw L1-controlled `VMCS_LINK_POINTER` directly into the N2 VMCS without sanitizing it to `~0ULL`.
- Effect: With nested VMX enabled, an L1 guest can enable `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` with an arbitrary host physical address in `VMCS_LINK_POINTER` (or enable APICv/posted-interrupt bits in N2), allowing L2/L1 to cause hardware VMCS shadowing reads/writes against arbitrary host physical memory or host VM-entry failures.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0062-05 | `xen/arch/x86/hvm/vmx/vvmx.c:842` | `code-note`
- Reach: Nested VMX only (off by default in Qubes). Reached via `nvmx_handle_vmxoff()` (`1588`), `nvmx_handle_vmptrld()` (`1785`), and `nvmx_domain_relinquish_resources()` (`199`).
- Defect: Unlike `nvmx_handle_vmclear()` (`1889-1890`), which calls `nvmx_clear_vmcs_pointer(v, nvcpu->nv_vvmcx)` before `nvmx_purge_vvmcs(v)`, `nvmx_purge_vvmcs()` (`836-852`) unmaps `nvcpu->nv_vvmcx` (`843`) and zeroes `v->arch.hvm.vmx.vmcs_shadow_maddr` (`846`) without calling `nvmx_clear_vmcs_pointer()`. Thus on VMXOFF or a VMPTRLD to a new/invalid GPA, the active L1 VMCS retains `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` set and `VMCS_LINK_POINTER` pointing at the unpinned former shadow VMCS MFN (which was also never `VMCLEAR`ed).
- Effect: With nested VMX + VMCS shadowing enabled, if L1 frees/repurposes that page (or executes `VMREAD`/`VMWRITE` after a failed `VMPTRLD`), the CPU continues shadowing against a freed/reallocated physical page (host UAF / cross-domain memory access).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0062-06 | `xen/arch/x86/hvm/vmx/vvmx.c:1166` | `code-note`
- Reach: Nested VMX + hardware VMCS shadowing (`cpu_has_vmx_vmcs_shadowing`) only (off by default in Qubes). Reached on `nvmx_handle_vmptrld()` (`vvmx.c:1790-1828`) -> `nvmx_set_vmcs_pointer()` (`1166-1179`) -> `virtual_vmcs_enter()` (`vmcs.c:1034-1037`).
- Defect: `nvmx_handle_vmptrld()` maps a guest-writable RAM page (`hvm_map_guest_frame_rw`, `1790`) and binds its physical address directly as `vmcs_shadow_maddr` (`1810`), then sets `vvmcs->revision_id |= VMCS_RID_TYPE_MASK` (`1171`). Another L1 vCPU can concurrently overwrite `vvmcs->revision_id` in guest RAM (clearing `VMCS_RID_TYPE_MASK` or corrupting the revision ID) before Xen calls `virtual_vmcs_enter()` -> `__vmptrld(v->arch.hvm.vmx.vmcs_shadow_maddr)` (`vmcs.c:1036`). `__vmptrld()` (`vmx.h:305-306`) executes `BUG()` on `VMfail`.
- Effect: With nested VMX enabled on VMCS-shadowing hardware, a 2-vCPU L1 guest can corrupt the live shadow VMCS header in RAM and trigger a release-build host `BUG()` in `__vmptrld()`.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0062-07 | `xen/arch/x86/hvm/vmx/vvmx.c:553` | `code-note`
- Reach: Nested VMX only (off by default in Qubes). Reached during `virtual_vmentry()` -> `load_shadow_control()` -> `nvmx_update_exec_control()` (`592-639`) -> `_shadow_io_bitmap()` (`547-558`) and `update_msrbitmap()` (`560-590`).
- Defect: `nvmx_vmresume()` (`1658-1671`) checks `CPU_BASED_ACTIVATE_IO_BITMAP` and `CPU_BASED_ACTIVATE_MSR_BITMAP` in the guest-writable vVMCS page and maps `nvmx->iobitmap[]` / `nvmx->msrbitmap` only if those bits are set at `VMLAUNCH`/`VMRESUME` time. Later at `virtual_vmentry()`, `nvmx_update_exec_control()` re-fetches `CPU_BASED_VM_EXEC_CONTROL` from guest-writable vVMCS memory (`599`). A concurrent L1 vCPU can flip `CPU_BASED_ACTIVATE_IO_BITMAP` from 0 to 1 between `nvmx_vmresume()` and `virtual_vmentry()`, causing `_shadow_io_bitmap()` (`553-555`) to dereference `nvmx->iobitmap[0] == NULL`. Similarly, flipping `CPU_BASED_ACTIVATE_MSR_BITMAP` from 0 to 1 leaves `nvmx->msrbitmap == NULL`, causing `update_msrbitmap()` (`565-567`) to return early without updating `MSR_BITMAP` while `shadow_cntrl` still keeps `CPU_BASED_ACTIVATE_MSR_BITMAP` set (`610-612`), leaving the L1 MSR bitmap (which allows unintercepted x2APIC MSR access if L1 used x2APIC virtualization) active for L2.
- Effect: With nested VMX enabled, a 2-vCPU L1 guest triggers a host NULL dereference crash in `_shadow_io_bitmap()` (or bypasses the nested x2APIC MSR bitmap trap).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

---

## XF44-0063 (`xen/arch/x86/hvm/vmx/vvmx.c:1493-2828`)

### X44-0063-01 | `xen/arch/x86/hvm/vmx/vvmx.c:1588` | `duplicate X44-0062-05`
- Exact same defect as `X44-0062-05`: `nvmx_handle_vmxoff()` (`1588`) and `nvmx_handle_vmptrld()` (`1785`) call `nvmx_purge_vvmcs(v)` without calling `nvmx_clear_vmcs_pointer()`, leaving hardware VMCS shadowing active on an unmapped/unpinned page. See `X44-0062-05`.

### X44-0063-02 | `xen/arch/x86/hvm/vmx/vvmx.c:1971` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: In `nvmx_handle_vmwrite()` (`1967-2010`), `unsigned long operand;` (`1971`) is uninitialized. Combined with `decode_vmx_inst()` (`435,450`) reading only `size = 2` or `4` bytes on a 16/32-bit address-size override, `set_vvmcs_safe(v, vmcs_encoding, operand)` (`1987`) stores 4–6 uninitialized Xen stack bytes into a 64-bit/natural-width vVMCS field, which L1 can read back via `VMREAD`.
- Effect: With nested VMX enabled, leaks 4–6 bytes of hypervisor kernel stack per `VMWRITE`/`VMREAD` pair to the L1 guest.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. Closely coupled with `X44-0062-02` (`decode_vmx_inst`).

### X44-0063-03 | `xen/arch/x86/hvm/vmx/vvmx.c:2530` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: In `nvmx_n2_vmexit_handler()` (`2519-2544`), `case EXIT_REASON_IO_INSTRUCTION:` checks `if ( ctrl & CPU_BASED_ACTIVATE_IO_BITMAP )` and dereferences `bitmap = nvmx->iobitmap[port >> 15]` (`2530-2532`) with no NULL check (unlike `EXIT_REASON_MSR_READ/WRITE` directly above at `2510`). Because `ctrl` is re-fetched from guest-writable vVMCS memory (`2520`), a concurrent L1 vCPU setting `CPU_BASED_ACTIVATE_IO_BITMAP` while L2 runs (or after `nvmx_handle_vmwrite` unmapped `iobitmap` with `IO_BITMAP_A/B`) makes `bitmap == NULL`.
- Effect: With nested VMX enabled, host NULL pointer dereference panic when L2 executes an I/O instruction.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-04 | `xen/arch/x86/hvm/vmx/vvmx.c:1986` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: In `nvmx_handle_vmwrite()` (`1986-2005`), `vmcs_encoding` is `u64`, passed to `set_vvmcs_safe()` whose parameter is `u32` (truncating bits 63:32, so `0x100000000ULL | IO_BITMAP_A` still writes `IO_BITMAP_A`), but the cache-invalidation `switch ( vmcs_encoding & ~VMCS_HIGH(0) )` (`1994`) compares the full 64-bit `vmcs_encoding`, so the `case IO_BITMAP_A/B` and `case MSR_BITMAP` cases do not match and stale mapped bitmaps are never unmapped/refreshed. Similarly `nvmx_handle_vmread()` (`1943`) silently truncates a 64-bit encoding register to `u32` instead of failing with `VMX_INSN_UNSUPPORTED_VMCS_COMPONENT`.
- Effect: With nested VMX enabled, L1 guest correctness/stale-bitmap bug (effect stays inside L1/L2 unless paired with a guest-page unmap/repurpose).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-05 | `xen/arch/x86/hvm/vmx/vvmx.c:1623` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: `set_vvmcs_launched()` (`1615-1631`) allocates a `struct vvmcs_list` via `xzalloc()` (uncharged Xen heap) for every distinct guest MFN launched via `VMLAUNCH` (`1751`), with no upper cap on list length and an O(N) linear scan in `vvmcs_launched()` (`1595-1613`). An L1 guest can `VMPTRLD` + `VMLAUNCH` across all its RAM pages without `VMCLEAR`.
- Effect: With nested VMX enabled, uncharged Xen heap growth proportional to the guest's RAM pages (e.g., ~262k entries / several MiB per GiB of guest RAM) and O(N) CPU spin inside hypervisor context on every `VMLAUNCH`/`VMRESUME`/`VMCLEAR`.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-06 | `xen/arch/x86/hvm/vmx/vvmx.c:1573` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: `nvmx_handle_vmxon()` (`1572-1577`) runs with local interrupts enabled (`vmx_vmexit_handler` enabled IRQs at `vmx.c:4248`) and without holding `v->arch.hvm.vmx.vmcs_lock`. It executes `__vmpclear(v->arch.hvm.vmx.vmcs_pa)`, copies the page to `nv_n2vmcx_pa`, and calls `__vmptrld(v->arch.hvm.vmx.vmcs_pa)` (`1573-1576`). If an interrupt or softirq arrives between `__vmpclear` and `__vmptrld` (or if a cross-CPU `vmx_vmcs_enter` IPI arrives — though `vmx_vmcs_enter` pauses `v` first, local IRQ handlers or `vmx_vmcs_reload` see `this_cpu(current_vmcs) == vmcs_pa` even though the hardware VMCS pointer was cleared), any `__vmread`/`__vmwrite` before line `1576` hits `VMfailInvalid` -> `BUG()`.
- Effect: With nested VMX enabled, a poorly timed interrupt/IPI during `VMXON` can trigger a host `BUG()` on an invalid active VMCS or race with `active_vmcs_list` teardown.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-07 | `xen/arch/x86/hvm/vmx/vvmx.c:1751` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: `nvmx_handle_vmlaunch()` (`1746-1755`) calls `nvmx_vmresume(v)` (which sets `nvcpu->nv_vmentry_pending = 1`, `1673`) before calling `set_vvmcs_launched()` (`1751`). If `xzalloc()` returns `-ENOMEM`, line `1753` returns `X86EMUL_UNHANDLEABLE` with `nv_vmentry_pending` still `1`; `vmx_vmexit_handler()` (`vmx.c:4670`) only skips `update_guest_eip()` when `nvmx_handle_vmx_insn() != X86EMUL_OKAY` and does not crash or clear `nv_vmentry_pending`, so `nvmx_switch_guest()` proceeds to enter L2 anyway without recording the VMCS as launched.
- Effect: With nested VMX enabled under Xen heap OOM, L2 entry proceeds with inconsistent launch state (effect stays inside L1/L2).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-08 | `xen/arch/x86/hvm/vmx/vvmx.c:2480` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: In `nvmx_n2_vmexit_handler()` (`2442,2480`), `switch (exit_reason)` has `case VMX_EXIT_REASONS_FAILED_VMENTRY:` (`1u << 31`). Because hardware sets bit 31 **combined with** a basic exit reason in bits 15:0 (e.g., `0x80000021` for invalid guest state), `exit_reason` never equals `0x80000000` alone. Execution falls through to `default:` (`2760-2764`), which logs `"Unhandled nested vmexit"` and calls `domain_crash(v->domain)`.
- Effect: With nested VMX enabled, any failed L2 VM-entry crashes the calling L1 domain instead of reflecting the failed VM-entry to L1 (self-DoS inside calling domain).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-09 | `xen/arch/x86/hvm/vmx/vvmx.c:1845` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: `nvmx_handle_vmptrst()` (`1845,1851`) passes `&gpa` (non-NULL) to `decode_vmx_inst()`, causing an unnecessary guest memory read of the destination operand (faulting on write-only/side-effect addresses), and both `nvmx_handle_vmptrst()` (`1851`) and `nvmx_handle_vmread()` (`1952`) pass `decode.len` (address size, 2/4/8 bytes) to `hvm_copy_to_guest_linear()`, truncating the architectural 8-byte `VMPTRST` store or 4/8-byte `VMREAD` store when a 16-bit/32-bit address-size override is used.
- Effect: With nested VMX enabled, guest emulation correctness bug (truncated write / spurious read fault inside calling L1 domain).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-10 | `xen/arch/x86/hvm/vmx/vvmx.c:2030` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: In `nvmx_handle_invept()` (`2012-2038`), (a) `case INVEPT_ALL_CONTEXT:` executes host-wide `__invept(INVEPT_ALL_CONTEXT, 0)` (`2030`) on a guest instruction, flushing EPT TLB entries for all other domains on the pCPU; (b) `unsigned long eptp;` (`2015`) is uninitialized and only partially written on a 16/32-bit address-size override (`decode_vmx_inst`), passing stack garbage to `np2m_flush_base()`; (c) it reads only `decode.len` bytes instead of validating the full 128-bit INVEPT descriptor (including reserved upper 64 bits and register-operand `#UD`).
- Effect: With nested VMX enabled, L1 can flush EPT translations of co-resident domains on its pCPU (performance/timing impact) and observe minor emulation defects.
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-11 | `xen/arch/x86/hvm/vmx/vvmx.c:2738` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: Two emulation bugs in `nvmx_n2_vmexit_handler()`: (a) in `case VMX_CR_ACCESS_TYPE_LMSW:` (`2723-2740`), `val` contains only bits 3:0 (`PE|MP|EM|TS`), and line `2738` computes `(guest_cr0 & cr0_gh_mask) | (val & ~cr0_gh_mask)`, zeroing all bits 63:4 of `GUEST_CR0` that are not set in `cr0_gh_mask` (instead of preserving `guest_cr0 & ~0xf`); (b) in `EXIT_REASON_RDTSC`/`RDTSCP` (`2589`), `hvm_get_guest_tsc(v) + get_vvmcs(v, TSC_OFFSET)` unconditionally adds `TSC_OFFSET` without checking `CPU_BASED_USE_TSC_OFFSETING` (unlike `nvmx_get_tsc_offset()` at `854-863`).
- Effect: With nested VMX enabled, corrupts L2 `GUEST_CR0` or L2 `RDTSC` value (effect stays inside calling L1/L2 domain).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-12 | `xen/arch/x86/hvm/vmx/vvmx.c:2214` | `code-note`
- Reach: Nested VMX only (off by default in Qubes).
- Defect: `nvmx_msr_read_intercept()` (`2209-2226`, `2321-2324`) passes through raw host bits `[63:32]` of `MSR_IA32_VMX_BASIC` (`2214`, including `INS/OUTS` reporting, memory type, dual-monitor treatment, VMCS size when shadowing is on) and only clears `VMX_MISC_CR3_TARGET | VMX_MISC_ACTIVITY_MASK` from `MSR_IA32_VMX_MISC` (`2323`, exposing host preemption-timer rate, PT-in-VMX, zero-length injection, SMM, etc.) instead of using a virtualized allowlist.
- Effect: With nested VMX enabled, exposes unsupported host VMX capability bits to L1 (hardware capability disclosure / guest misconfiguration inside L1).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0063-13 | `xen/arch/x86/hvm/vmx/vvmx.c:2355` | `code-note`
- Reach: Nested VMX + nested EPT only (off by default in Qubes).
- Defect: `nvmx_hap_walk_L1_p2m()` (`2341-2382`) is called not only from nested EPT violation handling (`nestedhap_walk_L0_p2m()`), but also from generic linear-to-GFN walks (`paging_gva_to_gfn()`, `p2m.c:1662`, e.g., instruction emulation or hypercall copies). Line `2355` unconditionally reads `EXIT_QUALIFICATION` from the active VMCS (unrelated to a software `gva_to_gfn` walk) and lines `2367-2368` overwrite `nvmx->ept.exit_reason` and `nvmx->ept.exit_qual` on translation failure.
- Effect: With nested VMX enabled, corrupts L1's reported nested EPT exit qualification/reason during L2 emulation (effect stays inside calling L1/L2 domain).
- Newer code and earlier reports: Present in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

---

## XF44-0064 (`xen/arch/x86/hvm/vpic.c:1-576`, `xen/arch/x86/hvm/vpt.c:1-673`)

### X44-0064-01 | `xen/arch/x86/hvm/vpic.c:337` | `duplicate tracker advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md (Patch 0001)`
- Reach: Any 2+-vCPU HVM qube (`sys-net` and `sys-usb` have 2 vCPUs by default).
- Defect and effect: `vpic_ioport_read()` (`vpic.c:333-345`) reads and clears the bitfield `vpic->poll = 0` (`337`) without holding `vpic_lock(vpic)` (`d->arch.hvm.irq_lock`), racing with locked bitfield writes in `vpic_ioport_write()` (which share the same byte) and risking `BUG_ON(irq < 0)` inside `vpic_intack()`.
- Newer code and earlier reports: Unchanged in `r43`, `dev-qubes`, `staging`, `stable-4.22`. Already documented, verified with a forced-order harness, and patched in tracker advisory 45 (Patch `0001`), `H3-xen-boundary/publish/p1-0001-vpic-poll-race.md`, `XK-e2e2`, and `XEN-KITS-PUBLIC`.

### X44-0064-02 | `xen/arch/x86/hvm/vpic.c:491` | `needs-lab`
- Reach: Any HVM qube's PV64 stub domain (`src->target == d`), which passes `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`hvm.c:4137`) and `d != current->domain` (`hvm.c:4180`) for `HVM_PARAM_ACPI_S_STATE` (`hvm.c:4275-4278` -> `hvm_s3_suspend(d)`), even with Qubes's default 1-vCPU stub domain.
- Defect: In `hvm_s3_suspend()` (`xen/arch/x86/hvm/hvm.c:4040-4074`), `domain_pause(d)` pauses guest vCPUs, and `domain_lock(d)` is taken, **but `d->arch.hvm.irq_lock` is NOT held** when `vpic_reset(d)` (`4064`, `vpic.c:482-498`) zeroes `d->arch.hvm.vpic[0]` and `[1]` (`memset(vpic, 0, sizeof(*vpic))`, `491,497`, briefly zeroing `vpic[0].is_master` between lines `491` and `492`). Crucially, `rtc_reset(d)` (`4067`), `pit_reset(d)` (`4066`), and `hpet_reset(d)` (`4069`) run **after** `vpic_reset(d)`, and `rtc_reset()` does not even stop `rtc`'s `update_timer`, `update_timer2`, or `alarm_timer` (`rtc.c:810-821,868-870`), which can fire concurrently on another pCPU and invoke `rtc_update_irq()` -> `hvm_isa_irq_assert/deassert()` -> `vpic_irq_positive_edge()` (`vpic.c:513-529`, taking `irq_lock`, NOT `domain_lock`). Furthermore, `hvm_s3_suspend()` does not block device-model/IRQ assertions or concurrent `hvm_s3_resume()` (the `hvm_s3_resume()` missing `domain_lock` was noted in `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening`, which patched `hvm_s3_resume()` with `domain_lock` but did **not** add `irq_lock` around `vpic_reset()`/`vioapic_reset()` or stop RTC timers before `vpic_reset()`).
- Effect: If `rtc_update_timer`/`rtc_alarm_cb` fires on another pCPU while `vpic_reset()` has `vpic[0].is_master == 0` (between `vpic.c:491` and `492`), `vpic_update_int_output(&d->arch.hvm.vpic[0])` takes the `else` (slave) branch (`vpic.c:124-129`) and executes `(--vpic)->irr |= 1 << 2` — writing **8 bytes before `d->arch.hvm.vpic[0]`**, which is the `struct hvm_irq *irq` pointer in `struct hvm_domain` (`xen/arch/x86/include/asm/hvm/domain.h:71-72`), corrupting the kernel pointer `d->arch.hvm.irq` (host crash / memory corruption).
- Newer code and earlier reports: Unchanged in `r43`, `dev-qubes`, `staging`, and `stable-4.22`. Distinct from `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening/staging-03-xen-hvm-s3-resume-lock.patch`, which only added `domain_lock` to `hvm_s3_resume()` and did not address `vpic_reset()` racing with asynchronous RTC timers or stubdom DMOP IRQ injections (`irq_lock` vs `domain_lock`).
- What a lab test should observe: In an HVM guest with a 1-vCPU stub domain (Qubes default), arm the vRTC alarm/update timers (`RTC_REG_B` `RTC_AIE`/`RTC_UIE`) and repeatedly trigger `HVM_PARAM_ACPI_S_STATE = 3` / `0` from the stub domain while timers fire (or with a diagnostic delay between `vpic.c:491` and `492` to widen the race window), and observe whether `(--vpic)->irr |= 1 << 2` corrupts `d->arch.hvm.irq` (bit 2 set in pointer, crashing Xen on the next `hvm_domain_irq(d)` dereference).

### X44-0064-03 | `xen/arch/x86/hvm/vpt.c:80` | `duplicate tracker advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md (Patch 0004)`
- Reach: Any HVM qube (`sys-net`, `sys-usb`, standalone HVMs) with HPET enabled (`HVM_PARAM_HPET_ENABLED = 1`, `hpet.c:746`).
- Defect and effect: `pt_irq_vector()` (`vpt.c:68-95`) does not filter out `pt->source == PTSRC_ioapic` when `src == hvm_intsrc_pic` (`79-81`). For an HPET timer routed to GSI 20..23, `isa_irq >> 3` is `2`, reading `v->domain->arch.hvm.vpic[2].irq_base` one element past `vpic[2]` (into byte 3 of `d->arch.hvm.vioapic`).
- Newer code and earlier reports: Unchanged in `r43`, `dev-qubes`, `staging`, `stable-4.22`. Already documented, UBSan-verified, and patched in tracker advisory 45 (Patch `0004`).

### X44-0064-04 | `xen/arch/x86/hvm/vpt.c:628` | `needs-lab`
- Reach: Any 2+-vCPU HVM qube (`sys-net` and `sys-usb` have 2 vCPUs by default; `has_vpit`, `has_vrtc`, `has_vhpet`, `has_vioapic`, `has_vpic` are all true for HVM domains).
- Defect: Textbook AB-BA spinlock/rwlock inversion between `d->arch.hvm.irq_lock` and `pl_time->vrtc.lock` (and `pl_time->vhpet.lock`):
  - **Order A -> B (`irq_lock` -> `vrtc.lock` / `vhpet.lock`)**: vCPU 0 writes vIO-APIC redirection entry 0 (`gsi == 0`) via `vioapic_write_redirent()` (`xen/arch/x86/hvm/vioapic.c:233`), which acquires `spin_lock(&d->arch.hvm.irq_lock)`, calls `vlapic_adjust_i8259_target(d)` (`258`) -> `pt_adjust_global_vcpu_target(v)` (`vlapic.c:1330`), which acquires `spin_lock(&pl_time->vrtc.lock)` (`vpt.c:628`) and `write_lock(&pl_time->vhpet.lock)` (`vpt.c:632`) — while still holding `d->arch.hvm.irq_lock`. (Triggering requires `d->arch.hvm.i8259_target != v` at `vlapic.c:1327`, achieved simply by redirecting IO-APIC pin 0 `dest_id` in ExtINT mode between vCPU 0 and vCPU 1.)
  - **Order B -> A (`vrtc.lock` -> `irq_lock`, or `vhpet.lock` -> `irq_lock`)**: vCPU 1 concurrently accesses vRTC I/O port 0x71 (`rtc_ioport_read()` on `RTC_REG_C`, `rtc.c:657,692`, or `rtc_ioport_write()` -> `rtc_update_irq()`, `rtc.c:64,77-78`), which holds `spin_lock(&s->lock)` (`pl_time->vrtc.lock`) and calls `hvm_isa_irq_deassert()` / `hvm_isa_irq_assert()` (`irq.c:214,236`), acquiring `spin_lock(&d->arch.hvm.irq_lock)`. Alternatively, vCPU 1 writes `HPET_STATUS` (`hpet_write()`, `hpet.c:369,431`), holding `write_lock(&h->lock)` (`pl_time->vhpet.lock`) and calling `hvm_ioapic_deassert()` (`irq.c:69`), acquiring `spin_lock(&d->arch.hvm.irq_lock)`.
- Effect: Permanent AB-BA spinlock deadlock pinning two host pCPUs indefinitely (host watchdog panic / system hang / DoS affecting Xen and all domains) triggered entirely from an unprivileged 2-vCPU HVM guest kernel (`sys-net`, `sys-usb`).
- Newer code and earlier reports: Identical in `r43`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. No XSA or tracker entry found.
- What a lab test should observe: In a 2-vCPU HVM guest (`sys-net`-like config), have vCPU 0 alternate IO-APIC pin 0 ExtINT routing between vCPU 0 and vCPU 1 (so `i8259_target` changes on each write) while vCPU 1 loops writing/reading vRTC `RTC_REG_C` with an active RTC IRQ (or clearing `HPET_STATUS` on an active level HPET IRQ). Observe the two host pCPUs hanging permanently in `spin_lock` (and Xen NMI watchdog panic if enabled, or lock-debug report on a debug build).

### X44-0064-05 | `xen/arch/x86/hvm/vpt.c:571` | `needs-lab`
- Reach: Any 2+-vCPU HVM qube (`sys-net`, `sys-usb`, standalone HVMs) with vPIT, vRTC, or vHPET (and even 2-vCPU PVH via vLAPIC timer? No: `vlapic_pt` is per-vCPU, so `pt_may_unmask_irq(NULL, &vlapic->pt)` is only invoked by the same vCPU on APIC MMIO/MSR write, whereas vPIT/vRTC/vHPET `pt` are shared across all vCPUs of an HVM domain, so vCPU 0 and vCPU 1 can race `destroy_periodic_time` vs `pt_may_unmask_irq` -> `pt_resume`).
- Defect: In `destroy_periodic_time(pt)` (`vpt.c:560-578`), lines `566-571` acquire `pt_lock(pt)`, remove `pt` from `tm_list`, set `pt->on_list = 0` and `pt->pending_intr_nr = 0`, and **release `pt_lock(pt)`** before calling `kill_timer(&pt->timer)` (`577`).
  1. In the window between `pt_unlock(pt)` (`571`) and `kill_timer(&pt->timer)` (`577`), `pt_timer_fn()` (`266-279`) can run on another pCPU, acquire `pt_lock(pt)`, increment `pt->pending_intr_nr++` (`272`), and release `pt_lock(pt)` — leaving `pt->pending_intr_nr == 1` and `pt->on_list == 0`.
  2. Next, on another vCPU, `pt_may_unmask_irq()` (called from `vpic_ioport_write` `vpic.c:330`, `vioapic_write_redirent` `vioapic.c:308`, or `vlapic_reg_write` `vlapic.c:884` without holding the device lock!) calls `pt_resume(pt)` (`vpt.c:639-652`). Because `pt->pending_intr_nr == 1 && !pt->on_list`, `pt_resume()` sets `pt->on_list = 1` and executes `list_add(&pt->list, &pt->vcpu->arch.hvm.tm_list)` (`648`).
  3. Meanwhile, `create_periodic_time()` (`503-558`, which called `destroy_periodic_time()` at `503`) returns from `kill_timer()`, acquires `pt_migrate` write lock and `pt_vcpu_lock(v)`, and **unconditionally** sets `pt->on_list = 1` and calls `list_add(&pt->list, &v->arch.hvm.tm_list)` (`553-554`) — **without checking if `pt->on_list` is already 1**!
- Effect: Duplicate `list_add()` of `pt->list` onto `v->arch.hvm.tm_list` creates a cyclic linked list (`pt->list.next == &pt->list`). The next traversal of `tm_list` under `pt_vcpu_lock(v)` (e.g., `pt_update_irq()`, `pt_save_timer()`, `pt_restore_timer()`, `is_pt_irq()`) loops forever while holding spinlock `v->arch.hvm.tm_lock`, permanently hanging the host pCPU (and any other pCPU taking `tm_lock`, leading to host hang / watchdog panic).
- Newer code and earlier reports: Identical in `r43`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. Note that `ad987b59ba` ("x86/vpt: Validate timer object with generation number") only fixed `X44-0064-07` (`pt_update_irq` stale pointer check) and did **not** change `destroy_periodic_time`, `pt_resume`, or `create_periodic_time`. No XSA or tracker entry found.
- What a lab test should observe: In a 2-vCPU HVM guest, have vCPU 0 repeatedly reprogram a short-period vPIT or vHPET timer (invoking `create_periodic_time` -> `destroy_periodic_time`) while vCPU 1 loops unmasking a vPIC/vIO-APIC/LVT0 IRQ (invoking `pt_may_unmask_irq` -> `pt_resume`). Observe Xen hanging in an infinite `tm_list` walk under `tm_lock` (or triggering a `list_add` corruption / NMI watchdog panic on the host).

### X44-0064-06 | `xen/arch/x86/hvm/vpt.c:364` | `code-note`
- Reach: Any 2+-vCPU HVM qube (`sys-net`, `sys-usb`) with HPET enabled.
- Defect: In `pt_update_irq()` (`vpt.c:358-364`), `irq` and `level` are copied into local variables under `pt_vcpu_lock(v)`, `pt_vcpu_unlock(v)` is called at `362`, and `earliest_pt->source` is read **unlocked** at line `364` (`switch ( earliest_pt->source )`). Concurrently, another vCPU can write `HPET_CFG` (toggling `HPET_CFG_LEGACY`) -> `hpet_set_timer()` (`hpet.c:280-293`), which overwrites `h->pt[tn].source` between `PTSRC_ioapic` and `PTSRC_isa` without holding `tm_lock`. Thus a snapshot `irq = 20..23` (from an `ioapic` HPET timer) can enter `case PTSRC_isa:` (`376-391`).
- Effect: On release builds (`# CONFIG_DEBUG is not set`, so `ASSERT(isa_irq < NR_ISA_IRQS)` at `irq.c:212,234` and `vpic.c:519,537` are compiled out):
  - `hvm_isa_irq_deassert(d, 20)` and `hvm_isa_irq_assert(d, 20, vioapic_get_vector)` operate on `&hvm_irq->isa_irq.i` (which is a 64-bit `unsigned long i[1]` / `uint64_t pad[1]`, `xen/include/public/arch-x86/hvm/save.h:426-435`, so bit 20..23 is **in bounds** of the 64-bit word), index `gsi_assert_count[20..23]` (in bounds of `nr_gsis == 48`), and call `vpic_irq_{positive,negative}_edge(d, 20..23)` which masks `!!(irq & 8)` (0 or 1, in bounds of `vpic[2]`) and `1 << (irq & 7)`.
  - At `vpt.c:378`, `platform_legacy_irq(irq)` is `(irq) < 16`, which is `false` for `irq == 20..23`, so `vpic[irq >> 3].int_output` (`vpic[2]`) is **short-circuited and NOT evaluated**.
  - Therefore, on Qubes release builds, there is no out-of-bounds memory access or host crash — only guest-internal spurious PIC/ISA state mutation (`vpic[0].irr` bit `4..7`, `isa_irq.i` bit `20..23`). On debug builds (`CONFIG_DEBUG=y`), it hits `ASSERT(isa_irq < NR_ISA_IRQS)` (`irq.c:234`). Hence `code-note` (real race bug, debug-only crash, guest-contained effect in Qubes release builds).
- Newer code and earlier reports: Identical in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry.

### X44-0064-07 | `xen/arch/x86/hvm/vpt.c:412` | `duplicate tracker proofs/xenproject__xen__hpet-isr-race`
- Reach: Any 2+-vCPU HVM qube (`sys-net`, `sys-usb`).
- Defect and effect: `pt_update_irq()` (`vpt.c:398-423`) drops `pt_vcpu_lock(v)` across `hvm_ioapic_assert()`, then re-acquires `pt_vcpu_lock(v)` and matches `pt == earliest_pt` by pointer identity (`412`), allowing a concurrently reprogrammed HPET timer to have `pt_irq_fired()` / `hpet_timer_fired()` executed against the newly re-armed timer.
- Newer code and earlier reports: Already proven in tracker `proofs/xenproject__xen__hpet-isr-race/` and already fixed upstream in `staging` and `dev-qubes` commit `ad987b59ba` ("x86/vpt: Validate timer object with generation number") and `stable-4.22` commit `00e5a9ff05`.

---

## XF44-0065 (`xen/arch/x86/i387.c:1-254`)

### X44-0065-01 | `xen/arch/x86/i387.c:50` | `code-note`
- Reach: Only on AMD CPUs that **both** lack `X86_FEATURE_RSTR_FP_ERR_PTRS` (`cpu_bug_fpu_ptrs` true, pre-Zen / Zen 1 AMD CPUs, `cpu/amd.c:1110-1111`) **and** lack `cpu_has_xsave` (`i387.c:179-182`, i.e., AMD Family 10h/11h/K8 pre-2011 CPUs or hosts booted with `xsave=0`). Even on such hardware, `fpu_fxrstor()` only faults on a `#GP` if `fpu_ctxt` contains reserved MXCSR bits (`mxcsr & ~mxcsr_mask != 0`), which a guest can only inject via `VCPUOP_initialise` (`VGCF_i387_valid`, PV64 guests only — HVM/PVH guests do not reach `arch_set_info_guest()` `domain.c:1250`, and Qubes PV64 stub domains have `max_vcpus == 1` so vCPU 0 is already initialized; `hvm_load_cpu_ctxt()` at `hvm.c:1187` is dom0-only).
- Defect: `fpu_fxrstor()` (`i387.c:39-105`) runs the AMD `cpu_bug_fpu_ptrs` clear (`fnclex; ffree %st(7); fildl`) at lines `50-55` only if `!(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f)` (no unmasked pending x87 exception). If the supplied `fpu_ctxt` sets both an unmasked x87 exception bit (`fsw & ~fcw & 0x3f != 0`, skipping the clear) **and** a reserved MXCSR bit (causing `fxrstor` to `#GP`), the `.fixup` handler (`68-78`, `88-98`) zeroes the entire `fpu_ctxt` (`fsw = fcw = 0`, no pending exception) and jumps back to `1b` (`fxrstor`) **without** re-running the `cpu_bug_fpu_ptrs` clear. The retried `fxrstor` then loads zeroed state without overwriting hardware FIP/FDP/FOP, leaving the previous domain's x87 error pointers exposed (bypassing the XSA-52 / XSA-172 mitigation).
- Effect: On pre-XSAVE AMD CPUs (or AMD CPUs with `cpu_bug_fpu_ptrs` booted with `xsave=0`) running a 2+-vCPU PV64 guest (or after dom0 migration with corrupt FPU state), leaks the previous vCPU's x87 FIP/FDP/FOP pointers. Not reachable under Qubes defaults (all Qubes-supported AMD CPUs since Bulldozer/Zen have XSAVE, Qubes does not pass `xsave=0`, and PV stub domains have 1 vCPU). See also variant `V-007-02` for the matching pattern in `xstate.c:xrstor()`.
- Newer code and earlier reports: Identical in `r43`, `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry found for this fixup bypass.

---

## XF44-0066 (`xen/arch/x86/include/asm/guest_pt.h:1-455`)

### X44-0066-01 | `xen/arch/x86/include/asm/guest_pt.h:174` | `duplicate XV-002 X44-0020-01`
- Reach: Any HVM or PVH guest kernel that puts a vCPU into 32-bit PAE mode (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LMA=0`), via 32-bit compat hypercalls (`__hvm_copy()` stepping `addr += count` across 4 GiB, `hvm.c:3401`), instruction emulation (`hvmemul_linear_to_phys()` stepping `addr += +/-PAGE_SIZE` across 4 GiB / underflowing to `0xfffffffffffff000UL`, `emulate.c:910`), or task switch / descriptor mapping.
- Defect and effect: `guest_l3_table_offset(a)` (`guest_pt.h:174`) expands to `l3_table_offset(a)` (`((a) >> 30) & 511`), masking with 9 bits instead of 2 bits (`& 3`) when `GUEST_PAGING_LEVELS == 3`. Combined with `top_map += (cr3 & ~(PAGE_MASK | 31))` (`hap/guest_walk.c:78`) and unmasked 64-bit `va >= 4 GiB`, `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` (`guest_walk.c:225`) reads up to 4088 bytes past `top_map` (into adjacent physical frames in the directmap).
- Newer code and earlier reports: Present in `r43`, `r44`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. Already verified and filed as `needs-lab` in `XV-002` under `X44-0020-01` (with variants `V-002-01` and `V-002-02` explicitly referencing `guest_pt.h:174` and `X44-0066-01`).

---

## XF44-0067 (`xen/arch/x86/include/asm/hvm/*.h`)

### X44-0067-01 | `xen/arch/x86/include/asm/hvm/hvm.h:736` | `code-note`
- Reach: Only when a domain has `altp2m` enabled by dom0 (`HVM_PARAM_ALTP2M` != `XEN_ALTP2M_disabled`, `hvm.c:4155,4286`, off by default in Qubes) on Intel VMX hardware lacking hardware `#VE` (`!cpu_has_vmx_virt_exceptions`, `hvm.c:1965`).
- Defect: `hvm_funcs.altp2m_vcpu_emulate_ve` (`vmx_vcpu_emulate_ve()`, `vmx.c:2529-2564`) returns `bool` (`false` when `!veinfo_pg` or `veinfo->semaphore != 0`, `true` when `#VE` was injected). However, the wrapper `altp2m_vcpu_emulate_ve()` (`hvm.h:732-740`) invokes it via `alternative_vcall(hvm_funcs.altp2m_vcpu_emulate_ve, v);` (discarding the `bool` return value!) and unconditionally executes `return true;` (`737`).
- Effect: With `altp2m` enabled on pre-Broadwell Intel CPUs lacking hardware `#VE`, `hvm_hap_nested_page_fault()` (`hvm.c:1971-1975`) always believes `#VE` was injected even when `veinfo->semaphore != 0` or `!veinfo_pg`, skipping `p2m_mem_access_check()` (`1978`) and retrying the faulting instruction in an infinite loop (effect stays inside the altp2m-enabled domain / bypasses mem_access vm_event delivery for that domain). Not reachable under Qubes defaults (`altp2m` is off).
- Newer code and earlier reports: Identical in `r43` (`hvm.h:700`), `dev-qubes`, `staging`, `stable-4.22`. No XSA or tracker entry found.

### X44-0067-02 | `xen/arch/x86/include/asm/hvm/hvm.h:839` | `code-note`
- Reach: Only on AMD SVM hosts booted with the non-default Xen command-line option `iommu=intpost` (`drivers/passthrough/iommu.c:116-117`; `iommu_intpost` defaults to `false` at `drivers/passthrough/x86/iommu.c:58`, and Qubes does not pass `iommu=intpost`), when a PCI device's MSI is bound to an HVM domain (`pt_irq_create_bind()`, `drivers/passthrough/x86/hvm.c:384-386`).
- Defect: On Intel VT-d, `vtd/iommu.c` and `vmx/vmcs.c:471-476` clear `iommu_intpost = false` when hardware lacks posted-interrupt support. On AMD IOMMU / SVM, nothing clears `iommu_intpost` when `iommu_intremap` is active (`drivers/passthrough/amd/` never references `iommu_intpost`, and `drivers/passthrough/iommu.c:584-586` only clears it if `!iommu_intremap`), while `svm_function_table` (`svm.c:2376-2430`) leaves `.pi_update_irte = NULL`. When `pt_irq_create_bind()` sees `if ( iommu_intpost )` (`drivers/passthrough/x86/hvm.c:384`), it calls `hvm_pi_update_irte()` (`hvm.h:836-840`), which calls `alternative_call(hvm_funcs.pi_update_irte, ...)` with **no NULL check** on `hvm_funcs.pi_update_irte`.
- Effect: On an AMD host booted with `iommu=intpost`, binding a passthrough PCI MSI to an HVM domain (e.g., `sys-net` boot) jumps to NULL (`0x0`) in hypervisor context, panicking Xen immediately. Not reachable under Qubes defaults (`iommu_intpost` is `false`).
- Newer code and earlier reports: Identical in `r43` (`hvm.h:789`), `dev-qubes` (`c8f29e5e2e` dropped the `gvec` parameter but left `hvm_pi_update_irte` without a NULL check and AMD without clearing `iommu_intpost`), `staging`, and `stable-4.22`. No XSA or tracker entry found.
