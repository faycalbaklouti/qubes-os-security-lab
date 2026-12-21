# Bug-Class Checklist for Chunk X44-0263

Files reviewed in full (`r44`, byte-identical to newest upstream Xen `/srv/qubes-lab/repos/xen` commit `119f9b8f47`):
- `xen/arch/x86/acpi/cpuidle_menu.c:1-301` (7 functions; 5 re-classed `G`, 2 `D0`)
- `xen/arch/x86/acpi/power.c:1-497` (11 functions; 1 re-classed `BOOT`, 10 `D0`)

## Checklist (`a` through `l`)

- **a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound):**
  - Checked `cpuidle_menu.c`:
    - `which_bucket(unsigned int duration)` (`117-132`): monotonic unsigned thresholds return literal constants `0..5`, strictly `< BUCKETS (6)`.
    - `get_sleep_length_us()` (`177-186`): `this_cpu(timer_deadline)` is either `0` or in `[now + timer_slop, STIME_MAX]` (`xen/common/timer.c:534-535`), so `timer_deadline - NOW()` cannot overflow `int64_t`. `(us >> 32)` clamps negative and `> UINT_MAX` deltas to `(unsigned int)-2000`.
    - `avg_intr_interval_us()` (`147-175`): `duration` is a 64-bit EMA over nanosecond uptime (`DECAY = 4`, safe for decades of uptime); `irq_sum` uses wrap-safe `unsigned int` differences; `if (irq_sum == 0)` (`161`) prevents division by zero, and `irq_sum >= 1` promoted to `s_time_t` prevents `INT64_MIN / -1` overflow at line 165.
    - `menu_select()` (`188-238`): `data->bucket` is in `0..5`; `data->latency_factor` (`u64`) decays against `u32 measured_us` (`<= UINT_MAX`); `data->correction_factor[bucket]` (`u64`) has fixed-point bound `<= 4 * RESOLUTION * (MAX_INTERESTING - 1) = 204,795,904`, so `expected_us * correction_factor` (`u64`, `<= 8.8e17`) + `2048` in `DIV_ROUND` (`217-219`) cannot overflow `uint64_t`. Loop `i < power->count` (`222`) is bounded by `ACPI_PROCESSOR_MAX_POWER (12)` from dom0 `set_cx_pminfo` or static `mwait-idle.c` tables.
    - `menu_reflect()` (`240-276`): `if (data->measured_us > data->exit_us)` (`251`) prevents unsigned underflow; `if (data->expected_us > 0 && data->measured_us < MAX_INTERESTING)` (`260`) prevents divide-by-zero and bounds `RESOLUTION * data->measured_us < 1024 * 50000 = 51,200,000 < UINT_MAX`.
  - Checked `power.c`: no guest inputs; `acpi_enter_sleep` (`332-336`) checks `PAGE_OFFSET(acpi_sinfo.wakeup_vector) <= PAGE_SIZE - acpi_sinfo.vector_width / 8` before `acpi_sleep_prepare` (`155-166`) writes to the single `FIX_ACPI_END` fixmap page; `val_a`/`val_b` checked against `ACPI_SLEEP_TYPE_MAX` (`347-349`); `state` checked in `(ACPI_STATE_S0, ACPI_S_STATES_MAX]` (`178`).
  - Finding: none.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked `cpuidle_menu.c`: `data->correction_factor[data->bucket]` (`213, 214, 218, 257, 275`) uses `data->bucket` returned from `which_bucket()` via 5 comparisons returning literal constants `0..5` (never an attacker-scaled array index). `power->states[i]` (`224`) iterates `1..power->count-1` over trusted dom0/static C-state tables.
  - Checked `power.c`: no array indexing on guest inputs.
  - Finding: none.

- **c. Guest memory double-fetch or unchecked `copy_from_guest` / `copy_to_guest`:**
  - Checked both files: neither `cpuidle_menu.c` nor `power.c` accesses guest memory directly (`do_platform_op` copies `struct xen_platform_op` into stack local `curop` at `platform_hypercall.c:248` before `xsm_platform_op(XSM_PRIV)` at `254` and `acpi_enter_sleep(&op->u.enter_acpi_sleep)` at `502`).
  - Finding: none.

- **d. Locking, RCU, races with vCPU/domain teardown, use-after-free:**
  - Checked `cpuidle_menu.c`: `menu_select`, `menu_reflect`, `avg_intr_interval_us`, `get_sleep_length_us`, and `which_bucket` access only `this_cpu(menu_devices)` on the local pCPU in idle context. Note (dom0-only non-security): `set_cx_pminfo` (`cpu_idle.c:1402`) calls `menu_enable_device` (`memset`) on another online CPU without locking when dom0 re-submits ACPI `_CST` data (`XENPF_set_processor_pminfo`), though only dom0 can call it and `menu_reflect` uses `expected_us` in one basic block.
  - Checked `power.c`: `enter_state` serializes suspend/resume with `spin_trylock(&pm_lock)` (`181`), freezes domains (`191`), disables the scheduler (`192`), offlines all APs (`196`), and disables IRQs (`212`) before device suspend and hardware sleep. Note (dom0-only non-security): `acpi_enter_sleep` writes global `acpi_sinfo` under `xenpf_lock` before returning from `continue_hypercall_on_cpu(0, enter_state_helper, &acpi_sinfo)`, after which `xenpf_lock` is released before `enter_state` takes `pm_lock`; only concurrent dom0 `XENPF_enter_acpi_sleep` calls can race on `acpi_sinfo`, with no memory corruption.
  - Finding: none.

- **e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grants):**
  - Checked both files: neither manipulates page, domain, or grant reference counts.
  - Finding: none.

- **f. Error paths leaving state half-updated:**
  - Checked `cpuidle_menu.c`: no error paths.
  - Checked `power.c`:
    - `device_power_down()` (`89-110`) returns the exact last saved stage (`SAVED_NONE`..`SAVED_IOMMU`) and `device_power_up()` (`112-141`) unwinds in exact reverse order (`lapic`, `iommu`, `ioapic`, `i8259A`, `time`, `console`).
    - `enter_state()` on `disable_nonboot_cpus()` failure (`196-200`) jumps to `enable_cpu:` (re-enables APs, adjusts IOMMU affinities, zaps DMAR, re-enables scheduler, thaws domains, restores `SYS_STATE_active`, unlocks `pm_lock`).
    - `enter_state()` on `device_power_down()` failure (`215-224`) calls `device_power_up(error)`, re-enables console/watchdog, and jumps to `done:` (re-enables spin debug/IRQs, calls `hvm_cpu_up()`, `mwait_idle_resume()`, `cpufreq_add_cpu(0)`, then falls through to `enable_cpu:`), occurring before `ci->scf &= ~SCF_IST_MASK` (`230`).
  - Finding: none.

- **g. Hypercall continuations and preemption:**
  - Checked `cpuidle_menu.c`: not on a hypercall path.
  - Checked `power.c`: `acpi_enter_sleep` (`381`) invokes `continue_hypercall_on_cpu(0, enter_state_helper, &acpi_sinfo)` with static global `&acpi_sinfo`, gated to dom0 (`XSM_PRIV`). No guest-controlled loop or counter.
  - Finding: none.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  - Checked `cpuidle_menu.c`: no `ASSERT`/`BUG`/`panic` statements.
  - Checked `power.c`: `BUG()` in `device_power_up` default (`138`, unreachable enum); `BUG_ON` invariants in `enter_state` (`184-186`) and `hvm_cpu_up()` failure (`301-302`); `panic()` on missing CPU features after resume (`270-271`) — all dom0-only S3/S5 paths.
  - Finding: none.

- **i. Uninitialized data copied to a guest:**
  - Checked both files: neither copies data to any guest buffer (`menu_get_trace_data` writes `expected_us`/`predicted_us` to stack trace variables, and tracebuffers are compiled out in Qubes).
  - Finding: none.

- **j. 32-bit compat translation, PV vs HVM vs PVH differences, other vCPU state:**
  - Checked `cpuidle_menu.c`: idle loop runs identically regardless of PV/HVM/PVH.
  - Checked `power.c`: `CHECK_pf_enter_acpi_sleep` (`xen/arch/x86/x86_64/platform_hypercall.c:39`) verifies layout identity between native and compat `xenpf_enter_acpi_sleep`, and `compat_platform_op` enforces `xsm_platform_op(XSM_PRIV)` before dispatch (`CONFIG_PV32` is also off in Qubes).
  - Finding: none.

- **k. XSM checks (stub domain / driver domain access):**
  - Checked `xen/arch/x86/platform_hypercall.c:254` and `xen/include/xsm/dummy.h:97-100, 606-610`: `xsm_platform_op(XSM_PRIV, op->cmd)` requires `is_control_domain(current->domain)`. Neither HVM/PVH qubes, PV stub domains, nor PCI driver domains can reach `acpi_enter_sleep` or `set_cx_pminfo` (`menu_enable_device`).
  - Finding: none.

- **l. Chunk's XSA history (`XSA-320`, `XSA-377`, `XSA-407`, `XSA-455` on `power.c`):**
  - Verified all four XSA fix sites in `enter_state()` (`power.c:230, 266-283`) and audited BSP S3 resume mitigation restoration against `start_secondary()` (`smpboot.c:328-415`), `identify_cpu()` (`cpu/common.c:480-650`), `init_amd()` (`cpu/amd.c:1071-1330`), `init_intel()` (`cpu/intel.c:622-650`), `spec_ctrl.c`, `tsx.c`, `xstate.c`, `traps-setup.c`, `wakeup.S`, and `wakeup_prot.S`:
    - `wakeup.S` restores `trampoline_misc_enable_off`, `MSR_IA32_CR_PAT`, `MSR_EFER`, CR0/CR3/CR4.PAE.
    - `wakeup_prot.S` calls `percpu_early_traps_init()` (GDT/IDT/TSS/FRED/`MSR_ISST`/`MSR_PL0_SSP`), restores `MSR_S_CET`, `CR4.CET`, shadow stack SSP, `mmu_cr4_features` (SMEP/SMAP/UMIP/PKE/PKS/FSGSBASE/MCE), and `mtrr_bp_restore()`.
    - `enter_state()` restores `MSR_EFER` (`252`), devices (`254`), MCE (`256`), microcode (`266`), `tsx_init()` (`268`, XSA-377), `recheck_cpu_features(0)` (`270`, calls `identify_cpu()` -> `ctxt_switch_levelling(NULL)` syncing `msr_misc_features`, `setup_doitm()`, `xstate_init()` resetting `xcr0`/`xss`, and on AMD `amd_init_de_cfg()` [LFENCE/Zenbleed], `amd_init_fp_cfg()` [FP-DSS], `amd_init_ssbd()`, `amd_init_spectral_chicken()`, `amd_check_bp_cfg()` [SRSO/SB-7052/Erratum 1485]), `ci->scf |= (default_scf & SCF_IST_MASK)` (`274`, XSA-407/455), `MSR_SPEC_CTRL` + `ci->last_spec_ctrl` (`276-280`), `update_mcu_opt_ctrl()` (`282`, XSA-320), `update_pb_opt_ctrl()` (`283`), `wrpkrs_and_cache(0)` (`291-292`), `percpu_traps_init()` (`295`, SYSCALL/SYSENTER/LBR), `hvm_cpu_up()` (`301`, VMXON/SVM), and `mwait_idle_resume()` (`303`).
    - Non-security functional observation (not a lead): per-CPU `this_cpu(tsc_aux)` cache (`xen/arch/x86/msr.c:31`, `include/asm/msr.h:149-158`) is not reset on S3 resume (BSP or APs), so after S3 hardware resets `MSR_TSC_AUX` to 0, a vCPU whose `v->arch.msrs->tsc_aux` equals the stale per-CPU cache skips `wrmsrns(MSR_TSC_AUX, ...)` and observes `0` via `RDTSCP`/`RDPID` until another `tsc_aux` value runs on that pCPU. Because hardware resets `MSR_TSC_AUX` to `0`, this cannot leak another domain's value, corrupt memory, or break isolation; it is a dom0-S3 functional bug only.
  - Finding: none.
