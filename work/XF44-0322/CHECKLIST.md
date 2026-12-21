# Bug-Class Checklist — Chunk X44-0322

Files reviewed in `/srv/lanes/xenwave/trees/r44/`:
- `xen/arch/x86/cpu/amd.c:1-1375` (33 functions)
- `xen/arch/x86/cpu/centaur.c:1-61` (2 functions)

## Scope and Reachability Check (`scope.tsv`)

- `xen/arch/x86/cpu/centaur.c` (class `BOOT`): matches code. Both `init_centaur()` (`centaur.c:53-57`) and `init_c3()` (`centaur.c:19-51`) execute only via `identify_cpu()` during CPU bring-up or S3 resume on VIA/Centaur hardware.
- `xen/arch/x86/cpu/amd.c` (class `G`): class is right, but the reachability note in `scope.tsv` ("guest_wrmsr() calls amd_set_legacy_ssbd() (and with it core_set_legacy_ssbd()) ... and svm_ctxt_switch_from()/svm_ctxt_switch_to() call it on context switches; the rest is AMD CPU setup at boot") omits several runtime and guest-reachable paths:
  - `amd_ctxt_switch_masking()` (`amd.c:165-206`) and `wrmsr_amd()` (`amd.c:84-89`) are reached on context switches (`domain.c:2213`) and PV guest CR4 writes (`pv/emul-priv-op.c:846` -> `ctxt_switch_levelling()` at `common.c:195`), reachable by PV64 stub domains on pre-`CPUID_USER_DIS` AMD CPUs with masking MSRs.
  - `amd_set_cpuid_user_dis()` (`amd.c:306-318`) is reached via `ctxt_switch_levelling()` (`common.c:189` from `domain.c:2213`, `pv/emul-priv-op.c:846`, and `msr.c:534`) on AMD Zen 4+ CPUs with `X86_FEATURE_CPUID_USER_DIS` for PV stub domains and HVM/PVH guests writing `MSR_INTEL_MISC_FEATURES_ENABLES`.
  - `cpu_has_amd_erratum()` (`amd.c:324-363`) is reached directly from HVM/PVH/PV guests during FPU instruction emulation of `fsincos` (`xen/arch/x86/x86_emulate/fpu.c:136`), though the guest controls no arguments.
  - `set_legacy_ssbd()` (`amd.c:653-683`) is called from `core_set_legacy_ssbd()` (`amd.c:767,780`) on the `guest_wrmsr()` and SVM context-switch paths.
  - `init_amd()` and its callees (notably `amd_init_ssbd()` at `amd.c:1113`) also execute at runtime during S3 resume (`acpi/power.c:270,308`) and dom0-initiated CPU online (`XENPF_cpu_online`, `XEN_SYSCTL_LIVE_SMT`, `XENPF_core_parking`), and `amd_check_disable_c1e()`/`disable_c1e()` (`amd.c:389-410`) execute on dom0 ACPI `SMI_CMD` port I/O writes.

## Per-Class Pass

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked every integer arithmetic expression, shift, division, and array/MSR index in `amd.c` and `centaur.c`.
- Guest-influenced inputs in this chunk are all single booleans or single bits:
  - `amd_ctxt_switch_masking()` (`amd.c:181-183`): single bit `X86_CR4_OSXSAVE` from `next->arch.pv.ctrlreg[4]` clears bit 59 (`cpufeat_mask(X86_FEATURE_OSXSAVE) << 32`) of `MSR_K8_FEATURE_MASK`.
  - `amd_set_cpuid_user_dis()` (`amd.c:306-318`): `bool enable` toggles bit 35 (`K8_HWCR_CPUID_USER_DIS`) of `MSR_K8_HWCR`.
  - `amd_set_legacy_ssbd()` (`amd.c:784-804`), `core_set_legacy_ssbd()` (`amd.c:758-782`), `set_legacy_ssbd()` (`amd.c:653-683`): `bool enable` derived from `val & SPEC_CTRL_SSBD` (`msr.c:655`); `bit` is restricted to `{54, 33, 10}` (`1ull << bit`).
- Checked host-derived arithmetic in `amd_get_topology()` (`amd.c:447-470`: `bits` masked to `0..15`, `x86_num_siblings >= 1` before division), `amd_setup_legacy_ssbd()` (`amd.c:731-739`: `ApicIdSize` 0..15, `ssbd_max_cores` checked non-zero before `xzalloc_array`), `core_set_legacy_ssbd()` (`amd.c:771-774`: `phys_proc_id` and `cpu_core_id` are `unsigned int` checked `< AMD_FAM17H_MAX_SOCKETS` and `< ssbd_max_cores` before indexing `ssbd_ls_cfg`), `disable_c1_ramping()` (`amd.c:375-384`: `nr_nodes` in `1..8`, PCI dev `0x18 + node <= 0x1f`), `cpu_has_amd_erratum()` (`amd.c:333-359`: `osvw_id` from compile-time macros, checked `>= 0` and `< osvw_len`), `amd_parse_freq()` (`amd.c:494-510`: host P-state MSR only; line 500 divides by `((value >> 8) & 0x3f)` without zero check, but only runs on host hardware P-state MSRs with bit 63 set during CPU/cpufreq init), and `amd_check_erratum_1474()` (`amd.c:1360`: signed `s_time_t` subtraction `DAYS(1000) - tsc_ticks2ns(rdtsc())`).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing operations in both files: `next->arch.pv.ctrlreg[4]` (`amd.c:182`, constant index `4`), `ssbd_ls_cfg[i]` (`amd.c:744`, boot loop index), and `ssbd_ls_cfg[c->phys_proc_id * ssbd_max_cores + c->cpu_core_id]` (`amd.c:773-774`, host physical topology IDs from `current_cpu_data`, not guest-controlled).
- No guest-controlled array indices exist in `amd.c` or `centaur.c`.
- Leads produced: none.

### c. Guest memory access (double fetch, `copy_from_guest` / `copy_to_guest` / `__copy_*`, `guest_handle_okay`)
- Searched both files for any guest memory copy helpers or guest handle operations (`amd.c`, `centaur.c`).
- Neither file accesses guest memory directly or handles guest pointers.
- Leads produced: none.

### d. Locking (missing lock, lock ordering, RCU, vCPU/domain teardown races, UAF, shared-MSR concurrency)
- Checked `amd_ctxt_switch_masking()` (`amd.c:165-206`): reads `nextd->arch.pv.cpuidmasks` (allocated at `pv/domain.c:412`, freed at `pv/domain.c:387` after all vCPUs have exited CPUs) and updates per-CPU `this_cpu(cpuidmasks)` in non-preemptible hypervisor context.
- Checked `amd_set_cpuid_user_dis()` (`amd.c:306-318`): `MSR_K8_HWCR` bit 35 is per-thread and updated directly via `rdmsrl`/`wrmsrl` without stale caching.
- Checked `fam17_disable_c6()` (`amd.c:842-866`): uses `get_cpu_maps()` / `put_cpu_maps()` with `process_pending_softirqs()` around `smp_call_function()` to serialize against CPU hotplug; `fam17_c6_disabled = true` before IPI prevents recursive `smp_call_function()` in IRQ context.
- Checked core-scoped MSR writes in `amd_init_de_cfg()` (`amd.c:941-952`), `amd_init_fp_cfg()` (`amd.c:977-988`), and `amd_check_bp_cfg()` (`amd.c:1057-1068`): those MSRs are only written with monotonic OR masks (`val | new`) during CPU init/resume and never dynamically toggled by guests.
- Checked core-scoped `MSR_AMD64_LS_CFG` synchronization across `amd_init_ssbd()` (`amd.c:685-706`), `core_set_legacy_ssbd()` (`amd.c:758-782`), and `amd_set_legacy_ssbd()` (`amd.c:784-804`):
  - `core_set_legacy_ssbd()` acquires per-core `spin_lock_irqsave(&status->lock, flags)` (`amd.c:776`) to guard `status->count` and `set_legacy_ssbd()`. `spin_lock_irqsave` prevents deadlock against flush-IPI `__sync_local_execstate()` -> `svm_ctxt_switch_from()`.
  - `amd_init_ssbd()` (`amd.c:700`, called from `init_amd()` at `amd.c:1113` prior to `amd_get_topology()` at `amd.c:1221`, and from `init_hygon()` at `hygon.c:40`) calls `set_legacy_ssbd(c, opt_ssbd)` WITHOUT acquiring `ssbd_ls_cfg[core].lock` and WITHOUT checking `status->count`. During runtime SMT sibling online (`cpu_up()` via `XENPF_cpu_online`, `XEN_SYSCTL_LIVE_SMT`, or `XENPF_core_parking`), guests on the peer SMT sibling remain running and can concurrently execute `core_set_legacy_ssbd()`, causing both unlocked RMW/read-back races and refcount/hardware desync.
- Leads produced: `X44-0322-01`.

### e. Reference counts (page/domain/grant refs, core SSBD active-thread count)
- Neither file manipulates `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map counts.
- Checked `get_cpu_maps()` / `put_cpu_maps()` pairing in `fam17_disable_c6()` (`amd.c:857-860`): balanced on all paths.
- Checked `ssbd_ls_cfg[core].count` in `core_set_legacy_ssbd()` (`amd.c:777-780`) and `amd_set_legacy_ssbd()` (`amd.c:793-803`):
  - Within `amd_set_legacy_ssbd()` + `svm_ctxt_switch_from()`/`svm_ctxt_switch_to()` + `guest_wrmsr()`, `this_cpu(legacy_ssbd)` prevents duplicate increments/decrements, and `freeze_domains()` -> `domain_pause()` -> `vcpu_sleep_sync()` -> `sync_vcpu_execstate()` guarantees `count` returns to 0 before S3 suspend.
  - However, when `amd_init_ssbd()` (`amd.c:700`) runs during runtime SMT sibling `cpu_up()` with `opt_ssbd == false`, it clears hardware `MSR_AMD64_LS_CFG[10]` while `ssbd_ls_cfg[core].count` remains `1` (`per_cpu(legacy_ssbd, peer) == true`), desynchronizing the reference count from hardware state so subsequent transitions (`count == 1 -> 2`) fail to re-enable SSBD.
- Leads produced: `X44-0322-01`.

### f. Error paths that leave state half-updated
- Checked `_probe_mask_msr()` (`amd.c:96-107`): `hi` and `lo` are uninitialized on stack if `rdmsr_amd_safe()` faults, returning uninitialized bits into `cpuidmask_defaults`; boot-only `__init`, and every functional consumer gates on `levelling_caps & LCAP_*` (only set when both `rdmsr_amd_safe` and `wrmsr_amd_safe` succeed).
- Checked `amd_setup_legacy_ssbd()` (`amd.c:715-747`): returns `false` cleanly if `!ssbd_max_cores` or `!ssbd_ls_cfg`, preventing `spec_ctrl.c:2007` from setting `amd_virt_spec_ctrl`.
- Checked `amd_process_freq()` (`amd.c:548-592`): restores `MSR_AMD64_NB_CFG` unconditionally on exit from the `family < 0x17` block.
- Checked `amd_set_legacy_ssbd()` (`amd.c:784-804`): updates `this_cpu(legacy_ssbd) = enable` only after `wrmsr` or `core_set_legacy_ssbd` returns (and `core_set_legacy_ssbd` panics via `BUG_ON` if `set_legacy_ssbd` fails).
- Checked `amd_init_ssbd()` (`amd.c:700-705`): if `set_legacy_ssbd()` fails during concurrent `core_set_legacy_ssbd()` on a sibling, `amd_legacy_ssbd` is already true, triggering `panic()`.
- Leads produced: `X44-0322-01`.

### g. Hypercall continuations, preemption, unbounded loops
- Checked every loop in `amd.c` and `centaur.c`:
  - `cpu_has_amd_erratum()` (`amd.c:352`): bounded by compile-time 0-terminated `AMD_ERRATUM_*` macro lists (1–4 entries).
  - `disable_c1_ramping()` (`amd.c:377`): `nr_nodes <= 8`.
  - `amd_get_topology()` (`amd.c:450`): `bits` bounded by `log2(x86_max_cores) <= 8`.
  - `amd_process_freq()` (`amd.c:554` at most 2 iterations: retries once with `node = 0`; `amd.c:596` at most 8 iterations).
  - `amd_setup_legacy_ssbd()` (`amd.c:743`): boot-only `__init`, bounded by `ssbd_max_cores * 2`.
  - `fam17_disable_c6()` (`amd.c:857`): `while (!get_cpu_maps()) process_pending_softirqs();` — host timer callback only, yields softirqs while waiting for hotplug lock.
- No hypercall continuations or guest-bounded loops exist in this chunk.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Audited every single occurrence in `amd.c` (none in `centaur.c`):
  - `amd.c:508` (`ASSERT_UNREACHABLE()` in `amd_parse_freq()`): guarded by `c->family < 0x10 || c->family > 0x1A` at `amd.c:523` in its sole caller `amd_process_freq()`.
  - `amd.c:703` (`panic("CPU feature mismatch: no legacy SSBD\n")` in `amd_init_ssbd()`): reachable when `set_legacy_ssbd(c, opt_ssbd)` fails its read-back check during a concurrent `core_set_legacy_ssbd()` write by a guest on the peer SMT sibling during runtime `cpu_up()`.
  - `amd.c:764` (`BUG_ON(this_cpu(legacy_ssbd) == enable)` in `core_set_legacy_ssbd()`): guarded by `if (this_cpu(legacy_ssbd) == enable) return;` at `amd.c:793` in its sole caller `amd_set_legacy_ssbd()`.
  - `amd.c:767` (`BUG_ON(!set_legacy_ssbd(c, enable))` on single-sibling or non-Fam17h/18h CPUs): `amd_legacy_ssbd` was verified at boot and no peer sibling shares `MSR_AMD64_LS_CFG`.
  - `amd.c:771-772` (`BUG_ON(c->phys_proc_id >= AMD_FAM17H_MAX_SOCKETS)`, `BUG_ON(c->cpu_core_id >= ssbd_max_cores)`): on 1S/2S AMD Fam17h hardware, `phys_proc_id < 2` and `cpu_core_id < (1u << ApicIdSize) / x86_num_siblings == ssbd_max_cores`.
  - `amd.c:778` (`ASSERT(status->count <= c->x86_num_siblings)`): debug-only, preserved by per-CPU `legacy_ssbd` guard at `amd.c:793` (one increment per logical sibling).
  - `amd.c:780` (`BUG_ON(!set_legacy_ssbd(c, enable))` in `core_set_legacy_ssbd()`): reachable when `amd_init_ssbd()` on a coming-online SMT sibling races with `set_legacy_ssbd()`'s read-back verification (`amd.c:676-677`).
  - `amd.c:801` (`ASSERT_UNREACHABLE()` in `amd_set_legacy_ssbd()`): only reached if `cp->extd.virt_ssbd` is set while `!cpu_has_amd_ssbd && !cpu_has_virt_ssbd && !amd_legacy_ssbd`; `cpu-policy.c:788,800,889` and `spec_ctrl.c:2006-2008` prevent that combination.
  - `amd.c:1230` (`panic(...)` for AMD Erratum #121): boot-only, controlled by admin boot parameter `allow_unsafe`.
- Leads produced: `X44-0322-01`.

### i. Uninitialised data copied to a guest
- Neither file copies structures to guest memory.
- Checked `_probe_mask_msr()` (`amd.c:98-106`): uninitialized `hi`/`lo` on fault only flows into `cpuidmask_defaults` (not exposed to guests; `amd_init_levelling()` prints them only to host Xen dmesg when `opt_cpu_info` is set, and functional paths check `levelling_caps`).
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; cross-vCPU state
- No 32-bit compat handlers (`CONFIG_PV32` is disabled in Qubes `xen/.config`).
- Checked PV vs HVM/PVH handling across guest-reachable helpers:
  - `amd_ctxt_switch_masking()` (`amd.c:170,181`): properly distinguishes `is_pv_domain(nextd)` / `is_pv_vcpu(next)` from HVM/PVH and idle vCPUs (`!is_idle_vcpu(next)`).
  - `amd_set_cpuid_user_dis()` (`amd.c:306-318`): invoked via `common.c:189` for both PV and HVM/PVH domains according to `enable_cpuid_faulting`; note outside this chunk that `msr.c:532` only triggers immediate `ctxt_switch_levelling(v)` on `cpu_has_cpuid_faulting` rather than `X86_FEATURE_CPUID_USER_DIS`, while `hvm_vmexit_cpuid()` (`hvm.c:3502`) already enforces CPUID faulting in software.
  - `amd_set_legacy_ssbd()` (`amd.c:784-804`): `VIRT_SSBD` is exposed only in `hvm_max_cpu_policy` / `hvm_def_cpu_policy` (`cpu-policy.c:788,806,889`), never to PV domains, so only HVM/PVH guests reach `msr.c:655` and `svm_ctxt_switch_from/to()`.
  - Cross-CPU/sibling interaction: checked peer-SMT sibling state for `MSR_AMD64_LS_CFG` (`X44-0322-01`).
- Leads produced: `X44-0322-01`.

### k. XSM checks (stub domain / driver domain privilege checks)
- Neither `amd.c` nor `centaur.c` implements hypercalls or direct XSM checks (`CONFIG_XSM` is disabled under Qubes defaults).
- Verified caller privilege gates for every externally reachable function:
  - `amd_check_disable_c1e()` (`amd.c:405`): `svm.c:1090` gates registration on `is_hardware_domain(d)`; `pv/emul-priv-op.c:400,493` requires `admin_io_okay` or `ioports_access_permitted` for `acpi_smi_cmd` (dom0-only under Qubes defaults).
  - `amd_set_legacy_ssbd()` (`amd.c:784`): `msr.c:636` gates on `cp->extd.virt_ssbd` (per-domain CPU policy).
  - `amd_set_cpuid_user_dis()` (`amd.c:306`) and `amd_ctxt_switch_masking()` (`amd.c:165`): per-vCPU context switch and PV CR4 state; no cross-domain privilege boundary crossed.
- Leads produced: none.

### l. Historical XSA review (`xsa-history.tsv`)
Audited all 10 XSAs listed for `xen/arch/x86/cpu/amd.c` (`centaur.c` has no historical XSAs):
1. `XSA-9` (`3a07eef10062`, AMD Erratum #121): `init_amd()` (`amd.c:1227-1239`) + `domain.c:836`; intact.
2. `XSA-82` (`98162f256ee3`, AMD Erratum #793): `init_amd()` (`amd.c:1261-1268`) sets `MSR_AMD64_LS_CFG[15]` on every Fam16h CPU (model <= 0xf) on boot and S3 resume (Fam16h is non-SMT, no sibling race); intact.
3. `XSA-254` (`fe3ee5530a8d`, LFENCE dispatch serialising): reworked into `amd_init_de_cfg()` (`amd.c:920-921`) + `amd_init_lfence_dispatch()` (`amd.c:991-1017`); runs on BSP, APs, and S3 resume with fail-safe cap clearing; intact.
4. `XSA-402` (`062868a5a8b4`, CLFLUSH ordering): `init_amd()` (`amd.c:1139-1140`) forces `X86_BUG_CLFLUSH_MFENCE` on BSP when `!cpu_has_clflushopt`; intact.
5. `XSA-407` (`9deaf2d932f0`, Zen2 BTC chickenbit): `amd_init_spectral_chicken()` (`amd.c:818-827`) called from `init_amd()` (`amd.c:1116`) on BSP, APs, and S3 resume; intact.
6. `XSA-431` (`eda98ea87080`, Fam17h/18h legacy SSBD per-core counter underflow/overflow): added `this_cpu(legacy_ssbd)` in `amd_set_legacy_ssbd()` (`amd.c:793,803`) and `BUG_ON` in `core_set_legacy_ssbd()` (`amd.c:764`). Fix stops repeated-write counter corruption from `guest_wrmsr()`, but **did not synchronize `amd_init_ssbd()` (`amd.c:700`) with `ssbd_ls_cfg[core].lock` / `status->count`** during runtime SMT sibling `cpu_up()`, leaving a same-class core-shared `MSR_AMD64_LS_CFG` state-desync and crash bug (`X44-0322-01`).
7. `XSA-433` (`f91c5ea97067`, Zenbleed) & `XSA-515` (`0c5ec39d9106`, inverted condition in `zenbleed_use_chickenbit()`): `zenbleed_use_chickenbit()` (`amd.c:868-900`, patched by Qubes `0500-xsa515.patch`) + `amd_init_de_cfg()` (`amd.c:927-928`). Verified `microcode_update_one()` / `early_microcode_init()` run before `identify_cpu()` on BSP, APs, and S3 resume; revision table matches AMD fixed levels and defaults fail-safe to `is_zen2_uarch()`; intact.
8. `XSA-488` (`99912d346009`, AMD-SB-7053 / FP-DSS): `amd_init_fp_cfg()` (`amd.c:955-989`) sets `MSR_AMD64_FP_CFG[9]` on Fam17h Zen1 in `init_amd()` (`amd.c:1077`) on BSP, APs, and S3 resume (`FEATURESET_e8b` is populated before `init_amd()`, so `is_zen1_uarch()` is valid); intact. (Outside this chunk, `hygon.c` does not call `amd_init_fp_cfg()`.)
9. `XSA-490` (`8070bdfa7220`, AMD-SB-7052): `amd_check_bp_cfg()` (`amd.c:1019-1069`) sets `MSR_AMD64_BP_CFG[33]` on Fam17h Zen2 (plus Erratum 1485 bit 5 on Zen4 and `BP_CFG_SPEC_REDUCE` bit 4 when `SRSO_MSR_FIX && opt_bp_spec_reduce`) in `init_amd()` (`amd.c:1321`) on BSP, APs, and S3 resume; `opt_bp_spec_reduce` is `__ro_after_init` (`true` by default) and `FEATURESET_e21a` is populated before `init_amd()`; intact.
- Leads produced: `X44-0322-01`.
