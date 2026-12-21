# Findings — X44-0061 (`xen/arch/x86/hvm/vmx/vmx.c:4175-5043`)

## LEAD X44-0061-01 | xen/arch/x86/hvm/vmx/vmx.c:4562 | Host BUG_ON panic on EXIT_REASON_TASK_SWITCH when stub domain injects zero-length software event

- **Consequences:**
  - `shown`: `get_instruction_length()` (`xen/arch/x86/hvm/vmx/vmx.c:3209`) executes `BUG_ON((len < 1) || (len > MAX_INST_LEN))` whenever `VM_EXIT_INSTRUCTION_LEN == 0` is read during `EXIT_REASON_TASK_SWITCH` (`vmx.c:4559-4562`), triggering an immediate Xen hypervisor panic (`BUG()`) in release builds (`# CONFIG_DEBUG is not set`).
  - `shown`: `XEN_DMOP_inject_event` (`xen/arch/x86/hvm/dm.c:302-323`) copies `data->type` and `data->insn_len` directly into `v->arch.hvm.inject_event` with zero validation, and `vmx_inject_event()` (`vmx.c:2127-2128`) writes `VM_ENTRY_INSTRUCTION_LEN = 0` when `type` is `X86_ET_SW_INT` (4), `X86_ET_PRIV_SW_EXC` (5), or `X86_ET_SW_EXC` (6) with `insn_len == 0`.
  - `inferred`: On Intel CPUs where `IA32_VMX_MISC[30] == 1` (zero-length software event injection supported, Intel SDM Vol. 3C <public-ip> & 27.2.4), VM entry succeeds with `VM_ENTRY_INSTRUCTION_LEN == 0`, and event delivery through a 32-bit IDT Task Gate produces `EXIT_REASON_TASK_SWITCH` with `source == 3`, `IDT_VECTORING_INFO` valid with `IntrType > 3`, and `VM_EXIT_INSTRUCTION_LEN == 0`, crashing the entire host.

- **Path from attacker to line:**
  1. Compromised PV64 Linux stub domain (device model for an HVM qube such as `sys-net`, `sys-usb`, or any HVM AppVM/StandaloneVM) invokes hypercall `HYPERVISOR_dm_op(target_domid, ...)` with `op.op = XEN_DMOP_inject_event` -> `do_dm_op()` -> `dm_op()` (`xen/arch/x86/hvm/dm.c:325`).
  2. `dm_op()` resolves the target HVM domain (`dm.c:355-361`) and passes `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363` -> `xen/include/xsm/dummy.h:712-715` -> `xsm_default_action` at `dummy.h:93-95`, which permits `current->domain->target == d`).
  3. `case XEN_DMOP_inject_event:` (`dm.c:523-534`) checks only `data->pad0 || data->pad1`, then calls `inject_event(d, data)` (`dm.c:302-323`), which stores untrusted `data->type` (e.g., `XEN_DMOP_EVENT_sw_int` = 4, `XEN_DMOP_EVENT_pri_sw_exc` = 5, or `XEN_DMOP_EVENT_sw_exc` = 6), `data->insn_len = 0`, `data->error_code = ~0u` (`X86_EVENT_NO_EC`), and `data->vector = V` into `v->arch.hvm.inject_event`.
  4. When target HVM vCPU `v` resumes (`vmx_do_resume()` at `xen/arch/x86/hvm/vmx/vmcs.c:1919` -> `hvm_do_resume()` at `xen/arch/x86/hvm/hvm.c:540-548`), `hvm_do_resume()` calls `hvm_inject_event(&v->arch.hvm.inject_event)` (`hvm.c:545` -> `1767-1805`) -> `vmx_inject_event()` (`xen/arch/x86/hvm/vmx/vmx.c:2071-2142`).
  5. `vmx_inject_event()` writes `VM_ENTRY_INSTRUCTION_LEN = 0` (`vmx.c:2127-2128`) and `__vmx_inject_exception()` (`vmx.c:2007-2017`) writes `VM_ENTRY_INTR_INFO` valid with `type = 4/5/6` and `vector = V`. `vmx_intr_assist()` (`xen/arch/x86/hvm/vmx/intr.c:277-286,301-306`) sees `VM_ENTRY_INTR_INFO` valid and leaves both fields intact; `vmx_vmenter_helper()` (`vmx.c:4930-5033`) enters the guest.
  6. During VM-entry event delivery in legacy 32-bit protected mode (`CR0.PE = 1`, `EFER.LMA = 0`), vector `V` references a 32-bit Task Gate descriptor in the target HVM guest's IDT. Hardware triggers `EXIT_REASON_TASK_SWITCH` with `EXIT_QUALIFICATION[31:30] = 3`, `IDT_VECTORING_INFO` valid with `IntrType = 4/5/6`, and `VM_EXIT_INSTRUCTION_LEN = 0`.
  7. `vmx_asm_vmexit_handler` (`xen/arch/x86/hvm/vmx/entry.S:82`) calls `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4176`) -> `case EXIT_REASON_TASK_SWITCH:` (`vmx.c:4544-4571`) -> line `4562` calls `get_instruction_length()` (`vmx.c:3204-3211`) -> line `3209` fires `BUG_ON((len < 1) || (len > MAX_INST_LEN))`.

- **What the attacker controls and what goes wrong:**
  The compromised stub domain directly controls `type`, `vector`, `insn_len`, and `error_code` via `struct xen_dm_op_inject_event` (`xen/include/public/hvm/dm_op.h:298-320`), and (either in cooperation with the untrusted HVM qube or via the stub domain's write access to its target HVM domain's RAM) ensures the target vCPU is in 32-bit protected mode with a Task Gate at IDT entry `vector`. Passing `type = 4` (`X86_ET_SW_INT`), `5` (`X86_ET_PRIV_SW_EXC`), or `6` (`X86_ET_SW_EXC`) with `insn_len = 0` and `error_code = 0xffffffff` writes `VM_ENTRY_INSTRUCTION_LEN = 0`:

  ```c
  /* xen/arch/x86/hvm/dm.c:315-320 */
      v->arch.hvm.inject_event.type = data->type;
      v->arch.hvm.inject_event.insn_len = data->insn_len;
      v->arch.hvm.inject_event.error_code = data->error_code;
      v->arch.hvm.inject_event.cr2 = data->cr2;
      smp_wmb();
      v->arch.hvm.inject_event.vector = data->vector;
  ```

  ```c
  /* xen/arch/x86/hvm/vmx/vmx.c:2127-2128 */
      if ( _event.type >= X86_ET_SW_INT )
          __vmwrite(VM_ENTRY_INSTRUCTION_LEN, _event.insn_len);
  ```

  When VM-entry event delivery hits the IDT task gate on an Intel CPU with `IA32_VMX_MISC[30] == 1`, hardware propagates `VM_ENTRY_INSTRUCTION_LEN` (`0`) into `VM_EXIT_INSTRUCTION_LEN` (Intel SDM Vol. 3C 27.2.4; also noted in Xen's own comment at `xen/arch/x86/hvm/vmx/vvmx.c:2411-2413`). `vmx_vmexit_handler()` assumes `VM_EXIT_INSTRUCTION_LEN` is always in `1..15` whenever `IntrType > 3` and calls `get_instruction_length()`, hitting an unconditional release-build `BUG_ON`:

  ```c
  /* xen/arch/x86/hvm/vmx/vmx.c:4559-4562 */
          inst_len = ((source != 3) ||        /* CALL, IRET, or JMP? */
                      (MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK)
                       > 3)) /* IntrType > 3? */
              ? get_instruction_length() /* Safe: SDM 3B 23.2.4 */ : 0;
  ```

  ```c
  /* xen/arch/x86/hvm/vmx/vmx.c:3204-3211 */
  static int get_instruction_length(void)
  {
      unsigned long len;

      __vmread(VM_EXIT_INSTRUCTION_LEN, &len); /* Safe: callers audited */
      BUG_ON((len < 1) || (len > MAX_INST_LEN));
      return len;
  }
  ```

  Note that `hvm_task_switch()` itself (`xen/arch/x86/hvm/hvm.c:3023`) already supports `insn_len == 0` (used for `source == 3` hardware exceptions/interrupts). The crash occurs solely because `EXIT_REASON_TASK_SWITCH` calls `get_instruction_length()` with its `len < 1` `BUG_ON`, and `dm.c:inject_event()` does not restrict `insn_len`. (In addition, if `nestedhvm` is enabled, an L1 guest injecting a 0-length software event into L2 could hit the same assumption if L0 handles the task switch.)

- **Preconditions under Qubes defaults (and unknowns):**
  - **Domain type:** Any HVM qube with a PV64 Linux stub domain (`sys-net`, `sys-usb`, or any HVM AppVM/StandaloneVM).
  - **Xen config:** Standard Qubes release build (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, `CONFIG_HVM=y`). `BUG_ON()` is compiled into release builds (`xen/include/xen/bug.h:131`).
  - **XSM:** Disabled by default (`# CONFIG_XSM is not set`); dummy policy permits `XSM_DM_PRIV` (`current->domain->target == d`) for `XEN_DMOP_inject_event`.
  - **Hardware:** Intel VMX CPU with `IA32_VMX_MISC[30] == 1` (zero-length software event injection). On CPUs with `IA32_VMX_MISC[30] == 0`, VM entry fails with `VMX_INSN_INVALID_CONTROL_STATE` and `vmx_vmentry_failure()` (`vmcs.c:1836-1850`) only crashes the target HVM domain rather than the host.
  - **Guest state:** Target HVM vCPU executing in legacy 32-bit protected mode (`CR0.PE = 1`, `EFER.LMA = 0`) with a valid 32-bit Task Gate at IDT entry `vector` (a 64-bit IDT does not support task gates).
  - **Could not establish by source review alone:** Exact silicon behavior of `VM_EXIT_INSTRUCTION_LEN` on a live bare-metal Intel Qubes host when a VM-entry-injected `SW_INT`/`SW_EXC` with `VM_ENTRY_INSTRUCTION_LEN = 0` faults into an IDT task gate (inferred directly from Intel SDM Vol. 3C <public-ip> & 27.2.4 and Xen's own `vvmx.c:2411-2413` documentation; requires a lab test to confirm).

- **Decisive observation for a lab test:**
  On an Intel host (or nested KVM/VMX lab exposing `MSR_IA32_VMX_MISC` bit 30 = 1) running the Qubes release Xen build (`# CONFIG_DEBUG is not set`), place an HVM target vCPU in 32-bit protected mode with a present 32-bit Task Gate in its IDT (DPL 3) and have its PV64 stub domain issue `XEN_DMOP_inject_event` with `type = XEN_DMOP_EVENT_sw_int` (4), `vector` matching that Task Gate, `insn_len = 0`, and `error_code = 0xffffffff`. Observe the Xen serial console:
  - Before fix: `Xen BUG at arch/x86/hvm/vmx/vmx.c:3209` (`get_instruction_length()` called from `vmx_vmexit_handler()`) followed by a full host panic/reboot.
  - Control check on the same setup with `insn_len = 2`: `EXIT_REASON_TASK_SWITCH` completes via `hvm_task_switch()` without a host crash.

- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable):** Still unfixed. `git blame` shows `vmx.c:4562` (`get_instruction_length()`) dates to `817d5500238` (2010-09-15), `BUG_ON((len < 1) || (len > MAX_INST_LEN))` at `vmx.c:3209` dates to `a7d6ba754d3` (2015-02-18), and `dm.c:302-323` (`inject_event`) still performs no validation on `type`, `vector`, `error_code`, or `insn_len` (last touched by `e1060c760d2`, 2026-08-14, renaming `cr2` to `data`).
  - **`xsa-history.tsv`:** No XSA covers `EXIT_REASON_TASK_SWITCH`, `get_instruction_length`, or `XEN_DMOP_inject_event`.
  - **Tracker (`/srv/qubes-lab/tracker`):** Earlier tracker items `EXP-U19-05` (`work/EXP-U19-ver/SUMMARY.md`, `work/EXP-U19-ver/patches/05-xen-dmop-inject-event-validate.patch`) and `LEAD X44-0035-01` (`work/XF44-0035/FINDINGS.md`) reported missing validation of `type`/`vector`/`error_code` in `XEN_DMOP_inject_event` solely as a `CONFIG_DEBUG=y` `ASSERT()` panic (`[bug:low]`, claiming release builds only fail VM entry and crash the target guest), and `EXP-U19-05`'s patch did **not** validate `insn_len` at all (leaving `XEN_DMOP_EVENT_sw_int` / `pri_sw_exc` / `sw_exc` with `insn_len = 0` accepted). Neither item identified the **release-build host `BUG_ON` crash** in `vmx_vmexit_handler()` -> `get_instruction_length()`. No entry in `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical code is present in `r43`: `r43/xen/arch/x86/hvm/vmx/vmx.c:4439-4466` (`EXIT_REASON_TASK_SWITCH`, line `4457` calling `get_instruction_length()`), `vmx.c` `get_instruction_length()` with `BUG_ON((len < 1) || (len > MAX_INST_LEN))`, and `r43/xen/arch/x86/hvm/dm.c:302-323` (`inject_event()`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:vmx_vmexit_handler -k 15`: top hits `svm_vmexit_handler` (`xen/arch/x86/hvm/svm/svm.c:2500-3064`), `nvmx_n2_vmexit_handler` (`vvmx.c:2430-2768`), `vmx_failed_vmentry` (`vmx.c:3961-4011`).
  - `xenidx.py query --tree r44 "VM exit instruction length BUG_ON task switch event injection" -k 15`: top hits `svm_get_task_switch_insn_len` (`xen/arch/x86/hvm/svm/emulate.c:113-161`), `svm_vmexit_handler` (`svm.c:2500-3064`), `hvm_inject_event` (`hvm.c:1767-1805`), `hvm_task_switch` (`hvm.c:3023-3245`).
  - Checked hits:
    - `svm_vmexit_handler` (`svm.c:2784-2835`) + `svm_get_task_switch_insn_len` (`svm/emulate.c:113-161`): **Not vulnerable to host `BUG_ON`**. On AMD SVM, `VMEXIT_TASK_SWITCH` decodes guest memory under `%rip` and when `svm_get_task_switch_insn_len()` returns `0` (e.g. not a task-switch opcode), `svm.c:2827-2828` jumps to `crash_or_fault`, which only injects `#UD` or calls `domain_crash(v->domain)`.
    - Other callers of `get_instruction_length()` / `update_guest_eip()` in `vmx_vmexit_handler` (`4475, 4574, 4584, 4588, 4592, 4606, 4614, 4621, 4636, 4650, 4671, 4678, 4745, 4753, 4806`) and `vmx_handle_eoi_write()` (`4036`): all are instruction-execution VM exits (`INT3`, `CPUID`, `HLT`, `INVLPG`, `RDTSC`/`RDTSCP`, `VMCALL`, `MOV CR`/`LMSW`/`CLTS`, `RDMSR`/`WRMSR`, VMX insns, `VMFUNC`, `IN`/`OUT`, `INVD`/`WBINVD`, `XSETBV`, linear APIC write), where Intel SDM guarantees `VM_EXIT_INSTRUCTION_LEN` is the executed instruction's length (`1..15`).
    - `nvmx_n2_vmexit_handler` (`vvmx.c:2482`): forwards `EXIT_REASON_TASK_SWITCH` to L1 rather than calling L0 `get_instruction_length()`, unless L1 is not intercepting (task switch exits are unconditional in VMX, so L1 gets the exit).

- **Optional features, modes, and parameters depended on:**
  - **HVM mode with PV64 Linux stub domain:** Enabled by default for every qube with assigned PCI devices (`sys-net`, `sys-usb`) and any HVM qube (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`, `qubes-core-admin/templates/libvirt/xen.xml:38-48,195-202` where `linux-stubdom` defaults to `True`). Guest cannot change its own `virt_mode` or add a stubdom; default Qubes installations already run HVM+stubdom qubes (`sys-net`, `sys-usb`).
  - **Stubdom `privcmd` / `dm_op` access:** Default Qubes Linux stubdom sets `CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"` (`qubes-vmm-xen-stubdom-linux/linux/config/05-base:95`), and Xen's dummy XSM policy (`# CONFIG_XSM is not set`, `qubes-vmm-xen/config:83`) allows `XSM_DM_PRIV` for the stubdom's target HVM domain (`xen/include/xsm/dummy.h:93-95,712-715`).
  - **Intel VMX `IA32_VMX_MISC[30]` (zero-length software event injection):** Hardware CPU capability, not a software option; guest cannot change it. Present on modern Intel VMX processors (exact model coverage on specific Qubes test hardware: `unknown` until verified in lab via `rdmsr 0x485`).
  - **Legacy 32-bit protected mode with IDT Task Gate:** Guest-controlled architectural mode (`CR0.PE = 1`, `EFER.LMA = 0`). Any untrusted HVM qube kernel can switch to 32-bit protected mode at will, and a compromised stubdom has foreign memory write access to its target HVM domain's RAM.

- **Ratings:**
  - `defect: high` — Unconditional release-build `BUG_ON((len < 1) || (len > MAX_INST_LEN))` host panic in `get_instruction_length()` reached from `EXIT_REASON_TASK_SWITCH` (`vmx.c:4562`) due to the stale assumption that `VM_EXIT_INSTRUCTION_LEN` cannot be `0` when `IntrType > 3`, combined with missing validation of `insn_len` in stubdom-callable `XEN_DMOP_inject_event` (`dm.c:302-323`).
  - `trigger under Qubes defaults: high` — Default Qubes OS installations run HVM qubes with PV64 Linux stub domains (`sys-net`, `sys-usb`) under `# CONFIG_XSM is not set` and `# CONFIG_DEBUG is not set`, giving a compromised stub domain (together with its untrusted HVM qube or foreign RAM write access) direct reach to `XEN_DMOP_inject_event` and `EXIT_REASON_TASK_SWITCH` on Intel hosts with `IA32_VMX_MISC[30] == 1`.

---

## LEAD X44-0061-02 | xen/arch/x86/hvm/vmx/vmx.c:4947 | Early goto out when !cpu_has_vmx_vpid skips all runtime INVEPT flushes for EPT

- **Consequences:**
  - `shown`: When `cpu_has_vmx_vpid` is false (`vpid=0` Xen boot option or hardware/L0 exposing EPT without VPID), `vmx_vmenter_helper()` (`vmx.c:4947-4948`) jumps to `out:` (`vmx.c:5022`), bypassing the entire `paging_mode_hap()` `ept->invalidate` and `__invept()` block (`vmx.c:4980-5020`).
  - `shown`: `ept_sync_domain()` (`xen/arch/x86/mm/p2m-ept.c:1262-1286`) performs no `INVEPT` itself and relies solely on `vmx_vmenter_helper()` (`p2m-ept.c:1264`: `/* Invalidation will be done in vmx_vmenter_helper(). */`); the only other non-nested `__invept()` call is `ept_sync_all()` once at CPU bring-up (`vmcs.c:784`).
  - `inferred`: Per Intel SDM Vol. 3C <public-ip> / <public-ip>, VM exits and VM entries with VPID disabled (VPID 0000H) invalidate linear and combined mappings, **not** guest-physical mappings (EPT paging-structure caches). Skipping `INVEPT` leaves stale EPT paging-structure cache entries across P2M unmaps, grant unmaps, page ballooning, superpage splits, and EPT page-table frees (`ept_free_entry`), allowing an HVM/PVH guest to continue translating through freed EPT page-table pages or accessing unmapped/reassigned host frames (cross-domain or Xen memory read/write).

- **Path from attacker to line:**
  1. Any HVM or PVH qube on an Intel host booted with `vpid=0` (or hardware/L0 without VPID) triggers any P2M/EPT update that unmaps or changes guest memory (e.g., `GNTTABOP_unmap_grant_ref`, `XENMEM_decrease_reservation`, `XENMEM_add_to_physmap`, or EPT superpage split/page-table teardown).
  2. `ept_set_entry()` / `ept_free_entry()` calls `ept_sync_domain(p2m)` (`xen/arch/x86/mm/p2m-ept.c:971,1179,1223,1236` -> `1268-1286`), which sets all bits in `ept->invalidate` (`p2m-ept.c:1259`) and sends a bare IPI to `d->dirty_cpumask` (`p2m-ept.c:1265`), deferring `INVEPT` to `vmx_vmenter_helper()`.
  3. On VM entry (`xen/arch/x86/hvm/vmx/entry.S:108`), Xen calls `vmx_vmenter_helper()` (`xen/arch/x86/hvm/vmx/vmx.c:4930`).
  4. Line `4947-4948` executes `if ( !cpu_has_vmx_vpid ) goto out;`, skipping lines `4980-5020` so `ept->invalidate` is never cleared and `__invept()` (`vmx.c:5018`) is never executed.

- **What the attacker controls and what goes wrong:**
  An HVM or PVH guest can populate CPU EPT paging-structure caches (PML4E/PDPTE/PDE translations) by accessing guest-physical addresses, then trigger P2M unmapping, grant unmapping, or memory relinquishment/reallocation via normal hypercalls (`XENMEM_decrease_reservation`, `GNTTABOP_unmap_grant_ref`, etc.) while keeping another vCPU running or re-entering VMX non-root mode. Because `vmx_vmenter_helper()` returns via `out:` before line `4980`, no `INVEPT` is ever issued:

  ```c
  /* xen/arch/x86/hvm/vmx/vmx.c:4947-4948 and 4980-5022 */
      if ( !cpu_has_vmx_vpid )
          goto out;
      /* ... VPID / ASID management (4949-4978) ... */

      if ( paging_mode_hap(curr->domain) )
      {
          struct ept_data *ept = &p2m_get_hostp2m(currd)->ept;
          unsigned int cpu = smp_processor_id();
          unsigned int inv = 0; /* None => Single => All */
          struct ept_data *single = NULL; /* Single eptp, iff inv == 1 */

          if ( cpumask_test_cpu(cpu, ept->invalidate) )
          {
              cpumask_clear_cpu(cpu, ept->invalidate);

              /* Automatically invalidate all contexts if nested. */
              inv += 1 + nestedhvm_enabled(currd);
              single = ept;
          }
          /* ... altp2m loop (4996-5015) ... */

          if ( inv )
              __invept(inv == 1 ? INVEPT_SINGLE_CONTEXT : INVEPT_ALL_CONTEXT,
                       inv == 1 ? single->eptp          : 0);
      }

   out:
  ```

  `vmcs.c:340-341` and `vmcs.c:781-787` explicitly allow EPT (`cpu_has_vmx_ept`) to run when VPID is disabled (`vpid=0`, `opt_vpid_enabled = false`), yet `vmx_vmenter_helper()` gates EPT invalidation behind `cpu_has_vmx_vpid`.

- **Preconditions under Qubes defaults (and unknowns):**
  - **Domain type:** Any HVM or PVH qube (including standard AppVMs).
  - **Xen config / boot parameter:** Requires `!cpu_has_vmx_vpid` while `paging_mode_hap` (EPT) is enabled. This occurs if `vpid=0` is set on the Xen command line (`xen/arch/x86/hvm/vmx/vmcs.c:37-38`) or on hardware/nested hypervisor exposing EPT without VPID. Under Qubes OS defaults, `opt_vpid_enabled = true` and modern Intel CPUs support VPID, so `cpu_has_vmx_vpid` is `true` by default.
  - **XSM:** No special XSM privileges needed; normal guest memory/grant hypercalls trigger `ept_sync_domain()`.
  - **Could not establish by source review alone:** Microarchitectural retention duration of EPT paging-structure caches across VM-exit/VM-entry with VPID=0 on specific Intel CPUs in a live test (per SDM Vol. 3C <public-ip>, hardware is explicitly permitted to retain guest-physical mappings across VM transitions without `INVEPT`).

- **Decisive observation for a lab test:**
  Boot Xen with `vpid=0` on an Intel EPT-capable host (verifying `xl dmesg` omits `Virtual-Processor Identifiers (VPID)` while showing `Extended Page Tables (EPT)`). Have an HVM/PVH guest access a GFN (warming EPT paging-structure caches), then unmap/replace the underlying EPT translation via `XENMEM_decrease_reservation` or `XENMEM_add_to_physmap` (or monitor `ept->invalidate` and `INVEPT` execution via trace/instrumented counter):
  - Before fix: `ept->invalidate` remains set across subsequent VM entries (`__invept()` is never executed after boot), and accesses using cached EPT paging-structure translations can observe stale physical mappings or fail to take expected EPT violations until evicted from the paging-structure cache.
  - After fix (scoping `if ( cpu_has_vmx_vpid )` only around lines `4949-4978`): `ept->invalidate` is cleared and `__invept()` executes on the next VM entry after every `ept_sync_domain()`.

- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable):** Still unfixed. `git blame` shows `if ( !cpu_has_vmx_vpid ) goto out;` dates to `7aab6d6523e` (2009-12-08), while `8eb22355999` (2015-12-21, *"x86/ept: invalidate guest physical mappings on VMENTER"*) placed the `paging_mode_hap()` `__invept()` block after that `goto out`; `8d70af242d7` (2026-09-22) only changed `paging_mode_hap` to `!paging_mode_shadow` without fixing the `goto out`.
  - **`xsa-history.tsv`:** No XSA covers this defect.
  - **Tracker (`/srv/qubes-lab/tracker`):** **Duplicate of existing tracker finding** (not reproduced, never submitted upstream): `/srv/qubes-lab/tracker/patches/verified/saturation/s1-xen-boot/0002-x86-vmx-do-not-skip-INVEPT-in-vmx_vmenter_helper-whe.patch` and `/srv/qubes-lab/tracker/work/H2-public-fixes/verdicts.json:48`. No entry in `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical bug is present in `r43`: `r43/xen/arch/x86/hvm/vmx/vmx.c:4837-4838` (`if ( !cpu_has_vmx_vpid ) goto out;`) jumps past the `paging_mode_hap()` `__invept()` block at `4870-4908` to `out:` at `4910`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:vmx_vmenter_helper -k 15`: top hits `svm_vmenter_helper` (`xen/arch/x86/hvm/svm/svm.c:975-994`), `hvm_asid_handle_vmenter` (`xen/arch/x86/hvm/asid.c:105-140`), `svm_asid_handle_vmrun` (`xen/arch/x86/hvm/svm/asid.c:29-52`), `virtual_vmentry` (`vvmx.c:1196-1261`).
  - `xenidx.py query --tree r44 "skip EPT TLB invalidation INVEPT when VPID or ASID disabled on vmenter" -k 15`: top hits `__invept` (`vmx.h:399-423`), `nvmx_handle_invept` (`vvmx.c:2012-2038`), `ept_sync_all` (`vmx.h:448-451`), `vmx_vcpu_update_eptp` (`vmx.c:2447-2470`, `vmcs.c:1777-1782`).
  - Checked hits:
    - `svm_vmenter_helper` (`svm.c:975-994`) + `svm_asid_handle_vmrun` (`svm/asid.c:29-52`): **Not vulnerable**. When ASIDs are disabled (`p_asid->asid == 0`), `svm_asid_handle_vmrun()` sets `vmcb->tlb_control = cpu_has_svm_flushbyasid ? TLB_CTRL_FLUSH_ASID : TLB_CTRL_FLUSH_ALL` (`svm/asid.c:39-44`), which flushes both linear and NPT translations on SVM.
    - `vmx_cpu_up` (`vmcs.c:783-787`): correctly checks `cpu_has_vmx_ept` and `cpu_has_vmx_vpid` independently at boot.

- **Optional features, modes, and parameters depended on:**
  - **Xen command-line parameter `vpid` (`opt_vpid_enabled`):** Defaults to `true` (`xen/arch/x86/hvm/vmx/vmcs.c:37-38`). Checked `/srv/qubes-lab/repos/qubes-vmm-xen/`, `qubes-core-admin/`, and `qubes-grub2/`: Qubes OS does not pass `vpid=0` by default. Guests cannot change this boot parameter.
  - **Hardware VPID + EPT support:** Standard Intel CPUs supported by Qubes OS 4.3/4.4 provide both EPT and VPID; guests cannot disable host VPID. Reaching `!cpu_has_vmx_vpid && cpu_has_vmx_ept` requires either explicit admin `vpid=0` or a non-standard CPU/nested hypervisor omitting VPID while exposing EPT.

- **Ratings:**
  - `defect: high` — Clear control-flow defect in `vmx_vmenter_helper()` (`vmx.c:4947-4948`) that completely disables all runtime `INVEPT` invalidations for EPT whenever `!cpu_has_vmx_vpid`, risking cross-domain/host memory corruption via stale EPT paging-structure caches.
  - `trigger under Qubes defaults: low` — `opt_vpid_enabled` defaults to `true` and standard Qubes Intel hardware exposes VPID, so triggering requires booting Xen with `vpid=0` or running on a CPU/L0 that exposes EPT without VPID.
