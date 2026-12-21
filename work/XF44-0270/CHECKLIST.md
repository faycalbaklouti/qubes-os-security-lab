# Bug-Class Checklist — X44-0270 (`xen/arch/x86/cpu/mcheck/mce_intel.c:1-1050`)

- **a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound):**
  - Checked guest-derived index calculation `unsigned int bank = msr - MSR_IA32_MC0_CTL2` in `vmce_intel_wrmsr` (`mce_intel.c:1008,1010`) and `vmce_intel_rdmsr` (`mce_intel.c:1022,1042`) against `GUEST_MC_BANK_NUM` (`xen/arch/x86/include/asm/mce.h:14`, value `2`) and caller bounds in `guest_rdmsr`/`guest_wrmsr` (`xen/arch/x86/msr.c:216-224,538-544`) and `mce_vendor_bank_msr` (`xen/arch/x86/cpu/mcheck/mce.h:142-151`). Unsigned subtraction wraps for `msr < 0x280`, which the unsigned check `bank < GUEST_MC_BANK_NUM` rejects architecturally; constant index `bank[1]` for `MSR_P5_MC_ADDR`/`MSR_P5_MC_TYPE` (`mce_intel.c:1031,1035`) is within `bank[2]`.
  - Checked host-only loops and bounds in `intel_get_extended_msr` (`mce_intel.c:185-186`), `intel_get_extended_msrs` (`mce_intel.c:216-220`), `do_cmci_discover` (`mce_intel.c:490,518-527`), `cmci_discover` (`mce_intel.c:545`), `clear_cmci` (`mce_intel.c:622`), `intel_init_mca` (`mce_intel.c:763,785`), and `intel_init_mce` (`mce_intel.c:828`).
  - Leads: none.

- **b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`, where Xen uses them for the same kind of index:**
  - Checked every array indexing site in `mce_intel.c` (`ext->mc_msr[ext->mc_msrs]` at `188-189`, `bank_map[0]` at `579-580`, `v->arch.vmce.bank[bank]` at `1012` and `1044`, `v->arch.vmce.bank[1]` at `1031` and `1035`).
  - Compared against Xen's MSR-derived guest array accesses in `xen/arch/x86/msr.c:360,674` (`msrs->dr_mask[array_index_nospec(...)]`) and `xen/arch/x86/hvm/hvm.c:3595,3602,3612` (`fixed_range_base`/`var_range_base[array_index_nospec(...)]`), with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in `xen/.config`.
  - Checked that `spin_lock(&cur->arch.vmce.lock)` (`vmce.c:178,311`) runs before `mce_vendor_bank_msr` (`mce.h:143`) and before `if ( bank < GUEST_MC_BANK_NUM )` in `vmce_intel_wrmsr` (`mce_intel.c:1010-1012`) and `vmce_intel_rdmsr` (`mce_intel.c:1042-1044`), and that neither function applies `array_index_nospec(bank, GUEST_MC_BANK_NUM)` or `evaluate_nospec()`.
  - Leads: `X44-0270-01`.

- **c. Guest memory double-fetch, check-then-use without private copy, and `copy_from_guest`/`copy_to_guest`/`guest_handle_okay`:**
  - Checked the entire file (`mce_intel.c:1-1050`) for any guest-memory copy or handle operations (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, `hvm_copy_*`, `raw_copy_*`). None exist in `mce_intel.c`; guest values enter `vmce_intel_wrmsr`/`vmce_intel_rdmsr` exclusively by value in CPU registers (`uint32_t msr`, `uint64_t val`).
  - Leads: none.

- **d. Locking, lock ordering, RCU, vCPU/domain teardown races, and use-after-free:**
  - Checked `v->arch.vmce.lock` acquisition in `vmce_rdmsr` (`vmce.c:178-225`), `vmce_wrmsr` (`vmce.c:311-348`), and `vcpu_fill_mc_msrs` (`vmce.c:444-455`) protecting `v->arch.vmce.bank[]` accessed at `mce_intel.c:1012,1031,1035,1044`, and confirmed `v == current` on all runtime calls (no cross-vCPU teardown race).
  - Checked host-only `cmci_discover_lock` (`mce_intel.c:483,543-549`) and per-CPU `no_cmci_banks`/`mce_banks_owned` lifecycle in `cpu_mcabank_alloc` (`mce_intel.c:913-931`), `cpu_mcabank_free` (`mce_intel.c:904-911`), `cpu_callback` (`mce_intel.c:933-957`), and `intel_mcheck_init` (`mce_intel.c:976,985-986`). Noted that `cpu_mcabank_free` does not NULL the freed per-CPU pointers on host CPU hotplug teardown (outside guest reachability).
  - Leads: none.

- **e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant counts):**
  - Checked the entire file (`mce_intel.c:1-1050`) for page, domain, or grant reference-count operations. None exist in `mce_intel.c`.
  - Leads: none.

- **f. Error paths leaving state half-updated:**
  - Checked `intel_get_extended_msrs` (`mce_intel.c:210-214`, sets `MCINFO_FLAGS_UNCOMPLETE` when `x86_mcinfo_reserve` returns NULL), `do_cmci_discover` (`mce_intel.c:499-517`, restores threshold bits when `CMCI_EN` does not stick), `cpu_mcabank_alloc` (`mce_intel.c:919-930`, frees both `cmci` and `owned` on `-ENOMEM`), `intel_init_thermal` (`mce_intel.c:121-161`), `intel_init_cmci` (`mce_intel.c:675-688`), `intel_init_ppin` (`mce_intel.c:867-901`), and `vmce_intel_rdmsr`/`vmce_intel_wrmsr` (`mce_intel.c:1006-1049`).
  - Checked `intel_mce_post_reset` (`mce_intel.c:809-817`): `mcheck_mca_logout` reserves `mctc` only on `errcnt++ == 0` (`mce.c:324-326`), so `mctc != NULL` implies `bs.errcnt > 0`.
  - Leads: none.

- **g. Hypercall continuations, preemption, and unbounded loops:**
  - Checked all loops in `mce_intel.c`: lines `216` (`11` iterations), `219` (`8` iterations), `545` (`per_cpu(nr_mce_banks, cpu)`), `622` (`per_cpu(nr_mce_banks, cpu)`), and `828` (`firstbank .. this_cpu(nr_mce_banks)`). None are guest-reachable or guest-bounded.
  - Checked `vmce_intel_wrmsr` (`1006-1017`) and `vmce_intel_rdmsr` (`1019-1049`): straight-line O(1) execution with no loops or hypercall continuations.
  - Leads: none.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths:**
  - Checked the entire file (`mce_intel.c:1-1050`) for `ASSERT`, `BUG`, `BUG_ON`, `panic`, and `domain_crash`. The only occurrence is `BUG()` at `mce_intel.c:977` inside `intel_mcheck_init` when `bsp` is true and early BSP boot allocation `cpu_mcabank_alloc(0)` fails; no guest can reach it.
  - Checked `vmce_intel_wrmsr`/`vmce_intel_rdmsr` (`1006-1049`): no `ASSERT`/`BUG`/`panic`/`domain_crash` calls.
  - Leads: none.

- **i. Uninitialised data copied to a guest (padding, partial structures):**
  - Checked `*val` outputs in `vmce_intel_rdmsr` (`mce_intel.c:1031,1035,1044`): `*val` is pre-zeroed in both `vmce_rdmsr` (`vmce.c:176`) and `bank_mce_rdmsr` (`vmce.c:97`) before `vmce_intel_rdmsr` is called, covering the `bank >= GUEST_MC_BANK_NUM` and `!(cp->x86_vendor & X86_VENDOR_INTEL)` paths; `v->arch.vmce.bank[]` is zero-initialised in `vmce_init_vcpu` (`vmce.c:56-57`).
  - Checked `intel_get_extended_msrs` (`mce_intel.c:209-222`): `x86_mcinfo_reserve` zeroes the full `struct mcinfo_extended` via `memset` (`mce.c:848`) and telemetry is dom0-only (`do_mca`).
  - Leads: none.

- **j. 32-bit compat translation, PV/HVM/PVH path differences, and state of other vCPUs:**
  - Checked entry paths into `vmce_intel_rdmsr`/`vmce_intel_wrmsr`: HVM/PVH (`hvm_msr_read_intercept` `hvm.c:3539`, `hvm_msr_write_intercept` `hvm.c:3673`) and PV64 (`priv_op_read_msr` `pv/emul-priv-op.c:903`, `priv_op_write_msr` `pv/emul-priv-op.c:1072`). `CONFIG_PV32` is disabled in `xen/.config`; 32-bit HVM guests supply `uint32_t msr` and 64-bit `val` without compat struct translation.
  - Checked non-`current` callers of `guest_rdmsr`/`guest_wrmsr` (`hvm.c:1427,1558`, `domctl.c:1190,1254`): their MSR whitelists exclude MCE MSRs, so `vmce_intel_rdmsr`/`vmce_intel_wrmsr` only operate on `current` (no other-vCPU state accessed).
  - Checked vendor policy asymmetry between `vmce_intel_rdmsr` (`mce_intel.c:1039`, checks `cp->x86_vendor & X86_VENDOR_INTEL`) and `vmce_intel_wrmsr` (`mce_intel.c:1006-1017`, omits the guest CPUID vendor check), and noted `vmce_intel_rdmsr` handles `MSR_P5_MC_ADDR`/`MSR_P5_MC_TYPE` before line `1039` to support Centaur/Shanghai (`vmce.c:142-145`).
  - Leads: none.

- **k. XSM checks for stub domains and driver domains:**
  - Checked `mce_intel.c` for privileged operations reachable by stub domains or driver domains. Host telemetry and MCE injection paths (`do_mca`, `mce.c:1362`) enforce `xsm_do_mca(XSM_PRIV)` before copying arguments. `vmce_intel_rdmsr` and `vmce_intel_wrmsr` operate strictly on the calling vCPU's own `v->arch.vmce` state and never access physical host MSRs.
  - Checked `dom0_vmce_enabled()` (`mce_intel.c:563,654`) in host CMCI paths: delivers `VIRQ_MCA` only to `hardware_domain` (`vmce.h:8-10`).
  - Leads: none.

- **l. Chunk XSA history and recurrence check:**
  - Checked `/srv/lanes/xenwave/xsa-history.tsv`: no recorded XSAs touched `xen/arch/x86/cpu/mcheck/mce_intel.c` (nor any other file in `xen/arch/x86/cpu/mcheck/`).
  - Cross-checked against Xen's general x86 Spectre v1 hardening pattern (`array_index_nospec` in `msr.c:360,674` and `hvm.c:3595-3612`), which matches the missing hardening in `vmce_intel_wrmsr` and `vmce_intel_rdmsr`.
  - Leads: `X44-0270-01`.
