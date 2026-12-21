# Findings - Chunk X44-0316

- **Chunk:** `X44-0316` (`r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `BOOT`)
- **Files:** `xen/arch/x86/acpi/boot.c:1-765` (19 functions), `xen/arch/x86/acpi/lib.c:1-149` (5 functions), `xen/arch/x86/acpi/wakeup_prot.S:1-149` (2 functions)
- **Security leads (G-class / untrusted attacker reachable):** `0`
- **`code-note` memory-safety leads (dom0-only):** `1`

## LEAD X44-0316-01 | xen/arch/x86/acpi/lib.c:94 | code-note: acpi_get_processor_id() and VCPUOP_get_physid read x86_cpu_to_apicid[NR_CPUS] out of bounds when PV dom0 vcpu_id >= NR_CPUS

- **Classification:** `code-note` (not a security issue under the Qubes OS threat model; dom0 is trusted and no HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain can reach this path).
- **Confidence:** `high` (direct missing upper-bound check against static array `x86_cpu_to_apicid[NR_CPUS]` verified across caller, callee, and PV dom0 vCPU creation).
- **defect: medium** — deterministic global out-of-bounds read past the 1,024-byte `u32 x86_cpu_to_apicid[NR_CPUS]` array in `.data.read_mostly` (up to `(8191 - 255) * 4 = 31,744` bytes past the array end), returning the out-of-bounds 32-bit word to dom0; rated `medium` rather than `high` because it is a read-only defect restricted to already-trusted dom0.
- **trigger under Qubes defaults: low** — requires trusted dom0 plus a non-default Xen boot command line setting `dom0_max_vcpus=N` with `N > NR_CPUS` (`256`), because under Qubes defaults `dom0_max_vcpus()` defaults to `cpumask_weight(&dom0_cpus) <= nr_cpu_ids <= NR_CPUS` (and Qubes runs dom0 with `<= nr_cpu_ids` vCPUs).

### Path from caller to defect

1. `do_vcpu_op(VCPUOP_get_physid, vcpuid, arg)` (`xen/arch/x86/domain.c:1672,1733-1751`) or `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:117-120` -> `do_vcpu_op()`):
   - Looks up `v = domain_vcpu(current->domain, vcpuid)` (`domain.c:1678`), which allows any `vcpuid < d->max_vcpus`.
   - Checks `if ( !is_hwdom_pinned_vcpu(v) ) break;` (`domain.c:1738-1739`), where `is_hwdom_pinned_vcpu(v)` (`xen/include/xen/sched.h:1234-1238`) checks only `is_hardware_domain(v->domain) && cpumask_weight(v->sched_unit->cpu_hard_affinity) == 1`. It does not check `v->vcpu_id < nr_cpu_ids` or `v->vcpu_id < NR_CPUS`, nor does it index by the pinned pCPU (`cpumask_first(v->sched_unit->cpu_hard_affinity)`).
2. `xen/arch/x86/domain.c:1741-1743`:
   - Reads `x86_cpu_to_apicid[v->vcpu_id]` directly and passes `v->vcpu_id` to `acpi_get_processor_id(v->vcpu_id)`.
3. `acpi_get_processor_id(unsigned int cpu)` (`xen/arch/x86/acpi/lib.c:90-102`):
   - Indexes `x86_cpu_to_apicid[cpu]` at line 94 with no bounds check against `nr_cpu_ids` or `NR_CPUS`.

### Vulnerable code

`xen/arch/x86/acpi/lib.c:90-102`:
```c
unsigned int acpi_get_processor_id(unsigned int cpu)
{
	unsigned int acpiid, apicid;

	if ((apicid = x86_cpu_to_apicid[cpu]) == BAD_APICID)
		return INVALID_ACPIID;

	for (acpiid = 0; acpiid < ARRAY_SIZE(x86_acpiid_to_apicid); acpiid++)
		if (x86_acpiid_to_apicid[acpiid] == apicid)
			return acpiid;

	return INVALID_ACPIID;
}
```

`xen/arch/x86/domain.c:1733-1751`:
```c
    case VCPUOP_get_physid:
    {
        struct vcpu_get_physid cpu_id;

        rc = -EINVAL;
        if ( !is_hwdom_pinned_vcpu(v) )
            break;

        cpu_id.phys_id =
            (uint64_t)x86_cpu_to_apicid[v->vcpu_id] |
            ((uint64_t)acpi_get_processor_id(v->vcpu_id) << 32);

        rc = -EFAULT;
        if ( copy_to_guest(arg, &cpu_id, 1) )
            break;

        rc = 0;
        break;
    }
```

Array declaration (`xen/arch/x86/smpboot.c:79-80`) and PV dom0 vCPU upper bound (`xen/arch/x86/dom0_build.c:245-254`, `xen/arch/x86/include/asm/config.h:61-62,157,245-248`):
```c
u32 x86_cpu_to_apicid[NR_CPUS] __read_mostly =
	{ [0 ... NR_CPUS-1] = BAD_APICID };
```
```c
    max_vcpus = cpumask_weight(&dom0_cpus);
    if ( opt_dom0_max_vcpus_min > max_vcpus )
        max_vcpus = opt_dom0_max_vcpus_min;
    if ( opt_dom0_max_vcpus_max < max_vcpus )
        max_vcpus = opt_dom0_max_vcpus_max;
    limit = opt_dom0_pvh ? HVM_MAX_VCPUS : MAX_VIRT_CPUS;
    if ( max_vcpus > limit )
        max_vcpus = limit;
```
On x86-64: `PML4_ENTRY_BYTES = 1UL << 39`, `PAGETABLE_ORDER = 9` -> `PERDOMAIN_SLOT_MBYTES = 1024`, `GDT_LDT_VCPU_VA_SHIFT = 17`, so `MAX_VIRT_CPUS = 1024 << 3 = 8192`, while Qubes `xen/.config` sets `CONFIG_NR_CPUS=256`. `sched_setup_dom0_vcpus()` (`xen/common/sched/core.c:3489-3497`) creates vCPUs `1 .. d->max_vcpus - 1` up to `8191`, and `sched_init_vcpu()` (`xen/common/sched/core.c:564,612`) cycles initial pCPU assignment within `d->cpupool->cpu_valid` (so `dom0_vcpus_pin` or runtime `XEN_DOMCTL_setvcpuaffinity` pins any `v->vcpu_id >= 256` to a single valid pCPU, satisfying `is_hwdom_pinned_vcpu(v)`).

### Preconditions and Qubes defaults

- **Caller privilege:** Hardware domain (dom0) only (`is_hardware_domain(v->domain)` in `is_hwdom_pinned_vcpu()`). Under Qubes defaults (`CONFIG_XSM` unset), only dom0 is `hardware_domain`.
- **PV dom0 mode (`opt_dom0_pvh`):** `false` by default when `CONFIG_PV=y` (Qubes OS default is PV dom0, allowing `MAX_VIRT_CPUS = 8192`; PVH dom0 would cap at `HVM_MAX_VCPUS = 128 < NR_CPUS = 256`).
- **Over-provisioned dom0 vCPUs (`dom0_max_vcpus`):** Qubes OS default boot parameters do not set `dom0_max_vcpus > 256` (`dom0_max_vcpus()` defaults to `cpumask_weight(&dom0_cpus) <= nr_cpu_ids <= 256`). Reaching `v->vcpu_id >= NR_CPUS` requires booting Xen with `dom0_max_vcpus=N` for `N > NR_CPUS` (257..8192 on Qubes builds, or smaller on builds with reduced `CONFIG_NR_CPUS`).
- **Single-pCPU pinning (`dom0_vcpus_pin` or `XEN_DOMCTL_setvcpuaffinity`):** `opt_dom0_vcpus_pin` is `false` by default in Xen, unless enabled on the boot command line or via `cpufreq=dom0-kernel`; dom0 can also pin any of its own vCPUs at runtime via `XEN_DOMCTL_setvcpuaffinity`.

### Decisive observation (for verification, no PoC)

Booting a PV dom0 with `dom0_max_vcpus=257` (on `CONFIG_NR_CPUS=256`, or `NR_CPUS + 1` on a smaller `CONFIG_NR_CPUS` build), pinning dom0 vCPU `NR_CPUS` to pCPU 0, and issuing `VCPUOP_get_physid` on `vcpuid = NR_CPUS` will cause both `xen/arch/x86/domain.c:1742` and `acpi_get_processor_id()` (`xen/arch/x86/acpi/lib.c:94`) to read 4 bytes past the end of `x86_cpu_to_apicid[NR_CPUS]` (and return that adjacent `.data.read_mostly` 32-bit word in the low 32 bits of `vcpu_get_physid.phys_id`), instead of returning `-EINVAL` or `BAD_APICID` / `INVALID_ACPIID`.

### Duplicate search and tree comparison

- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`):** Both `xen/arch/x86/acpi/lib.c` (sha256 `115dc9fdb6cd6cd8af4c93eb94d5eca39238b0a8a8b80c45f155c098f33b0cea`) and the `VCPUOP_get_physid` block in `xen/arch/x86/domain.c` are unfixed. `git log -L 90,102:xen/arch/x86/acpi/lib.c` shows only the original commit `7deb539e74`.
- **`xsa-history.tsv`:** No XSAs recorded for `xen/arch/x86/acpi/lib.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Not previously reported. Earlier lanes (`XF43-0002`, `XF44-0003`, `XF44-0208`) verified only that `VCPUOP_get_physid` is restricted to dom0 via `is_hwdom_pinned_vcpu(v)`.
- **Other tree (`r43`, Xen 4.19.6):** `trees/r43/xen/arch/x86/acpi/lib.c` is byte-identical to `r44`, and `VCPUOP_get_physid` in `r43` has the same unchecked `x86_cpu_to_apicid[v->vcpu_id]` and `acpi_get_processor_id(v->vcpu_id)` calls.

### Variants checked (`xenidx.py`)

Checked via `xenidx.py similar r44:xen/arch/x86/acpi/lib.c:acpi_get_processor_id` and `xenidx.py query --tree r44 "indexing x86_cpu_to_apicid or physical CPU array by vcpu_id without bounds check"`:
- `xen/arch/x86/domain.c:1742` (`do_vcpu_op`, `VCPUOP_get_physid`): **same defect** — reads `x86_cpu_to_apicid[v->vcpu_id]` directly right before calling `acpi_get_processor_id(v->vcpu_id)` (same root cause and same fix site, outside this chunk's file span).
- `xen/arch/x86/platform_hypercall.c:646-654` (`XENPF_get_cpuinfo`, other caller of `acpi_get_processor_id`): clean — checks `(g_info->xen_cpuid >= nr_cpu_ids) || !cpu_present(g_info->xen_cpuid)` under `get_cpu_maps()`.
- `xen/arch/x86/acpi/cpu_idle.c:1241` (`get_cpu_id`): clean — checks `acpi_id >= MAX_MADT_ENTRIES` and loops `i < nr_cpu_ids`.
- `xen/arch/x86/smpboot.c:1335` (`cpu_add`): clean — checks `acpi_id >= MAX_MADT_ENTRIES` and `apic_id >= MAX_APICS`.
- `xen/arch/x86/cpu/vpmu.c:151` (`choose_hwdom_vcpu`): clean — computes `smp_processor_id() % hardware_domain->max_vcpus`.
- `xen/arch/x86/genapic/delivery.c:33` (`cpu_mask_to_apicid`): clean — indexes via `cpumask_any(cpumask)` bounded by `nr_cpu_ids`.

---

## Bug-class pass (`a`-`l`) and non-memory-safety notes

Every function across `xen/arch/x86/acpi/boot.c` (19 functions), `xen/arch/x86/acpi/lib.c` (5 functions), and `xen/arch/x86/acpi/wakeup_prot.S` (2 functions) was also audited against checklist items `a`-`l` of `XEN-FINDER.template.md`:

- **a (sizes, counts, indices):** Found `LEAD X44-0316-01` (`code-note`) in `acpi_get_processor_id()` (`lib.c:94`). All MADT subtable parsers in `boot.c` validate `BAD_MADT_ENTRY(entry, end)`; `acpi_parse_x2apic` checks `local_apic_id >= MAX_APICS || uid >= MAX_MADT_ENTRIES`; `acpi_parse_lapic` uses `u8` fields (`0..255 < MAX_MADT_ENTRIES=512, MAX_APICS=1024`); `acpi_invalidate_bgrt` checks `table->length < sizeof(*bgrt_tbl)`; `acpi_fadt_parse_sleep_info` `memset` offsets on `acpi_sinfo` are exact; `arch_acpi_set_pdc_bits` bounds-checks `cpu >= nr_cpu_ids` (and skips `cpu` for `acpi_id == -1U`).
- **b (speculation / `array_index_nospec`):** Zero guest-controlled indices reach any function in this chunk; dom0 entry gates (`is_control_domain`, `is_hardware_domain`) use `evaluate_nospec()`.
- **c (guest memory / double fetch):** No direct guest memory copies in this chunk. Callers (`do_platform_op`, `acpi_set_pdc_bits`, `do_vcpu_op`) use checked `copy_from_guest` / `copy_to_guest` helpers.
- **d (locking / races / UAF):** `boot.c` runs single-threaded on BSP during `__start_xen`; `wakeup_prot.S` runs on BSP under `pm_lock` with non-boot CPUs disabled and IRQs off. **Non-memory-safety dom0 concurrency note (not filed as a LEAD):** `arch_acpi_set_pdc_bits()` (`lib.c:117-140`) checks `cpu_online(cpu)` and calls `on_selected_cpus(cpumask_of(cpu), get_mwait_ecx, &ecx, 1)` without holding `get_cpu_maps()`. Because `XENPF_cpu_offline` (`platform_hypercall.c:778`) and `XENPF_core_parking` (`platform_hypercall.c:805`) release `xenpf_lock` before executing `cpu_down()` via `continue_hypercall_on_cpu(0, ...)`, a concurrent dom0 CPU-offline and `XENPF_set_processor_pminfo(XEN_PM_PDC)` can race so `on_selected_cpus()` sends an IPI to an offline CPU and spins forever holding `call_lock` (host deadlock in release builds; `ASSERT(cpumask_subset(selected, &cpu_online_map))` in debug builds). Because `cpu_data[NR_CPUS]` is static and `on_selected_cpus` never returns with uninitialized `ecx`, there is no memory corruption.
- **e (refcounts):** No page, domain, or grant refcounts. `acpi_fadt_parse_sleep_info` unconditionally pairs `acpi_os_map_memory` with `acpi_os_unmap_memory` on all paths.
- **f (error paths):** All error paths in `boot.c`, `lib.c`, and `wakeup_prot.S` (`.Lsuspend_err`) restore state cleanly.
- **g (continuations / preemption):** Bounded loops (`MAX_MADT_ENTRIES = 512`, `NUM_FIXMAP_ACPI_PAGES = 64`), no hypercall continuations in this chunk.
- **h (`ASSERT`/`BUG`/`panic`):** Only debug-only `ASSERT(!((__pa(ptr) + size - 1) >> 20))` in `__acpi_unmap_table` (`lib.c:82`) and compile-time `BUILD_BUG_ON(MAX_APICS != MAX_LOCAL_APIC)` (`boot.c:564`).
- **i (uninitialized data to guest):** `arch_acpi_set_pdc_bits` assigns `ecx` on all branches and only mutates `pdc[2]` initialized by `acpi_set_pdc_bits`; `acpi_get_processor_id` returns a full `unsigned int`.
- **j (32-bit compat / PV vs HVM vs PVH):** `compat_platform_op` and `compat_vcpu_op` enforce identical dom0 privilege gates (`CONFIG_PV32` is off in Qubes). PV dom0's `MAX_VIRT_CPUS = 8192` vs PVH dom0's `HVM_MAX_VCPUS = 128` is why `X44-0316-01` specifically applies to PV dom0.
- **k (XSM):** `xsm_platform_op(XSM_PRIV, op->cmd)` requires `is_control_domain(current->domain)`; `is_hwdom_pinned_vcpu(v)` requires `is_hardware_domain(v->domain)`. Neither permits HVM/PVH qubes, PV64 stub domains, or PCI driver domains.
- **l (XSA history):** `XSA-59` (`boot.c:760`, `acpi_hest_init()` intact) and `XSA-469` (`wakeup_prot.S:137`, sole function return uses return-thunk `RET` macro; only other control transfer is constant-target `lretq` at line 64 during single-CPU IRQ-off S3 resume). Both fixes are complete.
