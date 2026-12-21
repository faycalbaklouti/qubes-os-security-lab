# Bug-Class Checklist — X43-0102 (`xen/arch/x86/cpu/amd.c:1-1413`, tree `r43`)

All 32 functions and intervening static data/macros in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/cpu/amd.c` were audited against classes (a)-(l).

## (a) Sizes, counts, and indices from a guest
- Checked every array indexing, shift, division, and count operation across `amd.c`:
  - `get_cpuidmask()` (`amd.c:132-141`): parses boot-only `opt_famrev` (trusted Xen command line) with `ARRAY_SIZE(pre_canned)` bound.
  - `cpu_has_amd_erratum()` (`amd.c:419-445`): `osvw_id` and model-range arguments are compile-time `AMD_ERRATUM_*` constants (`asm/amd.h:128-142`); `osvw_id >= 0` and `osvw_id < osvw_len` checked before `MSR_AMD_OSVW_STATUS + (osvw_id >> 6)`.
  - `disable_c1_ramping()` (`amd.c:461-472`): `nr_nodes` masked to 1..8 (`& 0x07 + 1`), boot/CPU-init only.
  - `amd_get_topology()` (`amd.c:526-564`): `c->x86_num_siblings = ((ebx >> 8) & 0xff) + 1` is >= 1 before `c->x86_max_cores /= c->x86_num_siblings`; `bits` masked to 0..15.
  - `amd_log_freq()` (`amd.c:580-673`): `node` clamped to `0..7`, P-state loop `h` bounded to 5 or 8, `idx < h` checked before MSR offset.
  - `amd_setup_legacy_ssbd()` (`amd.c:766-779`): `ssbd_max_cores = (1u << MASK_EXTR(cpuid_ecx(0x80000008), 0xf000)) / boot_cpu_data.x86_num_siblings`; shift is 0..15, checked non-zero before `xzalloc_array(struct ssbd_ls_cfg, ssbd_max_cores * AMD_FAM17H_MAX_SOCKETS)`.
  - `core_set_legacy_ssbd()` (`amd.c:806-816`): `c->phys_proc_id` and `c->cpu_core_id` are `unsigned int` (`asm/cpufeature.h:38-39`), checked with `BUG_ON(c->phys_proc_id >= AMD_FAM17H_MAX_SOCKETS)` and `BUG_ON(c->cpu_core_id >= ssbd_max_cores)` before indexing `ssbd_ls_cfg[]`. `status->count` is incremented/decremented by 1 per logical CPU only after `amd_set_legacy_ssbd()` deduplicates via `this_cpu(legacy_ssbd)` (`amd.c:828,838`).
  - `set_legacy_ssbd()` (`amd.c:692-700`): `bit` is fixed to 54, 33, or 10 (`1ull << bit`).
  - `zenbleed_use_chickenbit()` (`amd.c:912-934`): compares `(uint8_t)curr_rev < fixed_rev` after switching on `curr_rev >> 8` (patched by `0500-xsa515.patch`).
- Leads produced: none.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `amd.c`:
  - `pre_canned[i]` (`amd.c:139-141`): boot-only `__init`, trusted cmdline.
  - `ssbd_ls_cfg[c->phys_proc_id * ssbd_max_cores + c->cpu_core_id]` (`amd.c:808-809`): indices come from host `current_cpu_data` topology fields, not guest-supplied values.
  - `this_cpu(...)` per-CPU variables (`cpuidmasks`, `legacy_ssbd`, `cpu_sig`): indexed by host `smp_processor_id()`, not guest-controlled.
- Leads produced: none.

## (c) Double fetch / guest memory copy helpers
- Searched `amd.c` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and guest pointer dereferences: none exist in this file. Guest inputs reach `amd.c` only as register-derived scalars (`bool enable` from `MSR_VIRT_SPEC_CTRL` write in `msr.c:583`, `next->arch.pv.ctrlreg[4]` bit in `amd.c:235`).
- Leads produced: none.

## (d) Locking, lock order, RCU, races with vCPU/domain/CPU lifecycle, UAF
- Checked all shared state and synchronization in `amd.c`:
  - `amd_ctxt_switch_masking()` (`amd.c:218-259`): reads `nextd->arch.pv.cpuidmasks` (allocated in `pv_domain_initialise` at `pv/domain.c:403`, freed only in `pv_domain_destroy` at `pv/domain.c:378` after all vCPUs have exited) and updates per-CPU `this_cpu(cpuidmasks)` in non-preemptive hypervisor context (never called from IRQ/NMI handlers).
  - `amd_set_cpuid_user_dis()` (`amd.c:392-404`): reads and writes thread-scoped `K8_HWCR_CPUID_USER_DIS` bit 35 in `MSR_K8_HWCR` directly without per-CPU cache.
  - `fam17_disable_c6()` (`amd.c:877-901`): uses `get_cpu_maps()` / `put_cpu_maps()` around `smp_call_function()` to serialize with CPU hotplug.
  - `amd_init_de_cfg()` (`amd.c:937-988`), `amd_init_fp_cfg()` (`amd.c:990-1024`), `amd_check_bp_cfg()` (`amd.c:1054-1104`), `amd_init_spectral_chicken()` (`amd.c:853-862`): write core-scoped MSRs (`DE_CFG`, `FP_CFG`, `BP_CFG`, `DE_CFG2`), each as the sole hypervisor writer to that MSR, only OR-ing constant bits to 1 (idempotent across SMT siblings; no runtime guest toggling).
  - `core_set_legacy_ssbd()` (`amd.c:793-817`) vs `amd_init_ssbd()` (`amd.c:720-741`): `core_set_legacy_ssbd()` serializes Fam17h/18h core-scoped `MSR_AMD64_LS_CFG` bit 10 toggles under `spin_lock_irqsave(&status->lock, flags)` and tracks active siblings in `status->count`, while `amd_init_ssbd()` calls `set_legacy_ssbd(c, opt_ssbd)` directly without taking `ssbd_ls_cfg[core].lock` or checking `status->count` during runtime SMT sibling `cpu_up()` (and `init_amd()` calls `amd_init_ssbd()` at `amd.c:1156` before `amd_get_topology()` at `amd.c:1263` computes `phys_proc_id`/`cpu_core_id`).
- Leads produced: `X43-0102-01`.

## (e) Reference counts (pages, domains, grants, internal counters)
- No page, domain, or grant reference counts are manipulated in `amd.c`.
- Checked internal reference counter `ssbd_ls_cfg[core].count` (`amd.c:745,812-814`):
  - Per-CPU deduplication in `amd_set_legacy_ssbd()` (`amd.c:828,838`) prevents repeated guest writes to `MSR_VIRT_SPEC_CTRL` from double-incrementing or underflowing `status->count` (XSA-431 fix verified intact).
  - `svm_ctxt_switch_from()` (`svm.c:921-925`) and `svm_ctxt_switch_to()` (`svm.c:955-959`) balance `this_cpu(legacy_ssbd)` and `status->count` across context switches, lazy-idle syncs (`sync_vcpu_execstate`), S3 freeze (`freeze_domains`), and CPU offline.
  - However, during runtime SMT sibling `cpu_up()`, `amd_init_ssbd()` clears hardware `MSR_AMD64_LS_CFG[10]` without consulting or holding the lock for `ssbd_ls_cfg[core].count`, desynchronizing hardware state from `status->count` (tracked under `X43-0102-01`).
- Leads produced: `X43-0102-01`.

## (f) Error paths leaving state half-updated
- Checked every error/fallback path in `amd.c`:
  - `_probe_mask_msr()` (`amd.c:151-162`): if `rdmsr_amd_safe` fails, `lo`/`hi` are not cleared, but `levelling_caps` does not get `caps` set; callers check `levelling_caps` before using `cpuidmask_defaults.*` (except boot info printk under `opt_cpu_info`). Note also a benign boot-log printk bug at `amd.c:205` (`(expected_levelling_cap ^ levelling_caps) & levelling_caps` always evaluates to 0).
  - `amd_setup_legacy_ssbd()` (`amd.c:750-782`): returns `false` cleanly on `ssbd_max_cores == 0` or `xzalloc_array` failure, leaving `amd_virt_spec_ctrl` false in `spec_ctrl.c:2134`.
  - `amd_set_legacy_ssbd()` (`amd.c:819-839`): updates `this_cpu(legacy_ssbd) = enable` only after `wrmsr()` / `core_set_legacy_ssbd()` returns.
  - `amd_init_lfence_dispatch()` (`amd.c:1026-1052`): fails closed (`setup_clear_cpu_cap`) if `rdmsr_safe(MSR_AMD64_DE_CFG)` faults or bit is unset.
- Leads produced: none.

## (g) Hypercall continuations and preemption
- No hypercall handlers, continuations, or guest-bounded loops exist in `amd.c`.
- Checked all loops in `amd.c`: `pre_canned` (8 entries, `__init`), `disable_c1_ramping` (<= 8 nodes, CPU init), `amd_get_topology` (<= 16 shifts, CPU init), `amd_log_freq` (<= 2 iterations on node fallback, <= 8 P-states, CPU init), `amd_setup_legacy_ssbd` (`ssbd_max_cores * 2`, `__init`), `fam17_disable_c6` (`while (!get_cpu_maps()) process_pending_softirqs()`, host timer only), `cpu_has_amd_erratum` (compile-time 0-terminated varargs list of 1-4 entries).
- Leads produced: none.

## (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Enumerated every crash/assert construct in `amd.c` (note `CONFIG_DEBUG` is off in Qubes `r43` `xen/.config`, so `ASSERT`/`ASSERT_UNREACHABLE` compile out):
  - `amd.c:738` (`amd_init_ssbd`): `if (amd_legacy_ssbd) panic("CPU feature mismatch: no legacy SSBD\n");` — reachable if concurrent guest `core_set_legacy_ssbd(true)` on sibling 0 races with `amd_init_ssbd()` (`enable = false`) on sibling 1 during runtime `cpu_up()`, failing read-back verification in `set_legacy_ssbd()` (`X43-0102-01`).
  - `amd.c:799` (`core_set_legacy_ssbd`): `BUG_ON(this_cpu(legacy_ssbd) == enable);` — guarded by `amd.c:828` in sole caller `amd_set_legacy_ssbd()`.
  - `amd.c:802` (`core_set_legacy_ssbd`): `BUG_ON(!set_legacy_ssbd(c, enable));` — non-SMT / Fam15h-16h path after boot probe succeeded.
  - `amd.c:806-807` (`core_set_legacy_ssbd`): `BUG_ON(c->phys_proc_id >= AMD_FAM17H_MAX_SOCKETS)` and `BUG_ON(c->cpu_core_id >= ssbd_max_cores)` — physical AMD Fam17h and Hygon Fam18h platforms are 1P/2P with `CoreId < (1 << ApicIdCoreIdSize) / x86_num_siblings`.
  - `amd.c:813` (`core_set_legacy_ssbd`): `ASSERT(status->count <= c->x86_num_siblings);` — debug-only, maintained by per-CPU `legacy_ssbd` deduplication.
  - `amd.c:815` (`core_set_legacy_ssbd`): `BUG_ON(!set_legacy_ssbd(c, enable));` — reachable when sibling 1's unlocked `amd_init_ssbd()` overwrites `MSR_AMD64_LS_CFG[10]` between `wrmsr_safe()` (`amd.c:709`) and `rdmsrl()` read-back (`amd.c:711`) during a guest-triggered `core_set_legacy_ssbd(true)` (`X43-0102-01`).
  - `amd.c:836` (`amd_set_legacy_ssbd`): `ASSERT_UNREACHABLE();` — prevented by `cpu-policy.c:794,806,895` and `spec_ctrl.c:2133-2135` guaranteeing `cpu_has_virt_ssbd || amd_legacy_ssbd` whenever `!cpu_has_amd_ssbd && cp->extd.virt_ssbd`.
  - `amd.c:1272` (`init_amd`): `panic(...)` on AMD Erratum #121 only when boot parameter `allow_unsafe` is negative.
- Leads produced: `X43-0102-01`.

## (i) Uninitialized data copied to a guest
- `amd.c` copies no structures or buffers to guest memory and returns no guest-visible structs. `rdmsr_amd_safe()` is boot/init-only and never returns values to guests.
- Leads produced: none.

## (j) 32-bit compat translation; PV vs HVM vs PVH paths; state of other vCPUs
- Verified PV vs HVM/PVH exposure of `X86_FEATURE_VIRT_SSBD` (`cpufeatureset.h:259` has `!` flag; `cpu-policy.c:648-747` never exposes `VIRT_SSBD` to PV max/default policy; only `calculate_hvm_max_policy`/`calculate_hvm_def_policy` at `cpu-policy.c:794,812,895` expose it). Therefore PV64 stubdomains cannot write `MSR_VIRT_SPEC_CTRL` and bypass SVM context switch restore.
- Verified PV64 stubdomain reachability to `amd_ctxt_switch_masking()` and `amd_set_cpuid_user_dis()` via `ctxt_switch_levelling()` (`domain.c:2147`, `pv/emul-priv-op.c:841`); PV32 is disabled in Qubes (`# CONFIG_PV32 is not set`).
- Verified cross-vCPU / cross-SMT-sibling interaction on core-scoped `MSR_AMD64_LS_CFG` between an HVM/PVH vCPU on sibling 0 and runtime `cpu_up()` on sibling 1 (`X43-0102-01`).
- Leads produced: `X43-0102-01`.

## (k) XSM checks for stub domains and driver domains
- XSM is off in Qubes defaults (`dummy.h` policy). Checked all privileged paths reaching `amd.c`:
  - `amd_check_disable_c1e()` (`amd.c:491-496`): HVM portio handler `acpi_c1e_quirk` is registered only for `is_hardware_domain(d)` (`svm.c:1126`); PV callers (`pv/emul-priv-op.c:396,488`) require `ioports_access_permitted(d, acpi_smi_cmd, acpi_smi_cmd)`, which neither PV64 stubdomains nor HVM driver domains possess.
  - `XENPF_cpu_online`, `XEN_SYSCTL_CPU_HOTPLUG_*`, `XENPF_core_parking`: dom0-only platform/sysctl hypercalls.
  - `MSR_K8_HWCR` / `MSR_AMD64_DE_CFG` guest accesses (`msr.c:242,587`, `pv/emul-priv-op.c:1105`): unprivileged domains cannot modify hardware MSRs.
- Leads produced: none.

## (l) Chunk XSA history check
Reviewed all 10 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/cpu/amd.c`:
- `XSA-9` (`3a07eef10062`, Erratum #121): `init_amd()` (`amd.c:1269-1281`) and `arch_domain_create()` (`domain.c:806-817`) still block DomU creation unless `allow_unsafe`.
- `XSA-82` (`98162f256ee3`, Fam16h Erratum #793): `init_amd()` (`amd.c:1303-1310`) sets `MSR_AMD64_LS_CFG[15]` unconditionally on every CPU bringup and S3 resume (`recheck_cpu_features(0)` -> `identify_cpu` -> `init_amd`). (Erratum #792 PCI Northbridge clear at `amd.c:1284-1301` is gated on `c == &boot_cpu_data`, which is a non-security DRAM-scrubber BIOS quirk.)
- `XSA-254` (`fe3ee5530a8d`, LFENCE dispatch serialization): consolidated into `amd_init_de_cfg()` (`amd.c:955-956`) + `amd_init_lfence_dispatch()` (`amd.c:1026-1052`), runs on boot/AP/S3 resume and fails closed to MFENCE on fault.
- `XSA-402` (`062868a5a8b4`, pre-CLFLUSHOPT ordering): `init_amd()` (`amd.c:1182-1183`) forces `X86_BUG_CLFLUSH_MFENCE` on BSP.
- `XSA-407` (`9deaf2d932f0`, Zen2 BTC/Retbleed chickenbit): `amd_init_spectral_chicken()` (`amd.c:853-862`, called from `init_amd()` at `amd.c:1158-1159`) sets `MSR_AMD64_DE_CFG2[1]` on Zen2 on BSP, AP bringup, and S3 resume.
- `XSA-431` (`eda98ea87080`, Fam17h/18h legacy SSBD counter underflow/overflow): `this_cpu(legacy_ssbd)` deduplication in `amd_set_legacy_ssbd()` (`amd.c:828,838`) and `BUG_ON` in `core_set_legacy_ssbd()` (`amd.c:799`) fix the repeated-write refcount bug, but left `amd_init_ssbd()` (`amd.c:720-741`) unsynchronized with `ssbd_ls_cfg[core].lock` and `status->count` during runtime SMT sibling online (`X43-0102-01`).
- `XSA-433` (`f91c5ea97067`, Zenbleed) & `XSA-515` (`0c5ec39d9106` / Qubes `0500-xsa515.patch`, inverted Zenbleed microcode comparison): verified `zenbleed_use_chickenbit()` (`amd.c:903-935`) in `r43` includes `return (uint8_t)curr_rev < fixed_rev;` with fail-safe `return is_zen2_uarch();` default, and `early_microcode_init()` / `microcode_update_one()` populate `this_cpu(cpu_sig).rev` before `identify_cpu()` on BSP boot (`setup.c:1327,1883`), AP bringup (`smpboot.c:374,391`), and S3 resume (`acpi/power.c:286,290`).
- `XSA-488` (`99912d346009`, AMD-SN-7053 / FP-DSS): `amd_init_fp_cfg()` (`amd.c:990-1024`, called from `init_amd()` at `amd.c:1113`) sets `MSR_AMD64_FP_CFG[9]` on bare-metal Zen1 on boot, AP bringup, and S3 resume.
- `XSA-490` (`8070bdfa7220`, AMD-SN-7052 / Zen2 OP Cache): `amd_check_bp_cfg()` (`amd.c:1054-1104`, called from `init_amd()` at `amd.c:1363`) sets `MSR_AMD64_BP_CFG[33]` (`1UL << 33`) on bare-metal Zen2 on boot, AP bringup, and S3 resume.
- Leads produced: `X43-0102-01`.
