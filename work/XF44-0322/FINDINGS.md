# Findings — Chunk X44-0322

## LEAD X44-0322-01 | xen/arch/x86/cpu/amd.c:700 | amd_init_ssbd() writes core-shared MSR_AMD64_LS_CFG without ssbd_ls_cfg lock or count check during runtime CPU online

### Path to the line
Two concurrent execution paths on SMT siblings of the same physical core (AMD Family 17h Zen 1 / Zen+ without `X86_FEATURE_AMD_SSBD`, or Hygon Family 18h) access the core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`):

1. **Guest path (SMT sibling 0, HVM/PVH qube)**:
   - HVM/PVH guest executes `WRMSR MSR_VIRT_SPEC_CTRL` (`0xc001011f`) (or is context-switched in/out with `virt_spec_ctrl.raw & SPEC_CTRL_SSBD` set):
   - `xen/arch/x86/msr.c:635-656` (`guest_wrmsr`) -> `xen/arch/x86/cpu/amd.c:784` (`amd_set_legacy_ssbd`) -> `xen/arch/x86/cpu/amd.c:799` (`core_set_legacy_ssbd`) -> `xen/arch/x86/cpu/amd.c:776-781` (locks `ssbd_ls_cfg[core].lock`, updates `status->count`, calls `set_legacy_ssbd(c, enable)` at `amd.c:780` under `BUG_ON`) -> `xen/arch/x86/cpu/amd.c:653-683` (`set_legacy_ssbd`).
   - Also reached on context switch via `xen/arch/x86/domain.c:2113,2137` -> `xen/arch/x86/hvm/svm/svm.c:888` (`svm_ctxt_switch_from`) / `svm.c:922` (`svm_ctxt_switch_to`) -> `amd_set_legacy_ssbd()`.

2. **Runtime CPU-online path (SMT sibling 1, dom0-initiated)**:
   - Dom0 calls `XENPF_cpu_online` (`xen/arch/x86/platform_hypercall.c:734-752` -> `cpu_up_helper` at `xen/arch/x86/smp.c:421-442`), `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:126,150` -> `cpu_up_helper` / `smt_up_down_helper`), or `XENPF_core_parking` (`xen/arch/x86/platform_hypercall.c:795-807` -> `xen/common/core_parking.c:201`).
   - Note that even when `smt=off` (`!opt_smt`), `cpu_up_helper()` (`xen/arch/x86/smp.c:424-439`) runs `cpu_up(cpu)` to completion before noticing `!opt_smt` and re-offlining the sibling with `-EPERM`.
   - `xen/common/cpu.c:151-170` (`cpu_up`, which does not pause domains) -> `xen/arch/x86/smpboot.c:1405` (`__cpu_up`) -> secondary CPU runs `start_secondary()` -> `xen/arch/x86/smpboot.c:207` (`smp_callin`) -> `xen/arch/x86/smpboot.c:110` (`smp_store_cpu_info`) -> `xen/arch/x86/cpu/common.c:457` (`identify_cpu`) -> `xen/arch/x86/cpu/amd.c:1071` (`init_amd`, or `hygon.c:31` `init_hygon`) -> `xen/arch/x86/cpu/amd.c:1113` (`amd_init_ssbd`, called before `amd_get_topology()` at `amd.c:1221`) -> `xen/arch/x86/cpu/amd.c:700` (`set_legacy_ssbd(c, opt_ssbd)`).

### What the attacker controls and what goes wrong
An untrusted HVM or PVH guest on sibling 0 controls the `SPEC_CTRL_SSBD` bit written to `MSR_VIRT_SPEC_CTRL` (`msr.c:649-655`) and can set it to `1` or toggle it rapidly between `0` and `1` at arbitrary times.

In `xen/arch/x86/cpu/amd.c:653-706`:
```c
static bool set_legacy_ssbd(const struct cpuinfo_x86 *c, bool enable)
{
...
	if (bit >= 0) {
		uint64_t val, mask = 1ull << bit;

		if (rdmsr_safe(MSR_AMD64_LS_CFG, &val) ||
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
...
	if (!set_legacy_ssbd(c, opt_ssbd)) {
		printk_once(XENLOG_ERR "No SSBD controls available\n");
		if (amd_legacy_ssbd)
			panic("CPU feature mismatch: no legacy SSBD\n");
	} else if (c == &boot_cpu_data)
		amd_legacy_ssbd = true;
}
```

And in `xen/arch/x86/cpu/amd.c:758-782`:
```c
static void core_set_legacy_ssbd(bool enable)
{
	const struct cpuinfo_x86 *c = &current_cpu_data;
	struct ssbd_ls_cfg *status;
	unsigned long flags;

	BUG_ON(this_cpu(legacy_ssbd) == enable);
...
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

`core_set_legacy_ssbd()` assumes all accesses to the core-scoped `MSR_AMD64_LS_CFG` bit 10 are serialized by `ssbd_ls_cfg[core].lock` and governed by `status->count`. `amd_init_ssbd()` violates both invariants: it calls `set_legacy_ssbd(c, opt_ssbd)` directly without locking `ssbd_ls_cfg[core].lock` and without checking `status->count` (and `init_amd()` calls `amd_init_ssbd()` at line 1113 before `amd_get_topology()` at line 1221 has even computed `c->phys_proc_id` and `c->cpu_core_id`).

Consequences (with default `opt_ssbd == false` on Fam17h/18h SMT hardware):
1. **Silent loss of hardware SSBD mitigation and refcount desync (`shown`)**: If sibling 0 is running an HVM/PVH guest with `VIRT_SPEC_CTRL.SSBD = 1`, `per_cpu(legacy_ssbd, sib0)` is `true`, `ssbd_ls_cfg[core].count` is `1`, and hardware `MSR_AMD64_LS_CFG[10]` is `1`. When sibling 1 runs `amd_init_ssbd()`, `set_legacy_ssbd(c, false)` unconditionally clears hardware bit 10 to `0` while `status->count` stays `1` and `per_cpu(legacy_ssbd, sib0)` stays `true`. Further `SSBD = 1` writes on sibling 0 return early at `amd.c:793`; if sibling 1 subsequently runs a guest requesting SSBD, `core_set_legacy_ssbd(true)` increments `status->count` from `1` to `2` (`!= 1`), skips `set_legacy_ssbd()` at `amd.c:779`, and leaves hardware SSBD disabled on both threads until both drop `status->count` to `0`.
2. **Host crash via `BUG_ON` or `panic` on concurrent guest toggle (`shown`)**: Because `set_legacy_ssbd()` performs an unlocked read-modify-write followed by a read-back verification `(val & mask) != (enable * mask)` (`amd.c:676-677`), concurrent execution of `core_set_legacy_ssbd(true)` on sibling 0 and `amd_init_ssbd()` (`enable = false`) on sibling 1 races on the core-shared MSR:
   - If sibling 1 writes `0` between sibling 0's `wrmsr_safe` (`1`) and `rdmsrl`, `set_legacy_ssbd()` returns `false` on sibling 0 and `BUG_ON(!set_legacy_ssbd(c, enable))` at `amd.c:780` crashes Xen.
   - If sibling 0 writes `1` between sibling 1's `wrmsr_safe` (`0`) and `rdmsrl`, `set_legacy_ssbd()` returns `false` on sibling 1 and `if (amd_legacy_ssbd) panic("CPU feature mismatch: no legacy SSBD\n")` at `amd.c:702-703` panics Xen.

### Preconditions under Qubes defaults
- Host CPU is AMD Family 17h Zen 1 / Zen+ (or Hygon Family 18h) with SMT capability (`x86_num_siblings > 1`) and without `X86_FEATURE_AMD_SSBD` (`MSR_SPEC_CTRL.SSBD`), so Xen sets `amd_legacy_ssbd = true` and `amd_virt_spec_ctrl = true` and exposes `X86_FEATURE_VIRT_SSBD` to HVM/PVH guests.
- `opt_ssbd` is `false` (default; Qubes `xen/.config` has `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`).
- An HVM or PVH guest (AppVM or driver domain) runs on sibling 0 of a core and sets/toggles `MSR_VIRT_SPEC_CTRL.SSBD`.
- Dom0 triggers runtime online of sibling 1 of that core via `XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug` (`xen-hptool smt-enable` / `cpu-online`), or `XENPF_core_parking`. Note: Qubes defaults add `smt=off` to GRUB/EFI (`qubes-vmm-xen/xen.spec.in:769-779`), so sibling threads are offline at boot and not brought online during normal unattended Qubes operation unless dom0 explicitly runs a hotplug/SMT-enable/core-parking operation. (S3 resume is not affected because `freeze_domains()` calls `domain_pause()` -> `vcpu_sleep_sync()` -> `sync_vcpu_execstate()`, dropping `status->count` to `0` before `disable_nonboot_cpus()`.)
- XSM is disabled (`# CONFIG_XSM is not set`); dummy policy restricts `XENPF_cpu_online` / `XEN_SYSCTL_cpu_hotplug` / `XENPF_core_parking` to dom0.
- Could not establish: whether any Qubes dom0 management tool or ACPI PAD firmware driver invokes `XENPF_core_parking` or `XENPF_cpu_online` automatically on AMD Family 17h systems (`unknown`).

### Decisive observation for a lab test
On an AMD Family 17h Zen 1 host (without `AMD_SSBD`, default `opt_ssbd=0`) running an HVM/PVH guest pinned to thread 0 of core K:
1. For the silent SSBD loss: have the guest set `MSR_VIRT_SPEC_CTRL` bit 2 (`SPEC_CTRL_SSBD`) to `1`, observe host `MSR_AMD64_LS_CFG` bit 10 is `1`, then have dom0 bring thread 1 of core K online (even with `smt=off`, `cpu_up_helper` executes `cpu_up` before re-offlining with `-EPERM`). Observe that immediately after `cpu_up`, `MSR_AMD64_LS_CFG` bit 10 reads `0` on core K while the guest on thread 0 still sees `MSR_VIRT_SPEC_CTRL == SPEC_CTRL_SSBD` and `ssbd_ls_cfg[K].count` remains `1`.
2. For the host crash: while the guest on thread 0 continuously alternates `MSR_VIRT_SPEC_CTRL` between `0` and `SPEC_CTRL_SSBD`, have dom0 online thread 1 of core K repeatedly; observe Xen crash at `amd.c:780` (`BUG_ON`) or `amd.c:703` (`panic("CPU feature mismatch: no legacy SSBD\n")`).

### Duplicate search
- Newest upstream `xen` (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `git blame -L 685,706 xen/arch/x86/cpu/amd.c` and `git log -L 685,805:xen/arch/x86/cpu/amd.c` show `amd_init_ssbd()` is unchanged since commit `f6cd15188e0` (2022-08-15); only `U` integer suffixes were added in `92ddcda17f` in `amd_setup_legacy_ssbd()`. Not fixed upstream.
- `xsa-history.tsv`: `XSA-431` (`eda98ea870`, 2023-03-22) fixed repeated guest writes underflowing/overflowing `ssbd_ls_cfg[core].count` by adding `this_cpu(legacy_ssbd)`, but did not touch `amd_init_ssbd()`. No XSA covers the `amd_init_ssbd()` vs `core_set_legacy_ssbd()` runtime CPU-online race.
- Tracker (`/srv/qubes-lab/tracker` on `aws`): grepping for `amd_init_ssbd`, `core_set_legacy_ssbd`, and `amd_set_legacy_ssbd` returned only `XEN-WAVE-SETUP-20261219` scope/chunk index files; no prior finding or advisory exists.

### Comparison with r43
`r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/cpu/amd.c:688-839`) has the identical code (`set_legacy_ssbd` at `:688-718`, `amd_init_ssbd` at `:720-741`, `amd_setup_legacy_ssbd` at `:750-782`, `core_set_legacy_ssbd` at `:793-817`, `amd_set_legacy_ssbd` at `:819-839`, and `init_amd` calling `amd_init_ssbd` before `amd_get_topology`).

### Variants
1. `xenidx.py similar r44:xen/arch/x86/cpu/amd.c:amd_init_ssbd -k 15`:
   - `amd.c:amd_set_legacy_ssbd`, `set_legacy_ssbd`, `amd_setup_legacy_ssbd`, `core_set_legacy_ssbd`: parts of the same legacy SSBD subsystem analyzed above.
   - `amd.c:amd_init_de_cfg` (`:902-953`), `amd_check_bp_cfg` (`:1019-1069`), `amd_init_spectral_chicken` (`:818-827`), `amd_init_fp_cfg` (`:955-989`): write core-scoped MSRs (`DE_CFG`, `BP_CFG`, `DE_CFG2`, `FP_CFG`) during `init_amd()`, but those MSRs are never toggled at runtime by guests and all threads compute the same monotonic `val | new` mask, so concurrent `cpu_up()` does not clear active guest bits or fail a read-back check.
   - `xen/arch/x86/cpu/hygon.c:init_hygon` (`:31-40`, caller of `amd_init_ssbd`): has the exact same bug because `init_hygon()` also calls `amd_init_ssbd(c)` at `hygon.c:40` prior to topology setup on Hygon Family 18h (which shares `ssbd_ls_cfg` with Fam 17h).
   - `xen/arch/x86/hvm/svm/svm.c:svm_init_erratum_383` (`:1435-1449`) and `_svm_cpu_up` (`:1509-1558`): monotonic OR of `MSR_AMD64_DC_CFG[47]` and per-CPU SVM MSR setup; not dynamically toggled by guests.
   - `xen/arch/x86/msr.c:msr_spec_ctrl_valid_bits`, `spec_ctrl.c:init_speculation_mitigations`, `spec_ctrl.c:srso_calculations`: read-only policy/boot calculation helpers; no shared runtime MSR race.
2. `xenidx.py query --tree r44 "CPU initialization writing core-scoped MSR without per-core lock racing with runtime guest MSR toggle" -k 15`:
   - Checked top hits (`msr.c:guest_wrmsr`, `vmx.c:vmx_msr_write_intercept`, `vpmu.c:vpmu_do_msr`, `pv/emul-priv-op.c:write_msr`, `mtrr/generic.c:mtrr_wrmsr`, `hvm.c:hvm_msr_write_intercept`): none of those write core-scoped `MSR_AMD64_LS_CFG` without locking; `guest_wrmsr` is the guest entry point into `amd_set_legacy_ssbd` (`msr.c:655`).

### Optional features, modes, and parameters
- `opt_ssbd` (`spec-ctrl=ssbd`): Qubes default is `false` (Xen default `bool __ro_after_init opt_ssbd;` in `xen/arch/x86/spec_ctrl.c:59`; Qubes `qubes-vmm-xen/config:105` sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`). Guest cannot change it.
- `opt_msr_sc_hvm` (`spec-ctrl=msr-sc-hvm`): Qubes default is `true` (`xen/arch/x86/spec_ctrl.c:26`, unchanged by Qubes `CONFIG_CMDLINE`). Guest cannot change it.
- Guest `VIRT_SSBD` (`CPUID 0x80000008.EBX[25]`): Qubes default is enabled for HVM/PVH guests on hosts without `AMD_SSBD` when `amd_legacy_ssbd && amd_setup_legacy_ssbd()` succeeds (`xen/arch/x86/spec_ctrl.c:2006-2008`, `xen/arch/x86/cpu-policy.c:788,889`). Guest cannot enable it if not in policy, but controls writes to `MSR_VIRT_SPEC_CTRL` when exposed.
- `opt_smt` (`smt=off`): Qubes default is `smt=off` (`qubes-vmm-xen/xen.spec.in:769-779` appends `smt=off` to `/boot/efi/EFI/qubes/xen.cfg` and `/etc/default/grub`). Guest cannot change it; dom0 can toggle it at runtime via `XEN_SYSCTL_cpu_hotplug` (`xen-hptool smt-enable`, `xen/arch/x86/sysctl.c:56`), and `XENPF_cpu_online` (`xen/arch/x86/smp.c:424-439`) still invokes `cpu_up()` -> `amd_init_ssbd()` before enforcing `!opt_smt`.
- `CONFIG_CORE_PARKING`: Qubes default is `y` (`xen/.config:44`). Triggered only by dom0 (`XENPF_core_parking`); whether Qubes dom0 invokes it automatically on AMD systems is `unknown`.
- Host CPU microarchitecture: requires AMD Family 17h Zen 1 / Zen+ (or Hygon Family 18h) lacking `X86_FEATURE_AMD_SSBD` (`MSR_SPEC_CTRL.SSBD`); Zen 2 with updated microcode and Zen 3/4/5 enumerate `AMD_SSBD` and bypass legacy SSBD entirely (`amd.c:690`, `msr.c:640`).

### Ratings
- `defect: high` — `amd_init_ssbd()` clearly violates the core-scoped `ssbd_ls_cfg` lock and refcount invariants on `MSR_AMD64_LS_CFG`, directly causing both deterministic silent SSBD disablement / refcount desync and a host `BUG_ON` / `panic` crash when racing with `core_set_legacy_ssbd()`.
- `trigger under Qubes defaults: low` — Although an untrusted HVM/PVH qube controls `MSR_VIRT_SPEC_CTRL` writes on sibling 0 on Zen 1 hosts, reaching `amd_init_ssbd()` at runtime requires a dom0-initiated CPU online event (`XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug`, or `XENPF_core_parking`), and Qubes OS disables SMT by default (`smt=off`).
