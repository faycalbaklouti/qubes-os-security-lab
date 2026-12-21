# Bug-class checklist for chunk X43-0112 (`xen/arch/x86/spec_ctrl.c:1474-2661`, tree `r43`)

Checked every function in chunk `X43-0112` against items a-l of METHOD step 4 (`XEN-FINDER.template.md`).

- **a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, upper bounds):**
  - Checked all 11 functions. None accept guest-supplied sizes, counts, or indices.
  - Checked integer arithmetic and shifts: `curr_rev >> 8` (`tsa_sq_l1_calculations:1596`) uses `unsigned int curr_rev`; `1u << SVM_FEATURE_SPEC_CTRL` (`init_speculation_mitigations:2128`, bit 20) uses `1u`; `d->arch.scf` (`spec_ctrl_init_domain:1991-1995`) is `uint8_t` holding `SCF_DOM_MASK` (`0x68`, fits in 8 bits); `opt_ibpb_alt` (`bool`) passed to `set_in_pb_opt_ctrl(PB_OPT_IBPB_ALT, opt_ibpb_alt)` (`spec_ctrl.c:2644`) matches bit 0 (`PB_OPT_IBPB_ALT = 1ULL << 0`). No overflows, truncations, or signedness bugs.
- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - No array indexing exists in lines `1474-2661`. `is_iommu_enabled(d)` called in `spec_ctrl_init_domain:1983` already wraps `d->options & XEN_DOMCTL_CDF_iommu` in `evaluate_nospec()` (`xen/include/xen/sched.h:1202`).
- **c. Guest memory double-fetch / `copy_from_guest` / `copy_to_guest`:**
  - None of the 11 functions access guest memory or guest handles.
- **d. Locking, RCU, races with vCPU/domain teardown, UAF:**
  - The 9 active `__init` functions run single-threaded on the BSP during early boot (`__start_xen()` at `setup.c:1923`) before SMP bringup (`setup.c:1966`) and before any domains exist.
  - `spec_ctrl_init_domain(d)` runs during `arch_domain_create()` (`domain.c:907`) before `d` is inserted into `domain_list` or any vCPU is created, reading only `d->options`/`d->domain_id` and `__ro_after_init` boot globals. No locking or lifetime races.
  - Note: cross-CPU BSP-vs-AP initialization order mismatch (`init_shadow_spec_ctrl_state()` at `:2280` before `bhi_calculations()` at `:2546`) leaves CPU 0's `cpu_info.xen_spec_ctrl` permanently stale without `SPEC_CTRL_BHI_DIS_S` (`LEAD X43-0112-01`).
- **e. Reference counts:**
  - No page, domain, RCU, or grant reference counts are acquired or released in this chunk.
- **f. Error paths leaving state half-updated:**
  - Checked all early returns (`rfds_calculations`, `tsa_sq_l1_calculations`, `tsa_fill_calculations`, `gds_calculations` firmware-bug taint at `:1741`, `bhi_calculations`, `its_calculations`). Each returns cleanly or taints without leaving partial state.
  - In `init_speculation_mitigations()`, `bsp_delay_spec_ctrl` (`:2623-2639`) sets `info->shadow_spec_ctrl = 0`, `barrier()`, `info->scf |= SCF_use_shadow`, `barrier()`, `wrmsrl(MSR_SPEC_CTRL, 0)` before `setup.c:2056-2062` clears `SCF_use_shadow` and restores `MSR_SPEC_CTRL`; ordering is safe against ISTs, though `info->xen_spec_ctrl` itself was latched too early (`LEAD X43-0112-01`).
- **g. Hypercall continuations and preemption:**
  - None of the 11 functions loop over unbounded inputs or handle hypercall continuations.
- **h. `ASSERT()`-only checks, reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`:**
  - Only `BUILD_BUG_ON(RO_MPT_VIRT_START != PML4_ADDR(256))` (`spec_ctrl.c:2219`) and `BUILD_BUG_ON(SCF_use_shadow != 1)` (`build_assertions:2650`), both compile-time checks. No runtime `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` in this chunk.
- **i. Uninitialised data copied to a guest:**
  - No structures are copied to guests here. Note that false feature synthesis (`setup_force_cpu_cap(X86_FEATURE_GDS_NO)` on Skylake `0x4e`/`0x5e` due to `cpu_has_gds()`, `LEAD X43-0112-03`) does propagate incorrect CPUID/ARCH_CAPS flags to guests via `cpu-policy.c`.
- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs:**
  - `CONFIG_PV32` is disabled in Qubes `xen/.config` (`opt_pv32` is 0).
  - Checked PV vs HVM/PVH handling in `bhi_calculations`, `spec_ctrl_init_domain`, and `init_speculation_mitigations` (including `X86_SPEC_NO_LFENCE_ENTRY_{PV,INTR,VMX}` at `:2576-2607` against `spec_ctrl_asm.h` and `vmx/entry.S`, and `opt_verw_pv`/`opt_verw_hvm`/`opt_verw_mmio` interactions). Found `LEAD X43-0112-01` (affects PVH/HVM VMExit and PV/IST entry on CPU 0) and `LEAD X43-0112-02` (affects all non-IOMMU PVH/HVM AppVMs and PV stub domains).
- **k. XSM:**
  - Verified `spec_ctrl_init_domain()`'s runtime caller `do_domctl(XEN_DOMCTL_createdomain)` (`domctl.c:568,674`): under Qubes `CONFIG_XSM=n`, `xsm_domctl()` enforces `XSM_PRIV` (`is_control_domain(current->domain)` in `dummy.h:99-101,151-170`), blocking HVM/PVH qubes, PV stub domains, and PCI driver domains. Moved `spec_ctrl_init_domain` from `BOOT` to `D0`.
- **l. Chunk XSA history (incomplete fixes and recurrence):**
  - `xsa-history.tsv` lists 21 XSAs for `spec_ctrl.c` (`XSA-254` through `XSA-525`). Re-auditing the fixed sites in lines `1474-2661` directly uncovered three incomplete XSA fixes still live in `r43` (and upstream HEAD `119f9b8f47`):
    1. **XSA-456 (`62a1106415c5`):** `bhi_calculations()` added `default_xen_spec_ctrl |= SPEC_CTRL_BHI_DIS_S` after `init_shadow_spec_ctrl_state()` already latched CPU 0's `info->xen_spec_ctrl` (`LEAD X43-0112-01`).
    2. **XSA-305 (`8c4330818f6e`) + XSA-404 (`8c24b70fedcb`):** adding `opt_verw_mmio` to `X86_FEATURE_SC_VERW_IDLE` broke the TAA TSX-disable check under `smt=off` + `spec-ctrl=unpriv-mmio` (`LEAD X43-0112-02`).
    3. **XSA-435 (`56d690efd3ca`):** `cpu_has_gds()` omitted ESU Skylake client models `0x4e` and `0x5e` (`LEAD X43-0112-03`).
  - **XSA-525 (Qubes patches `0504`/`0505`/`0506`):** `tsa_sq_l1_calculations()` and `tsa_fill_calculations()` were verified complete against upstream Xen `85b6ec84e7`/`c8cb3beaa7`/`d44b131ce9` and `linux-next`.
  - **XSA-452 (RFDS) and XSA-470 (ITS):** model tables verified complete against `linux-next`.
