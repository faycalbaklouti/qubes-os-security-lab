# Findings — X43-0102 (`xen/arch/x86/cpu/amd.c:1-1413`, tree `r43`)

## LEAD X43-0102-01 | xen/arch/x86/cpu/amd.c:735 | amd_init_ssbd() writes core-scoped MSR_AMD64_LS_CFG without ssbd_ls_cfg lock during runtime SMT sibling online

### Path from the attacker to the line
Two concurrent paths access the same core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`, bit 10) on an AMD Family 17h (Zen1) or Hygon Family 18h core with SMT (`x86_num_siblings > 1`):

1. **Attacker path (HVM/PVH guest on SMT sibling 0):**
   - Guest executes `WRMSR` to `MSR_VIRT_SPEC_CTRL` (`0xc001011f`) -> SVM intercept `VMEXIT_MSR` (`xen/arch/x86/hvm/svm/svm.c:2949-2950`) -> `svm_do_msr_access()` (`svm.c:2084,2103`) -> `hvm_msr_write_intercept()` (`xen/arch/x86/hvm/hvm.c:3667,3697`) -> `guest_wrmsr()` (`xen/arch/x86/msr.c:563-584`) -> `amd_set_legacy_ssbd(val & SPEC_CTRL_SSBD)` (`xen/arch/x86/cpu/amd.c:819-839`) -> `core_set_legacy_ssbd(enable)` (`amd.c:793-817`) -> acquires `ssbd_ls_cfg[core].lock` (`amd.c:811`), updates `status->count` (`amd.c:812`), and calls `BUG_ON(!set_legacy_ssbd(c, enable))` (`amd.c:815`) -> `set_legacy_ssbd()` (`amd.c:688-718`).
   - Also triggered on vCPU context switch of an HVM/PVH guest with `virt_spec_ctrl.raw & SPEC_CTRL_SSBD`: `context_switch()` (`xen/arch/x86/domain.c:2139`) -> `__context_switch()` (`domain.c:2047,2071`) -> `svm_ctxt_switch_from()` (`svm.c:921-925`) / `svm_ctxt_switch_to()` (`svm.c:955-959`) -> `amd_set_legacy_ssbd()`.

2. **Concurrent runtime sibling-online path (SMT sibling 1, initiated by dom0):**
   - `XENPF_cpu_online` (`xen/arch/x86/platform_hypercall.c:668,686`), `XEN_SYSCTL_CPU_HOTPLUG_ONLINE` / `XEN_SYSCTL_CPU_HOTPLUG_SMT_ENABLE` (`xen/arch/x86/sysctl.c:125-128,135-152,67`), or `XENPF_core_parking` (`platform_hypercall.c:740`, `xen/common/core_parking.c:200`) -> `cpu_up_helper()` (`xen/arch/x86/smp.c:419,422`) -> `cpu_up()` (`xen/common/cpu.c:150,169`) -> `__cpu_up()` (`xen/arch/x86/smpboot.c:1393`) -> AP `start_secondary()` -> `smp_callin()` (`smpboot.c:391,169,192`) -> `smp_store_cpu_info()` (`smpboot.c:90,95`) -> `identify_cpu(&cpu_data[id])` (`xen/arch/x86/cpu/common.c:529,563`) -> `init_amd()` (`xen/arch/x86/cpu/amd.c:1106,1156`) -> `amd_init_ssbd(c)` (`amd.c:720-741`) -> `set_legacy_ssbd(c, opt_ssbd)` (`amd.c:735`).
   - Note that even when `opt_smt == 0` (`smt=off`), `cpu_up_helper()` (`smp.c:422-437`) brings the sibling online via `cpu_up(cpu)` first and only re-offlines it afterwards before returning `-EPERM`, so `XENPF_cpu_online` / `XEN_SYSCTL_CPU_HOTPLUG_ONLINE` on an offline sibling still executes `amd_init_ssbd()`.

### What the attacker controls and what goes wrong
An HVM or PVH guest on sibling 0 controls the `SPEC_CTRL_SSBD` bit passed via `WRMSR MSR_VIRT_SPEC_CTRL` to `amd_set_legacy_ssbd()` and `core_set_legacy_ssbd()`, and can toggle it arbitrarily or leave it set (`true`).

Relevant code in `r43` (`xen/arch/x86/cpu/amd.c`):
```c
/* amd.c:688-741 */
static bool set_legacy_ssbd(const struct cpuinfo_x86 *c, bool enable)
{
	int bit = -1;

	switch (c->x86) {
	case 0x15: bit = 54; break;
	case 0x16: bit = 33; break;
	case 0x17:
	case 0x18: bit = 10; break;
	}

	if (bit >= 0) {
		uint64_t val, mask = 1ull << bit;

		if (rdmsr_safe(MSR_AMD64_LS_CFG, val) ||
		    ({
			    val &= ~mask;
			    if (enable)
				    val |= mask;
			    false;
		    }) ||
		    wrmsr_safe(MSR_AMD64_LS_CFG, val) ||
		    ({
			    rdmsrl(MSR_AMD64_LS_CFG, val);
			    (val & mask) != (enable * mask);
		    }))
			bit = -1;
	}

	return bit >= 0;
}

void amd_init_ssbd(const struct cpuinfo_x86 *c)
{
	if (cpu_has_ssb_no)
		return;

	if (cpu_has_amd_ssbd) {
		/* Handled by common MSR_SPEC_CTRL logic */
		return;
	}

	if (cpu_has_virt_ssbd) {
		wrmsrl(MSR_VIRT_SPEC_CTRL, opt_ssbd ? SPEC_CTRL_SSBD : 0);
		return;
	}

	if (!set_legacy_ssbd(c, opt_ssbd)) {
		printk_once(XENLOG_ERR "No SSBD controls available\n");
		if (amd_legacy_ssbd)
			panic("CPU feature mismatch: no legacy SSBD\n");
	} else if (c == &boot_cpu_data)
		amd_legacy_ssbd = true;
}
```
```c
/* amd.c:793-817 */
static void core_set_legacy_ssbd(bool enable)
{
	const struct cpuinfo_x86 *c = &current_cpu_data;
	struct ssbd_ls_cfg *status;
	unsigned long flags;

	BUG_ON(this_cpu(legacy_ssbd) == enable);

	if ((c->x86 != 0x17 && c->x86 != 0x18) || c->x86_num_siblings <= 1) {
		BUG_ON(!set_legacy_ssbd(c, enable));
		return;
	}

	BUG_ON(c->phys_proc_id >= AMD_FAM17H_MAX_SOCKETS);
	BUG_ON(c->cpu_core_id >= ssbd_max_cores);
	status = &ssbd_ls_cfg[c->phys_proc_id * ssbd_max_cores +
	                      c->cpu_core_id];

	spin_lock_irqsave(&status->lock, flags);
	status->count += enable ? 1 : -1;
	ASSERT(status->count <= c->x86_num_siblings);
	if (enable ? status->count == 1 : !status->count)
		BUG_ON(!set_legacy_ssbd(c, enable));
	spin_unlock_irqrestore(&status->lock, flags);
}
```
And in `init_amd()` (`amd.c:1156` vs `amd.c:1263`), `amd_init_ssbd(c)` runs before `amd_get_topology(c)` populates `c->phys_proc_id` and `c->cpu_core_id`.

`core_set_legacy_ssbd()` assumes all accesses to the core-scoped `MSR_AMD64_LS_CFG` bit 10 are serialized by `ssbd_ls_cfg[core].lock` and governed by `status->count`. `amd_init_ssbd()` calls `set_legacy_ssbd(c, opt_ssbd)` directly without taking `ssbd_ls_cfg[core].lock` or checking `status->count`.

Consequences:
1. **Silent loss of SSBD protection and refcount/hardware desync (`shown`):** With `opt_ssbd == false`, if sibling 0 runs an HVM/PVH guest that set `MSR_VIRT_SPEC_CTRL = SPEC_CTRL_SSBD`, then `per_cpu(legacy_ssbd, sib0) == true`, `ssbd_ls_cfg[core].count == 1`, and hardware `MSR_AMD64_LS_CFG[10] == 1`. When sibling 1 comes online and executes `amd_init_ssbd()`, `set_legacy_ssbd(c, false)` unconditionally clears hardware `MSR_AMD64_LS_CFG[10]` to `0` while `status->count` stays `1` and `per_cpu(legacy_ssbd, sib0)` stays `true`. Further `SPEC_CTRL_SSBD` writes on sibling 0 return early at `amd.c:828`; if sibling 1 subsequently runs a guest requesting SSBD, `core_set_legacy_ssbd(true)` increments `status->count` from `1` to `2` (`!= 1`), skips `set_legacy_ssbd()` at `amd.c:814`, and leaves hardware SSBD `0` on both threads of the core until both drop to `0` and re-enable.
2. **Host crash via `BUG_ON` (`amd.c:815`) or `panic` (`amd.c:738`) on concurrent toggle (`shown`):** Because `set_legacy_ssbd()` (`amd.c:702-714`) performs an unlocked read-modify-write on core-shared `MSR_AMD64_LS_CFG` followed by read-back verification `(val & mask) != (enable * mask)` (`amd.c:711-712`), concurrent execution of `core_set_legacy_ssbd(true)` on sibling 0 (guest `WRMSR MSR_VIRT_SPEC_CTRL` toggle) and `amd_init_ssbd()` (`enable = false`) on sibling 1 races on bit 10:
   - If sibling 1 writes `0` between sibling 0's `wrmsr_safe` (`amd.c:709`) and `rdmsrl` (`amd.c:711`), sibling 0's `set_legacy_ssbd(c, true)` returns `false` and `BUG_ON(!set_legacy_ssbd(c, enable))` at `amd.c:815` crashes the host.
   - If sibling 0 writes `1` between sibling 1's `wrmsr_safe` (`amd.c:709`) and `rdmsrl` (`amd.c:711`), sibling 1's `set_legacy_ssbd(c, false)` returns `false` and `if (amd_legacy_ssbd) panic("CPU feature mismatch: no legacy SSBD\n")` at `amd.c:737-738` crashes the host.

### Preconditions under Qubes defaults and unknowns
- Host CPU: bare-metal AMD Family 17h (Zen1, e.g., Ryzen 1000/2000 or EPYC Naples) or Hygon Family 18h with SMT capable (`x86_num_siblings > 1`), without `X86_FEATURE_AMD_SSBD` and without `X86_FEATURE_VIRT_SSBD` (so `amd_legacy_ssbd == true` and `amd_virt_spec_ctrl == true` via `spec_ctrl.c:2133-2135`). Zen2+ AMD CPUs enumerate `AMD_SSBD` and take the `MSR_SPEC_CTRL` path instead (`msr.c:568`).
- Domain type: any unprivileged HVM or PVH qube (default AppVM type in Qubes OS 4.3 is PVH; HVM qubes also qualify; PV stubdomains do not get `X86_FEATURE_VIRT_SSBD`).
- Xen config / XSM: Qubes `r43` hypervisor config (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`, `XSM` off, `opt_ssbd == false`, `opt_msr_sc_hvm == true`).
- Operational precondition: Qubes OS installs `smt=off` on the Xen command line by default, so SMT siblings are kept offline at boot. Triggering the race requires dom0 to bring an SMT sibling online at runtime (e.g., `xen-hptool smt-enable`, `xen-hptool cpu-online`, or core parking when SMT is enabled). Under `smt=off`, attempting `xen-hptool cpu-online` on a sibling still triggers `cpu_up()` -> `amd_init_ssbd()` before `cpu_up_helper()` re-offlines it (`smp.c:422-437`).
- Could not establish from source alone: exact timing window width on real Zen1 silicon to hit the `BUG_ON`/`panic` race (the silent SSBD drop / refcount desync is deterministic whenever sibling 1 comes online while sibling 0 has `SSBD=1`).

### Decisive observation for a lab test
On a bare-metal AMD Fam17h Zen1 host (without `AMD_SSBD` or `VIRT_SSBD`, `opt_ssbd=false`), with an HVM/PVH guest pinned to sibling 0:
1. For deterministic SSBD loss: have the guest write `SPEC_CTRL_SSBD` to `MSR_VIRT_SPEC_CTRL`, verify host `MSR_AMD64_LS_CFG` bit 10 is `1`, online sibling 1 via `xen-hptool cpu-online` (or `smt-enable`), and observe host `MSR_AMD64_LS_CFG` bit 10 become `0` while sibling 0's guest still believes SSBD is enabled and a subsequent `SPEC_CTRL_SSBD` write on sibling 1 fails to restore bit 10 to `1`.
2. For the crash race: have the guest on sibling 0 toggle `MSR_VIRT_SPEC_CTRL` between `0` and `SPEC_CTRL_SSBD` while dom0 repeatedly brings sibling 1 online/offline, and observe either the `BUG_ON` at `xen/arch/x86/cpu/amd.c:815` or the `panic("CPU feature mismatch: no legacy SSBD\n")` at `xen/arch/x86/cpu/amd.c:738` on the Xen serial console.

### Duplicate search
- Upstream `dev-qubes` (`/srv/qubes-lab/repos/xen` on `aws`): `git log -L :amd_init_ssbd:xen/arch/x86/cpu/amd.c` shows `amd_init_ssbd()` has not been modified since commit `f6cd15188e` (`amd/msr: implement VIRT_SPEC_CTRL for HVM guests using legacy SSBD`); the bug remains unfixed in newest upstream `dev-qubes`.
- `xsa-history.tsv`: `XSA-431` (`eda98ea87080`, 2023-03-22) added per-CPU `legacy_ssbd` deduplication to `amd_set_legacy_ssbd()` and `core_set_legacy_ssbd()`, but did not change `amd_init_ssbd()`. No XSA addresses this runtime CPU-online race.
- Tracker (`/srv/qubes-lab/tracker` on `aws`): already reported for `r44` by sibling wave lane `XF44-0322` (`work/XF44-0322/FINDINGS.md`, lead `X44-0322-01`). No published advisory or upstream submission exists in the tracker yet.

### Comparison with `r44`
`/srv/lanes/xenwave/trees/r44/xen/arch/x86/cpu/amd.c` has the identical defect (`set_legacy_ssbd` at `amd.c:653-683`, `amd_init_ssbd` at `amd.c:685-706`, `amd_setup_legacy_ssbd` at `amd.c:715-747`, `core_set_legacy_ssbd` at `amd.c:758-782`, `amd_set_legacy_ssbd` at `amd.c:784-804`, and `init_amd` calling `amd_init_ssbd` at `amd.c:1113` before `amd_get_topology` at `amd.c:1221`).

### Variants
1. `xenidx.py similar r43:xen/arch/x86/cpu/amd.c:amd_init_ssbd -k 15`:
   - `xen/arch/x86/cpu/amd.c:amd_set_legacy_ssbd`, `set_legacy_ssbd`, `amd_setup_legacy_ssbd`, `core_set_legacy_ssbd`, `init_amd`: components of the same legacy SSBD subsystem analyzed above.
   - `xen/arch/x86/cpu/hygon.c:init_hygon` (checked via callers of `amd_init_ssbd`): calls `amd_init_ssbd(c)` at `hygon.c:39` before `hygon_get_topology(c)` at `hygon.c:76` — exact same bug variant for Hygon Fam18h.
   - `xen/arch/x86/cpu/amd.c:amd_check_bp_cfg` (`amd.c:1054-1104`) and `amd_init_de_cfg` (`amd.c:937-988`): write core-scoped MSRs (`BP_CFG`, `DE_CFG`), but only ever OR constant bits to 1 (idempotent, never cleared or toggled at runtime by guests, no read-back panic).
   - `xen/arch/x86/hvm/svm/svm.c:svm_init_erratum_383` (`svm.c:1473-1487`): sets `MSR_AMD64_DC_CFG` bit 47 on Fam10h/12h (no SMT, one-way bit set, never toggled by guests).
   - `xen/arch/x86/msr.c:msr_spec_ctrl_valid_bits`, `xen/arch/x86/spec_ctrl.c:init_speculation_mitigations`, `srso_calculations`, `xen/arch/x86/hvm/svm/svm.c:_svm_cpu_up`, `xen/arch/x86/include/asm/spec_ctrl.h:init_shadow_spec_ctrl_state`, `xen/drivers/passthrough/amd/iommu_init.c:amd_sp5100_erratum28`: checked; no core-scoped runtime-toggled MSR race.
2. `xenidx.py query --tree r43 "write core-scoped MSR during CPU bringup racing with sibling runtime MSR toggle" -k 15`:
   - `xen/arch/x86/msr.c:guest_wrmsr`, `xen/arch/x86/hvm/hvm.c:hvm_msr_write_intercept`, `xen/arch/x86/hvm/svm/svm.c:svm_msr_write_intercept`, `svm_intercept_msr`: entry points for the guest side of this exact race.
   - `xen/arch/x86/cpu/mtrr/generic.c:mtrr_wrmsr` (`generic.c:259-267`): MTRRs are per-logical-CPU and updated under rendezvous/init, not a guest-toggled core-scoped MSR.
   - `xen/arch/x86/psr.c:mba_write_msr` (`psr.c:511-515`), `l3_cdp_write_msr` (`psr.c:461-468`): dom0 sysctl-only CAT/MBA COS writes, not guest-driven.
   - `vmx_msr_write_intercept`, `vmx_restore_guest_msrs`, `pv/emul-priv-op.c:write_msr`, `vpmu_do_msr`, `hvmemul_write_msr`, `monitor_enable_msr`, `viridian_synic_wrmsr`, `vmce_wrmsr`: thread-scoped or virtualized MSRs, no shared core-scoped MSR race with CPU bringup.

### Optional features, modes, and parameters depended on
- `smt` Xen command-line option (`opt_smt`): Qubes OS default is `smt=off`, appended by `qubes-vmm-xen/xen.spec.in:769-770,778-779` to `/boot/efi/EFI/qubes/xen.cfg` and `/etc/default/grub`. Guest cannot change it.
- `spec-ctrl=ssbd` (`opt_ssbd`): Xen default is `false` (`xen/arch/x86/spec_ctrl.c:59`); Qubes `qubes-vmm-xen/config:105` sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (leaves `opt_ssbd == false`). Guest cannot change it.
- `spec-ctrl=msr-sc` (`opt_msr_sc_hvm`): Xen default is enabled (`true` unless disabled on cmdline), allowing `amd_virt_spec_ctrl = true` (`spec_ctrl.c:2133-2135`) and exposing `X86_FEATURE_VIRT_SSBD` in HVM default CPU policy (`cpu-policy.c:895-896`). Guest cannot change the CPU policy.
- Hardware SSBD capability: depends on running on AMD Fam17h Zen1 (or Hygon Fam18h) lacking `X86_FEATURE_AMD_SSBD` and `X86_FEATURE_VIRT_SSBD` so Xen selects `amd_legacy_ssbd`. Guest cannot change host CPU capabilities.
- Runtime CPU online / SMT enable (`XENPF_cpu_online`, `XEN_SYSCTL_CPU_HOTPLUG_ONLINE`, `XEN_SYSCTL_CPU_HOTPLUG_SMT_ENABLE`, `XENPF_core_parking`): not performed automatically by Qubes OS defaults; requires dom0 admin action. Guest cannot invoke these hypercalls.

### Ratings
- `defect: high` — `amd_init_ssbd()` clearly violates `core_set_legacy_ssbd()`'s locking and refcount invariants on a core-scoped MSR, causing deterministic silent SSBD drop/desync and a direct `BUG_ON`/`panic` host crash under concurrent writes.
- `trigger under Qubes defaults: low` — Requires legacy-SSBD-only AMD Fam17h Zen1 / Hygon Fam18h hardware AND a dom0 runtime SMT-sibling online event (`xen-hptool smt-enable` or `cpu-online`), whereas Qubes OS ships `smt=off` by default and does not dynamically hot-online SMT siblings during normal operation.
