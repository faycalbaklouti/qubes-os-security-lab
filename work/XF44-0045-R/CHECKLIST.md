# Bug-Class Checklist: X44-0045 (`xen/arch/x86/hvm/svm/nestedsvm.c:1493-1600`, tree `r44`)

Functions covered in chunk:
- `svm_vmexit_do_clgi` (`1494-1520`)
- `svm_nested_features_on_efer_update` (`1526-1586`)
- `start_nested_svm` (`1588-1600`)

Lines between functions checked: blank line `1493`, comment `1522-1525`, blank line `1587`.

## a. Sizes, counts, and indices from a guest
- Checked `inst_len` (`unsigned int`, `nestedsvm.c:1497,1507,1519`) returned by `svm_get_insn_len(v, INSTR_CLGI)` (`emulate.c:55-107`) and passed to `__update_guest_eip(regs, inst_len)` (`svm.c:77-100`). `svm_get_insn_len()` checks `nrip_len > MAX_INST_LEN` (`emulate.c:67`) and `emul_len` is bounded by x86 instruction decode (`<= 15`), and `__update_guest_eip()` re-checks `inst_len > MAX_INST_LEN` (`svm.c:84`).
- Checked bitmask manipulations on `uint32_t general1_intercepts` (`1498,1515`), `u32 general2_intercepts` (`1530,1545,1558,1569,1581`), and `vintr_t` bitfields (`1514,1554-1555,1577-1578`). No guest-controlled size, count, shift, or index arithmetic occurs in `1493-1600`.
- Leads: none

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all memory accesses in `1493-1600`: only fixed struct field accesses on `v->arch.hvm.svm.vmcb`, `vcpu_nestedsvm(v)`, `regs`, and `hvm_function_table`. No array indexing is present in this chunk.
- Leads: none

## c. Guest memory read twice (double fetch) / `copy_from_guest` / `copy_to_guest` / handles
- Checked `1493-1600` for any direct guest memory accesses or guest handles: none.
- Checked indirect guest memory fetch via `svm_get_insn_len(v, INSTR_CLGI)` (`nestedsvm.c:1507` -> `emulate.c:76` `x86_decode_insn(&ctxt.ctxt, hvmemul_insn_fetch)`): on hosts with `cpu_has_svm_nrips` (required by `start_nested_svm` at `1597`) in release builds (`NDEBUG`), hardware `vmcb->nextrip - vmcb->rip` is used without fetching guest memory (`emulate.c:66-70`). If fallback decode runs and the instruction bytes changed or faulted, `svm_get_insn_len()` returns `0` (injecting `#PF` or `#GP(0)`) and `svm_vmexit_do_clgi()` returns at `1508` before updating any state.
- Leads: none

## d. Locking, RCU, vCPU/domain teardown races, use after free
- Checked caller context for `svm_vmexit_do_clgi` (`svm_vmexit_handler`, `svm.c:2961`): runs on the executing vCPU with `v == current`, touching only per-vCPU `v->arch.hvm.svm.vmcb`, `vcpu_nestedsvm(v)`, and `regs`.
- Checked all caller chains reaching `svm_nested_features_on_efer_update` via `svm_update_guest_efer` (`svm.c:213`):
  - `hvm_set_efer` (`hvm.c:2172`) and `hvm_set_cr0` (`hvm.c:2326,2377`): `v == current`.
  - `construct_vmcb` (`vmcb.c:138`): vCPU initialisation before runnable.
  - `svm_load_cpu_state` (`svm.c:472` <- `hvm_load_cpu_ctxt`): domain paused during restore.
  - `arch_set_info_hvm_guest` (`hvm/domain.c:288`): vCPU uninitialised (`!v->is_initialised`).
  - `hvm_vcpu_reset_state` (`hvm.c:3996`): under `domain_lock(d)` with `!v->is_initialised`.
- Checked `start_nested_svm` (`1588-1600`): `__init`, single-threaded boot initcall (`nestedhvm.c:161`).
- Leads: none

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grants)
- Checked all three functions (`1493-1600`): no page, domain, or grant references are acquired, transferred, or released.
- Leads: none

## f. Error paths and half-updated / inconsistent state
- Checked `svm_vmexit_do_clgi` (`1494-1520`): early returns at `1504` and `1508` happen before state updates. However, on the success path (`1510-1517`), operating on `vmcb = v->arch.hvm.svm.vmcb` without distinguishing `n1vmcb` from `n2vmcb` or checking `vgif_enable` clears `n2vmcb->_vintr.fields.irq` and `GENERAL1_INTERCEPT_VINTR` (dropping L1's virtual interrupt/VINTR intercept on L2 while leaving `n1vmcb` untouched) and updates only `ns_gif` rather than `vmcb->_vintr.fields.vgif`.
- Checked `svm_nested_features_on_efer_update` (`1526-1586`):
  - Called during `nsvm_vmcb_prepare4vmrun` (`nestedsvm.c:465`) after `v->arch.hvm.svm.vmcb` has been switched to `n2vmcb` (`nestedsvm.c:644`) and L1's intercepts merged (`396-397`), but before `nsvm_vcpu_vmentry` sets `svm->ns_gif = 1` (`654`) and before `svm_vmcb_isvalid` runs (`576`). Unconditionally enables `vgif_enable = 1` with stale `svm->ns_gif` and strips L1's `GENERAL2_INTERCEPT_STGI | GENERAL2_INTERCEPT_CLGI` (and `VMLOAD | VMSAVE` when `vloadsave_enable` transitions 0->1) from `n2vmcb`.
  - On `EFER.SVME` clear (`hvm_set_efer`, `hvm.c:2161-2172`), runs after `nestedhvm_vcpu_reset` (`hvm.c:2167`) reset `svm->ns_gif = 1`, and line `1577` overwrites `svm->ns_gif = vintr.fields.vgif` (leaving `ns_gif = 0`); similarly in `hvm_vcpu_reset_state` (`hvm.c:3995-3996`), copies stale `vgif == 0` into `svm->ns_gif` across AP reset; and if `ns_vmcb->_efer` lacks `EFER_SVME` during `nsvm_vmcb_prepare4vmrun` (`465`), overwrites L1's `svm->ns_gif` from `n2vmcb` even when `svm_vmcb_isvalid` later fails at `576`.
- Checked VMCB cleanbits on every write in `1516-1517`, `1547`, `1556`, `1560`, `1571`, `1579`, `1583`: all `_vintr` and `_general1_intercepts`/`_general2_intercepts` writes use `vmcb_set_*` accessors (clearing `cleanbits.tpr` and `cleanbits.intercepts`); `virt_ext` (`1543,1567`, offset `0xB8`) has no cleanbit in AMD64 APM Vol 2 / `vmcb.h:492`.
- Leads: `X44-0045R-01`, `X44-0045R-03`, `X44-0045R-04`

## g. Hypercall continuations and preemption
- Checked all three functions (`1493-1600`): none is a hypercall handler and none contains any loop or unbounded iteration.
- Leads: none

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `1493-1600` directly: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` statements inside the chunk.
- Checked reachable assertions in immediate callees and callers:
  - `svm_get_insn_len` -> `svm_nextrip_insn_length` (`emulate.c:40` `BUG()` in debug builds for unexpected exitcode; `VMEXIT_CLGI` is within `VMEXIT_VMRUN ... VMEXIT_XSETBV`) and `emulate.c:73` `ASSERT(v == current)`.
  - `__update_guest_eip` (`svm.c:87` `svm_crash_or_fault` if `inst_len > MAX_INST_LEN`, guarded by `svm_get_insn_len`).
  - `svm_update_guest_efer` (`svm.c:209` `ASSERT(nestedhvm_enabled(v->domain) || !nsvm_efer_svm_enabled(v))`, backed by `hvm_efer_valid` at `hvm.c:969`).
  - `svm_intr_assist` (`intr.c:166` `ASSERT(nestedhvm_enabled(v->domain))` when `hvm_intblk_svm_gif`, guarded by `hvm.c:3896`).
- Leads: none

## i. Data copied to a guest that was not fully initialised
- Checked `1493-1600`: no direct copy of stack/heap buffers to guest memory.
- Checked indirect writeback to guest memory: `svm_nested_features_on_efer_update` (`1554-1556`) writes `vgif_enable = 1` and `vgif` into `n2vmcb->_vintr`, which `nsvm_vmcb_prepare4vmexit` (`nestedsvm.c:976`) later copies into L1's mapped `ns_vmcb->_vintr`. This corrupts L1's architectural VMCB fields rather than leaking uninitialised Xen stack/heap memory.
- Leads: `X44-0045R-03`

## j. 32-bit compat translation; PV / HVM / PVH differences; guest mode & other vCPUs
- Checked domain-type reachability: PV domains (including PV64 stub domains) do not execute SVM VMCB paths; both HVM and PVH guests share the SVM VMCB path on AMD hosts.
- Checked privilege level (`CPL`) and execution mode (`CR0.PE`, real/VM86 mode) in `svm_vmexit_do_clgi` (`1501-1505`): no check on `vmcb_get_cpl(vmcb) != 0` (`#GP(0)`) or `!(v->arch.hvm.guest_cr[0] & X86_CR0_PE)` (`#UD`), unlike `nvmx_handle_vmx_insn` (`vvmx.c:2071-2085`) and `x86_emulate/0f01.c:111-113`.
- Checked L1 vs L2 guestmode separation: neither `svm_vmexit_do_clgi` (`1494-1520`) nor `svm_nested_features_on_efer_update` (`1526-1586`) checks `nestedhvm_vcpu_in_guestmode(v)` or `vmcb == nv->nv_n1vmcx`.
- Checked cross-vCPU state: none touched; all state is per-vCPU (`v`).
- Leads: `X44-0045R-01`, `X44-0045R-02`, `X44-0045R-03`, `X44-0045R-04`

## k. XSM checks for stub domains and driver domains
- Checked all three functions (`1493-1600`): none is a hypercall or privileged control operation. Enabling `XEN_DOMCTL_CDF_nested_virt` is restricted to dom0/toolstack `domain_create` (`xen/arch/x86/domain.c:597,643-653`) behind XSM domctl checks.
- Leads: none

## l. Chunk XSA history and recurring bug classes
- Checked `xsa-history.tsv`: `xen/arch/x86/hvm/svm/nestedsvm.c` has `-` (no recorded XSAs).
- Checked neighboring SVM files in `xsa-history.tsv`: `svm.c` has 12 XSAs (XSA-27, XSA-110, XSA-156, XSA-191, XSA-196, XSA-260, XSA-267, XSA-269, XSA-293, XSA-348, XSA-444, XSA-454) and `vmcb.c` has XSA-267. Checked recurring SVM bug classes from those fixes and commit `e513d8f7bc` (missing CPL check on SVM `VMEXIT_XSETBV`) and commit `da3d180d10` (introducing `svm_nested_features_on_efer_update`): missing L1/L2 VMCB isolation, missing privilege/mode validation on SVM instruction intercepts, and broken virtual-feature state transitions across EFER updates and VMRUN/VMEXIT.
- Leads: `X44-0045R-01`, `X44-0045R-02`, `X44-0045R-03`, `X44-0045R-04`
