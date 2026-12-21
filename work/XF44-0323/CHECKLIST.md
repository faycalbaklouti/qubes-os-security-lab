# Bug-Class Checklist: X44-0323

Chunk: `xen/arch/x86/cpu/common.c:1-923`, `xen/arch/x86/cpu/hygon.c:1-98` (tree `r44`, 24 functions).

## a. Sizes, counts, and indices from a guest
- Checked `ctxt_switch_levelling()` (`common.c:152-196`) and `set_cpuid_faulting()` (`common.c:138-150`): the only guest-derived value is the 1-bit `next->arch.msrs->misc_features_enables.cpuid_faulting` flag (validated in `xen/arch/x86/msr.c:524-528`) and, on legacy masking hardware, PV `CR4.OSXSAVE` via `ctxt_switch_masking`.
- Checked all shift, division, and size calculations in boot/resume helpers: `setup_clear_cpu_cap()` (`common.c:54-85`) and `setup_force_cpu_cap()` (`common.c:87-103`) bounds (`FSCAPINTS`, `NCAPINTS`); CLFLUSH/CLZERO line-size capping and power-of-two guard in `early_cpu_init()` (`common.c:351-381`, `-128` fits in `int8_t`); `paddr_bits`/`vaddr_bits`/`hap_paddr_bits` clamping in `early_cpu_init()` (`common.c:419-432`); 5-bit shift masks and non-zero `x86_num_siblings` divisor in `detect_extended_topology()` (`common.c:660,688-712`); `x86_num_siblings > 1` check in `detect_ht()` (`common.c:737-756`); 4-bit `c->stepping` shift in `x86_match_cpu()` (`common.c:914`); `((ebx >> 8) & 0x3) + 1` non-zero divisor and `x86_max_cores <= 1` guard in `hygon_get_topology()` (`hygon.c:14-23`); `(1 << 27)` in `init_hygon()` (`hygon.c:88`).
- Leads: none.

## b. Guest-controlled array indices without nospec hardening
- Checked every array and pointer-offset indexing operation across `common.c` (`cleared_caps[i]`, `forced_caps[i]`, `x86_capability[i]`, `known_features[i]` at lines 75-81, 348-411, 490-587, 639; `x86_model_id[]`/`x86_vendor_id[]` at lines 232-245, 325-327, 467-469; `pcount[-1]`/`neg_size[-1]` at lines 376-377; `cpu_data + cpu` at line 803; static `x86_cpu_id` scan in `x86_match_cpu()` at line 906) and `hygon.c` (none).
- No array index in either file is derived from guest input.
- Leads: none.

## c. Guest memory double-fetch and guest handle copies
- Checked all 1,021 lines of `common.c` and `hygon.c` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and guest pointer dereferences.
- Neither file accesses guest memory or guest handles.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked per-CPU and shared state in post-boot paths:
  - `msr_misc_features` (`common.c:112,140-149`): per-CPU variable touched only on `this_cpu` in non-preemptive Xen hypervisor context; no IRQ/NMI/#MC handler invokes `ctxt_switch_levelling()` or `set_cpuid_faulting()`.
  - `ctxt_switch_levelling()` (`common.c:152-196`): called from `context_switch()` (`xen/arch/x86/domain.c:2213`), `guest_wrmsr()` (`msr.c:534`, `v == curr`), and PV `write_cr()` (`xen/arch/x86/pv/emul-priv-op.c:846`, `curr`). `next->arch.msrs` is guarded against NULL `next` (`common.c:154`) and idle vCPUs (`common.c:163`, where `arch.msrs` is `ZERO_BLOCK_PTR`), and is freed only in `complete_domain_destroy()` after RCU grace period and `sync_local_execstate()` (`xen/common/domain.c:1492-1503`).
  - `actual_cpu` (`common.c:110`) and `ctxt_switch_masking` (`common.c:113`): `__ro_after_init`.
  - `x86_match_cpu()` (`common.c:897-923`): read-only over `boot_cpu_data` and static const kernel tables.
  - `cpu_initialized` (`common.c:823,858,894`): atomic `cpumask_test_and_set_cpu` / `cpumask_clear_cpu` in SMP bringup/offline only.
  - S3 suspend/resume interaction with `msr_misc_features` and `curr_vcpu`: verified `freeze_domains()` -> `domain_pause()` -> `vcpu_sleep_sync()` -> `sync_vcpu_execstate()` flushes `curr_vcpu` to `idle_vcpu` before S3, and `recheck_cpu_features()` -> `identify_cpu()` -> `early_init_intel`/`early_init_amd` -> `ctxt_switch_levelling(NULL)` resynchronizes `msr_misc_features` and hardware MSR `0x140` to 0 on BSP and APs on resume.
- Leads: none.

## e. Reference counts
- Checked all 24 functions in `common.c` and `hygon.c` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, and grant reference operations.
- None exist in this chunk.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked early returns and error branches in `setup_clear_cpu_cap()` (`common.c:59-72`), `setup_force_cpu_cap()` (`common.c:89-96`, where `forced_caps` is set before checking `cleared_caps`, overridden by `&= ~cleared_caps[i]` in `identify_cpu()` at line 586), `probe_cpuid_faulting()` (`common.c:120-135`), `set_cpuid_faulting()` (`common.c:143-149`), `detect_extended_topology()` (`common.c:674-681`), `skinit_enable_intr()` (`common.c:833-835`), `cpu_init()` (`common.c:858-861`), and `hygon_get_topology()` (`hygon.c:14-15`).
- No error path leaves guest-exploitable half-updated state.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all loops and entry points across `common.c` and `hygon.c`.
- No hypercall handlers, continuations, or guest-controlled loop bounds exist in this chunk; all loops have fixed architectural or static-table bounds (and the `for (;;)` double-init stall at `common.c:860` is boot/hotplug-only).
- Leads: none.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic() paths
- Verified neither `common.c` nor `hygon.c` contains any `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls.
- Checked `wrmsrl(MSR_INTEL_MISC_FEATURES_ENABLES, val)` in `set_cpuid_faulting()` (`common.c:148`): only bit 0 is toggled via XOR on hosts where `probe_cpuid_faulting()` succeeded (`cpu_has_cpuid_faulting`).
- Checked `amd_set_cpuid_user_dis()` (`xen/arch/x86/cpu/amd.c:306-318`) invoked at `common.c:189`: gated by `boot_cpu_has(X86_FEATURE_CPUID_USER_DIS)`, toggles only bit 35 of `MSR_K8_HWCR`.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked `common.c` and `hygon.c` for guest output structures or copies.
- Neither file copies structures to guests; `reset_cpuinfo()` (`common.c:441-455`) initializes internal host `cpuinfo_x86` state only.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- Verified `CONFIG_PV32` is disabled in Qubes `xen/.config`; no compat translation exists in this chunk.
- Checked PV vs HVM/PVH handling in `ctxt_switch_levelling()` (`common.c:179-190`): untrusted PV domains (including PV64 stub domains) always have `enable_cpuid_faulting = true` (`is_pv_domain(nextd)` short-circuit, with `opt_dom0_cpuid_faulting = true` for dom0 too); HVM/PVH domains follow their own `next->arch.msrs->misc_features_enables.cpuid_faulting` bit; switching to any other domain resets the hardware bit for that domain.
- Cross-file note (outside X44-0323): on AMD hosts with `X86_FEATURE_CPUID_USER_DIS` (`cpu_has_cpuid_faulting == false`), `guest_wrmsr()` at `xen/arch/x86/msr.c:532` gates its `ctxt_switch_levelling(v)` call on `cpu_has_cpuid_faulting` alone, so an HVM/PVH guest clearing `MSR_INTEL_MISC_FEATURES_ENABLES` does not update `MSR_K8_HWCR.CPUID_USER_DIS` until its next context switch. This affects only that guest's own CPL>0 `CPUID` handling and never crosses domain boundaries.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked all callers of every function in `common.c` and `hygon.c`.
- No privileged hypercall, sysctl, domctl, or platform_op handlers reside in this chunk; guest-reachable paths (`guest_wrmsr` on `0x140`, PV CR4 write, `context_switch`) update only the calling vCPU's CPUID-faulting/masking hardware state.
- Leads: none.

## l. Chunk XSA history
- Checked every XSA recorded in `xsa-history.tsv` against `r44` and upstream git history:
  - `XSA-44` (`SYSENTER`/`X86_FEATURE_SEP` on unknown/AMD/Hygon CPUs): `hygon.c:80` clears `X86_FEATURE_SEP`; `default_cpu` is no longer in `common.c`.
  - `XSA-173` (shadow superpage GFN width / `hap_paddr_bits`): `common.c:41,427-429` computes and bounds `hap_paddr_bits <= PADDR_BITS` (`CONFIG_SHADOW_PAGING` is also disabled in Qubes).
  - `XSA-244` and `XSA-260` (IST handling on PCPU bringup and `#DB` IST): `load_system_tables()` moved out of `common.c` to `traps-setup.c`; `cpu_init()` (`common.c:869-877`) resets `DR0..DR3`, `DR6`, `DR7`, and `PKRU`.
  - `XSA-254` and `XSA-297` (Spectre/Meltdown XPTI and MDS `MSR_ARCH_CAPABILITIES`): TSS layout moved to `traps-setup.c`; `early_cpu_init()` (`common.c:401-405`) and `identify_cpu()` (`common.c:558-562`) read `MSR_ARCH_CAPABILITIES` when `X86_FEATURE_ARCH_CAPS` is set, and `setup_doitm()` (`common.c:198-218,648`) enables DOITM under `CONFIG_DIT_DEFAULT=y`.
  - `XSA-407` (Zen2 Retbleed/BTC chickenbit in `hygon.c:47-51`): `amd_init_spectral_chicken()` remains intentionally commented out for Hygon pending vendor verification, while `xen/arch/x86/spec_ctrl.c:1064-1079` enables IBPB-on-entry for Hygon CPUs without `BTC_NO`. Checked AMD-only Family `0x17` chickenbits added later (`XSA-488` `amd_init_fp_cfg`, `XSA-490` `amd_check_bp_cfg`, `XSA-515` `zenbleed_use_chickenbit`) in `amd.c`: all are intentionally scoped to AMD Family `0x17` rather than unchecked MSR writes on Hygon Family `0x18`.
- Leads: none.
