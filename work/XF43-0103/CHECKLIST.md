# Bug-Class Checklist — X43-0103 (`xen/arch/x86/cpu/common.c:1-1054`, tree `r43`)

Scope summary: 24 functions total (`built=yes`). Only 2 functions (`set_cpuid_faulting`, `ctxt_switch_levelling`) execute on guest-triggered paths (`guest_wrmsr` on `MSR_INTEL_MISC_FEATURES_ENABLES`, PV `write_cr` on CR4, and `context_switch`). The other 22 functions run only at host BSP boot, AP bringup, CPU hotplug/offlining, S3 suspend/resume, or first host idle C3+ entry (`x86_match_cpu` via `errata_c6_workaround`) with no guest-controlled input.

## a. Sizes, counts, and indices from a guest
- Checked `set_cpuid_faulting()` (`common.c:147-159`) and `ctxt_switch_levelling()` (`common.c:161-205`): neither accepts guest sizes, counts, or array indices. The only guest-derived inputs are the 1-bit `misc_features_enables.cpuid_faulting` flag (validated by `guest_wrmsr()` at `xen/arch/x86/msr.c:451-456`) and, on legacy masking hardware, PV `ctrlreg[4]` (`X86_CR4_OSXSAVE`, sanitized by `pv_fixup_guest_cr4()` at `xen/arch/x86/pv/emul-priv-op.c:839`).
- Checked host boot/init shift and array operations in `setup_clear_cpu_cap()` (`62-89`), `setup_force_cpu_cap()` (`91-103`), `early_cpu_init()` (`324-417`, `paddr_bits`/`vaddr_bits`/`hap_paddr_bits` clamps at `397-410`), `get_model_name()` (`232-259`, NUL termination at `x86_model_id[48]`), `detect_extended_topology()` (`660-717`), `detect_ht()` (`719-755`), `apicid_to_socket()` (`757-792`), and `load_system_tables()` (`826-941`): all consume host hardware CPUID/MSR values or compile-time constants.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Grepped `xen/arch/x86/cpu/common.c` and reviewed all array accesses (`cleared_caps`, `forced_caps`, `x86_capability`, `x86_model_id`, `tss->ist`, `tss_page->ist_ssp`, `idt_tables`, `cpu_data`). No array is indexed by a guest-controlled value; `set_cpuid_faulting()` and `ctxt_switch_levelling()` perform no array indexing at all.
- Leads: none.

## c. Guest memory reads / double fetches / guest handles
- Confirmed zero uses of `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest virtual/physical memory dereferences anywhere in `xen/arch/x86/cpu/common.c`.
- Leads: none.

## d. Locking, RCU, races with vCPU/domain teardown, and UAF
- `msr_misc_features` (`common.c:121,149-158`): per-CPU variable accessed solely on `this_cpu` in non-preemptive Xen context (`context_switch`, `guest_wrmsr` with `v == curr`, PV `write_cr` with `curr`, and CPU early init). No IRQ, NMI, or `#MC` handler invokes `ctxt_switch_levelling()` or `set_cpuid_faulting()`.
- `next->arch.msrs` dereference in `ctxt_switch_levelling()` (`common.c:192-193`): guarded by `nextd` non-NULL (`common.c:163,188`) and `is_idle_domain(nextd)` early return (`common.c:172-173`, avoiding idle vCPU `ZERO_BLOCK_PTR` set at `xen/arch/x86/domain.c:594`). For live non-idle vCPUs, `v->arch.msrs` is allocated before scheduling (`xen/arch/x86/msr.c:33-38`) and freed in `arch_vcpu_destroy()` only after domain teardown synchronization (`domain.c:625`).
- S3 suspend/resume and AP bringup: verified `freeze_domains()` (`xen/arch/x86/acpi/power.c:138-153`) pauses all domains and flushes `curr_vcpu` to idle before S3; on resume, `recheck_cpu_features()` -> `identify_cpu()` -> `early_init_intel()`/`early_init_amd()` -> `ctxt_switch_levelling(NULL)` resets hardware CPUID faulting and `this_cpu(msr_misc_features)` to 0 on BSP and APs (note: on APs and across S3, `per_cpu(msr_misc_features)` starts at 0 matching hardware reset value 0 for MSR `0x140`, so `set_cpuid_faulting` stays synchronized).
- `load_system_tables()` (`common.c:826-941`): writes `tss` and `ist_ssp` through `volatile` pointers so live NMI/`#MC` paths remain valid on instruction boundaries.
- Leads: none.

## e. Reference counts
- Checked the entire file for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant references: none exist in `xen/arch/x86/cpu/common.c`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked early returns and error branches in `setup_clear_cpu_cap()` (`67-78`), `setup_force_cpu_cap()` (`93-100`; sets `forced_caps` before logging a `cleared_caps` conflict, which `identify_cpu()` resolves at `573-574` because `&= ~cleared_caps[i]` runs after `|= forced_caps[i]`), `probe_cpuid_faulting()` (`129-140`), `set_cpuid_faulting()` (`152-158`; updates shadow only after `wrmsrl`), `ctxt_switch_levelling()` (`172-204`), `detect_extended_topology()` (`667-674`), `skinit_enable_intr()` (`951-953`), and `cpu_init()` (`976-979`).
- No guest-reachable path leaves hypervisor or vCPU state partially updated.
- Leads: none.

## g. Hypercall continuations and preemption
- No hypercall handlers, continuations, or guest-bounded loops exist in `xen/arch/x86/cpu/common.c`. The only loops are fixed-bound host boot/init loops (`FSCAPINTS`, `NCAPINTS`, 5-iteration `RDRAND` check, CPUID leaf `0xb` sub-leaf scan, static `x86_match_cpu` table scan, and `cpu_init` double-init trap).
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- No `ASSERT()`, `domain_crash()`, or `panic()` calls exist in `xen/arch/x86/cpu/common.c`.
- `load_system_tables()` has `BUILD_BUG_ON` checks (`916,938-939`) and one `BUG_ON(system_state != SYS_STATE_early_boot && (stack_bottom & 0xf))` (`940`), reachable only during host boot, AP bringup, or S3 wakeup.
- `wrmsrl(MSR_INTEL_MISC_FEATURES_ENABLES, val)` in `set_cpuid_faulting()` (`157`) cannot `#GP` because `ctxt_switch_levelling()` gates it on `cpu_has_cpuid_faulting` (set only after `probe_cpuid_faulting()` succeeded on `MSR_INTEL_MISC_FEATURES_ENABLES`) and only toggles architectural bit 0.
- Leads: none.

## i. Uninitialized data copied to a guest
- `xen/arch/x86/cpu/common.c` does not copy any structure to a guest. `identify_cpu()` zeroes `c->x86_capability` (`541`) and `get_model_name()` zero-pads `c->x86_model_id` through byte 48 (`244,254-255`).
- Leads: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `CONFIG_PV32` is disabled in Qubes `r43` (`# CONFIG_PV32 is not set`), so the `compat_gdt` branch in `load_system_tables()` (`920-923`) is compiled out.
- PV vs HVM/PVH in `ctxt_switch_levelling()` (`188-193`): untrusted PV domains (including PV64 stub domains under Qubes defaults) always get `enable_cpuid_faulting = true` (`!is_control_domain(nextd)` and `is_pv_domain(nextd)` both true; dom0 also gets `true` via `opt_dom0_cpuid_faulting = true`). HVM/PVH domains use their own `next->arch.msrs->misc_features_enables.cpuid_faulting` bit (note: `guest_wrmsr()` at `xen/arch/x86/msr.c:460`, outside this chunk, gates immediate `ctxt_switch_levelling(v)` on `cpu_has_cpuid_faulting` rather than `boot_cpu_has(X86_FEATURE_CPUID_USER_DIS)`, while `hvm_vmexit_cpuid()` at `xen/arch/x86/hvm/hvm.c:3529` already enforces guest CPUID faulting in software on VMEXIT so there is no cross-domain impact).
- No other vCPU's state is mutated; `ctxt_switch_levelling()` operates only on the current pCPU's hardware MSR and reads `next` (only `v == curr` in `guest_wrmsr`/`write_cr`, or the incoming vCPU in `context_switch`).
- Leads: none.

## k. XSM checks for stub domains and driver domains
- No XSM-governed hypercalls or privileged operations reside in `xen/arch/x86/cpu/common.c`. Under Qubes defaults (`CONFIG_XSM` disabled), untrusted PV stub domains and HVM/PVH driver domains cannot control `opt_dom0_cpuid_faulting`, cannot disable PV CPUID faulting (`is_pv_domain(nextd)` forces it on at `191`), and cannot trigger host boot/hotplug/S3 routines.
- Leads: none.

## l. Chunk XSA history (`xsa-history.tsv`)
- **XSA-44** (68a30a91bad2): PV/pagetable/cr handling; no residual issue in `cpu/common.c`.
- **XSA-173** (8b17648339ba): `paddr_bits`/`hap_paddr_bits` width tracking in `early_cpu_init()` (`397-410`) and clamping to `PADDR_BITS`; `CONFIG_SHADOW_PAGING` is disabled in Qubes `r43`, and the clamping remains intact (`398-407`).
- **XSA-244** (cc08c73c8c1f): IST handling during PCPU bringup; `load_system_tables()` uniformly populates `tss->ist[]` (`860-874`), loads GDT/IDT/TR (`926-928`), and calls `enable_each_ist(idt_tables[cpu])` (`931`) on every CPU bringup and S3 wakeup.
- **XSA-254** (da49e518d79c): Spectre/Meltdown mitigations; `tss_page` is page-aligned in its own 4K page (`traps.c:112`, XSA-297/7888440625) and `load_system_tables()` poisons unused IST and `ist_ssp` slots (`873-876,894,899-900`) and updates `MSR_INTERRUPT_SSP_TABLE` (`913`) for CET-SS (`CONFIG_XEN_SHSTK=y`).
- **XSA-260** (5d37af364dc1): `#DB` IST stack (`IST_DB`) is configured in both `tss->ist[IST_DB - 1]` (`862`), `ist_ssp[IST_DB]` (`897`), and `enable_each_ist()` (`931`).
- **XSA-297** (b205b6969f86): TSS-adjacent per-CPU data Meltdown leak; `load_system_tables()` uses the isolated `struct tss_page` (`835-838`), containing only `ist_ssp` and `tss64`.
- Verified no regressions of any prior XSA fix in `r43`'s `xen/arch/x86/cpu/common.c`.
- Leads: none.
