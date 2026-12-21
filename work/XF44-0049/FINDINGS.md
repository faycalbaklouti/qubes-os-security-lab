# Findings: X44-0049

## LEAD X44-0049-01 | xen/arch/x86/hvm/svm/vmcb.c:74 | construct_vmcb() leaves AMD SVM INVLPGB and TLBSYNC (general3) unintercepted despite per-pCPU ASIDs

- **Path from attacker to the line:**
  1. When dom0 creates any HVM or PVH qube on an AMD host, `vcpu_create()` -> `arch_vcpu_create()` (`xen/arch/x86/domain.c:538`) -> `hvm_vcpu_initialise()` (`xen/arch/x86/hvm/hvm.c:1645`) -> `svm_vcpu_initialise()` (`xen/arch/x86/hvm/svm/svm.c:1102`) -> `svm_create_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:207`) -> `construct_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:47-191`) initializes the vCPU's VMCB intercept vectors.
  2. `alloc_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:37`) zeroes the entire VMCB page, including `_general3_intercepts` (VMCB offset `0x14`, `xen/arch/x86/hvm/svm/vmcb.h:413`).
  3. `construct_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:73-74`) only sets bit 5 (`GENERAL3_INTERCEPT_BUS_LOCK`), leaving bits 0 (`INVLPGB`), 1 (`INVLPGB_ILLEGAL`), 2 (`INVPCID`), 3 (`MCOMMIT`), and 4 (`TLBSYNC`) permanently clear.
  4. On subsequent VM entries, `svm_asid_handle_vmrun()` (`xen/arch/x86/hvm/svm/asid.c:29-52`) assigns a per-pCPU numeric ASID (`1..max_asid` from `DEFINE_PER_CPU(struct hvm_asid_data, hvm_asid_data)` in `xen/arch/x86/hvm/asid.c:49,72,128`, or fixed `1` on every pCPU if ASIDs are disabled at `svm/asid.c:41`) into `vmcb->_asid`, and `VMRUN` enters the untrusted HVM or PVH guest kernel at CPL=0.

- **What the attacker controls and what goes wrong:**
  Code in `xen/arch/x86/hvm/svm/vmcb.c:69-75` and `xen/arch/x86/hvm/svm/vmcb.h:66-69`:
  ```c
  /* xen/arch/x86/hvm/svm/vmcb.h:66-69 */
  enum GenericIntercept3bits
  {
      GENERAL3_INTERCEPT_BUS_LOCK = 1 << 5,
  };

  /* xen/arch/x86/hvm/svm/vmcb.c:69-75 */
      /*
       * Well behaved logic shouldn't ever Bus Lock, but we care about rate
       * limiting buggy/malicious cases.
       */
      if ( cpu_has_svm_bus_lock )
          vmcb->_general3_intercepts |= GENERAL3_INTERCEPT_BUS_LOCK;
  ```
  And per-pCPU ASID allocation in `xen/arch/x86/hvm/asid.c:49,72,128` and `xen/arch/x86/hvm/svm/asid.c:41,48`:
  ```c
  /* xen/arch/x86/hvm/asid.c:49 */
  static DEFINE_PER_CPU(struct hvm_asid_data, hvm_asid_data);
  ...
  /* xen/arch/x86/hvm/asid.c:72,128 */
  data->next_asid = 1;
  ...
  asid->asid = data->next_asid++;
  ```
  In an HVM or PVH qube, the guest kernel runs at CPL=0 and controls instruction execution and GPR operands (`RAX`, `ECX`, `EDX`). On AMD Zen 3, Zen 4, and Zen 5 processors supporting `INVLPGB` (`CPUID Fn8000_0008_EBX[3]`), the CPU does not consult Xen's synthetic guest CPUID policy (which does not expose `INVLPGB`, `TLBSYNC`, or `MCOMMIT`); it checks VMCB intercept vector 2 (`_general3_intercepts`, offset `0x14`). With bits 0 (`INVLPGB`), 1 (`INVLPGB_ILLEGAL`), 3 (`MCOMMIT`), and 4 (`TLBSYNC`) clear:
  - **Consequence 1 (`shown` in Xen source; hardware broadcast behaviour per AMD APM Vol 2/Vol 3):** An HVM/PVH guest kernel executing a legal guest `INVLPGB` (CPL=0, `RAX[2]` ValidASID=0, `RAX[5]` Nested=0, with guest-chosen `Global`, `ValidVA`, `VA`, and page count in `ECX`) and `TLBSYNC` executes directly in hardware without a VM exit, despite Xen hiding `INVLPGB` from guest CPUID (same for `MCOMMIT`).
  - **Consequence 2 (`shown` from per-pCPU ASID design in `xen/arch/x86/hvm/asid.c:49` combined with AMD APM `INVLPGB` broadcast semantics):** In SVM guest mode, `INVLPGB` tags the system-wide TLB invalidation broadcast with the executing pCPU's `vmcb->_asid`. Because Xen allocates ASIDs independently per physical CPU starting at `1` (and assigns `1` on every pCPU when `asid=0`), unrelated HVM/PVH qubes running or cached on other physical CPUs hold the same numeric ASID and have their TLB entries invalidated by the attacker's broadcast (cross-domain TLB interference / microarchitectural disruption).
  - **Consequence 3 (`inferred`):** Repeated multi-page `INVLPGB` + `TLBSYNC` broadcasts from an untrusted guest saturate the coherent interconnect / broadcast TLB invalidation queues across all physical cores (including dom0 and Xen), creating a host-wide performance DoS of the same class as the bus-lock DoS that `GENERAL3_INTERCEPT_BUS_LOCK` at `vmcb.c:73-74` was added to rate-limit. In addition, executing `INVLPGB` without `TLBSYNC` before a VM exit/vCPU migration leaves unsynchronized broadcast invalidations in flight on the previous pCPU.

- **Preconditions under Qubes defaults:**
  - Host CPU: AMD processor with SVM and `INVLPGB` (`CPUID Fn8000_0008_EBX[3]`, present on AMD Zen 3, Zen 4, and Zen 5 systems, e.g. Ryzen 5000/7000/9000 and EPYC Milan/Genoa/Turin).
  - Attacker domain: any default PVH AppVM or HVM qube (including `sys-net`, `sys-usb`, or any untrusted AppVM running its own kernel at CPL=0).
  - Config / XSM: default Qubes Xen `.config` (`CONFIG_HVM=y`, `CONFIG_XSM` unset, `opt_asid_enabled=true`, `opt_hap_enabled=true`). No non-default options or privileges required.
  - Could not establish from source alone: exact latency/throughput impact on dom0 and peer HVM/PVH qubes on live Zen 3/4/5 hardware, and whether specific AMD microarchitectures serialize or throttle guest-mode `INVLPGB` broadcasts.

- **Decisive observation for a lab test:**
  On a bare-metal AMD Zen 3+ Qubes host (such as Zen 5 `amd1bm`):
  1. Confirm from inside a default PVH or HVM qube that `CPUID 0x80000008:EBX[3]` (`INVLPGB`) is clear, yet executing a single valid `INVLPGB` (`RAX=0x8`, `ECX=0`, `EDX=0`) and `TLBSYNC` in guest ring 0 completes without `#UD` and without incrementing Xen VM exits (confirming VMCB `_general3_intercepts` bits 0 and 4 are clear in hardware).
  2. With a second HVM/PVH qube pinned to a different pCPU assigned the same numeric ASID (observable via Xen debug key `'v'` or `asid=0`), measure whether the victim qube's TLB miss counter / memory-access latency increases and whether dom0/peer workload throughput degrades while the first qube issues repeated `INVLPGB` + `TLBSYNC` operations.

- **Duplicate search:**
  - Upstream newest tree (`ssh aws /srv/qubes-lab/repos/xen`, commit `119f9b8f47`, Xen 4.23-unstable): `git grep -E 'INVLPGB|TLBSYNC|MCOMMIT|GENERAL3_INTERCEPT' xen/arch/x86/` matches only `GENERAL3_INTERCEPT_BUS_LOCK` at `vmcb.c:74` and `vmcb.h:68`. Still unfixed upstream.
  - `xsa-history.tsv`: only lists `XSA-267` (`488efc29e4e9`, lazy FPU `#NM` intercept) for `vmcb.c`; no XSA for `INVLPGB`, `TLBSYNC`, or `_general3_intercepts`.
  - Tracker (`/srv/qubes-lab/tracker`): `git grep` for `INVLPGB`, `TLBSYNC`, `MCOMMIT`, `GENERAL3_INTERCEPT`, and `construct_vmcb` found no existing report or advisory (only `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:188` noting `WAITPKG`/`MONITOR`/`RDPRU`, and `EXP-U56` diff review noting bus-lock/vNMI).

- **Comparison with r43:**
  `r43` (Xen 4.19.6) has the exact same defect: `xen/arch/x86/include/asm/hvm/svm/vmcb.h` does not even name offset `0x14` (it is part of `u32 res01[10]` zeroed by `alloc_vmcb()`), so bits 0, 1, 3, and 4 of VMCB offset `0x14` are equally clear in `r43`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/vmcb.c:construct_vmcb -k 15`:
    - `xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_prepare4vmrun` (rank 5, score 0.7909): copies/ORs `n1vmcb->_general1_intercepts` and `_general2_intercepts` into `n2vmcb` (`nestedsvm.c:394-397`), and does not propagate `_general3_intercepts` at all (so even `GENERAL3_INTERCEPT_BUS_LOCK` is dropped for L2 if nested SVM is enabled; nested SVM is off by default in Qubes).
    - `xen/arch/x86/hvm/vmx/vmcs.c:construct_vmcs` (rank 13, score 0.7525): Intel VT-x has no `INVLPGB`/`TLBSYNC` broadcast instruction; VMX explicitly gates `INVPCID` via `SECONDARY_EXEC_ENABLE_INVPCID` (`vmcs.c:332,1155`) and `WAITPKG` via `SECONDARY_EXEC_ENABLE_USR_WAIT_PAUSE` (unset).
    - `xen/arch/x86/hvm/svm/svm.c:svm_vmcb_restore` (rank 4, score 0.7946): does not modify `_general*_intercepts`; inherits the zeroed `_general3_intercepts` bits from `construct_vmcb`.
  - `xenidx.py query --tree r44 "VMCB or VMCS instruction intercept setup for HVM guest" -k 15`:
    - Top hits were `construct_vmcb`, `nsvm_vmcb_prepare4vmrun`, and `construct_vmcs` (all checked above); no other SVM VMCB intercept initializer exists in Xen.

- **Optional features / parameters:**
  - `virt_mode` (`pvh` / `hvm`): Qubes default is `pvh` for AppVMs without PCI devices and `hvm` for PCI driver domains (`sys-net`, `sys-usb`) and HVM qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`, `templates/libvirt/xen.xml:38-55`). Guest cannot change it; both modes use SVM VMCBs on AMD hosts.
  - `hap` (NPT): Qubes default is enabled (`libxl_create.c:41-42`, `# CONFIG_SHADOW_PAGING is not set` in `xen/.config`). Guest cannot change it.
  - `asid` (`opt_asid_enabled`): Xen default is `true` (`xen/arch/x86/hvm/asid.c:17`); even if dom0 sets `asid=0`, every pCPU uses ASID `1` simultaneously (`svm/asid.c:41`), making ASID collision across pCPUs 100% deterministic. Guest cannot change it.
  - `nestedhvm`: Qubes default is `false` (`templates/libvirt/xen.xml:25-27`, `libxl_create.c:437`). Not required for this lead.

- **Ratings:**
  - `defect: high` — `construct_vmcb()` omits the AMD SVM general3 intercepts for `INVLPGB` (bit 0), `INVLPGB_ILLEGAL` (bit 1), and `TLBSYNC` (bit 4) (as well as `MCOMMIT` bit 3) even though Xen hides these instructions from guest CPUID and uses per-pCPU (non-global) ASIDs that collide across cores.
  - `trigger under Qubes defaults: high` — Every default HVM and PVH qube on any AMD Zen 3+ Qubes host runs its own kernel at CPL=0 with these intercept bits clear and can execute `INVLPGB` and `TLBSYNC` directly without any non-default Xen or Qubes setting.

---

## LEAD X44-0049-02 | xen/arch/x86/hvm/svm/vmcb.c:254 | svm_vmcb_dump() accesses curr->arch.hvm.svm.vmcb without checking is_hvm_vcpu(curr) (PV/HVM union confusion)

- **Path from attacker to the line:**
  1. Dom0 triggers Xen debug key `'v'` via `XEN_SYSCTL_debug_keys` (`xl debug-keys v`) or physical serial console input -> `vmcb_dump()` (`xen/arch/x86/hvm/svm/vmcb.c:399-430`) -> `svm_vmcb_dump("key_handler", v->arch.hvm.svm.vmcb)` (`xen/arch/x86/hvm/svm/vmcb.c:421`).
  2. Note: the other caller `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2619` on `VMEXIT_INVALID`) always runs with an HVM/PVH `current` vCPU and does not trigger the union mismatch.
  3. On `vmcb_dump()`, `current` is normally a PV vCPU (dom0 when invoked via `xl debug-keys v`, or whichever vCPU was interrupted by a serial console IRQ — potentially a PV64 stub domain). `svm_vmcb_dump()` executes line 254 without checking `is_hvm_vcpu(curr)`.

- **What the attacker controls and what goes wrong:**
  Code in `xen/arch/x86/hvm/svm/vmcb.c:246-256` and `xen/arch/x86/include/asm/domain.h:633-637`:
  ```c
  /* xen/arch/x86/hvm/svm/vmcb.c:246-256 */
  void svm_vmcb_dump(const char *from, const struct vmcb_struct *vmcb)
  {
      struct vcpu *curr = current;

      /*
       * If we are dumping the VMCB currently in context, some guest state may
       * still be cached in hardware.  Retrieve it.
       */
      if ( vmcb == curr->arch.hvm.svm.vmcb )
          svm_sync_vmcb(curr, vmcb_in_sync);
  ```
  ```c
  /* xen/arch/x86/include/asm/domain.h:633-637 */
      /* Virtual Machine Extensions */
      union {
          struct pv_vcpu pv;
          struct hvm_vcpu hvm;
      };
  ```
  - **Consequence 1 (`shown`):** Whenever `vmcb_dump()` runs while `current` is a PV vCPU (dom0 or a PV64 stub domain) or the idle vCPU, `curr->arch.hvm.svm.vmcb` reads bytes from the overlapping `struct pv_vcpu` union member (in `struct arch_vcpu`), violating the active union member.
  - **Consequence 2 (`inferred`):** If the overlapping 64-bit `struct pv_vcpu` field on `curr` equals any HVM vCPU's `vmcb` pointer (for instance, if the overlapping field is a guest-writable canonical 64-bit pointer in a PV stub domain that happens to be `current` during a serial `'v'` keyhandler interrupt and knows/guesses a xenheap VMCB address), `svm_sync_vmcb(curr, vmcb_in_sync)` (`svm.c:579-598`) executes on the PV vCPU: it inspects union-confused `curr->arch.hvm.svm.vmcb_sync_state`, potentially executes `svm_vmsave_pa(curr->arch.hvm.svm.vmcb_pa)` with a union-confused physical address (triggering `#GP` / host crash or corrupting physical memory), and overwrites `curr->arch.hvm.svm.vmcb_sync_state` (corrupting `curr->arch.pv`).
  - Note per threat model: `vmcb_dump` is a dom0/serial-console debug keyhandler that an untrusted guest cannot invoke on its own; recorded here because it is a clear union-type-confusion bug in `vmcb.c:254`.

- **Preconditions under Qubes defaults:**
  - Host CPU: AMD with SVM.
  - Trigger: dom0 administrator explicitly invokes debug key `'v'` (`xl debug-keys v` or serial console key `'v'`), with at least one initialized HVM/PVH domain present.
  - For attacker influence on the union field: a PV64 stub domain would also have to be `current` on the CPU handling a serial console `'v'` interrupt and match an HVM VMCB kernel virtual address.
  - Could not establish from source alone: exact compiler-emitted byte offset of `hvm.svm.vmcb` vs `pv` fields without inspecting `xen-syms` DWARF (both structs are ~400-520 bytes, placing `hvm.svm.vmcb` inside `struct pv_vcpu`).

- **Decisive observation for a lab test:**
  Compare `offsetof(struct arch_vcpu, hvm.svm.vmcb)` against `struct pv_vcpu` in `xen-syms` DWARF, and observe via Xen debug key `'v'` (`xl debug-keys v` from PV dom0) that `svm_vmcb_dump()` evaluates `curr->arch.hvm.svm.vmcb` while `is_hvm_vcpu(current)` is false.

- **Duplicate search:**
  - Upstream newest tree (`ssh aws /srv/qubes-lab/repos/xen`, commit `119f9b8f47`): `vmcb.c:261` still has `if ( vmcb == curr->arch.hvm.svm.vmcb )` without `is_hvm_vcpu(curr)`. Note that xen-devel patch series `[PATCH v8 04/65] x86/svm: Pass struct vcpu to svm_vmcb_dump()` (referenced in tracker `work/EXP-U67-ver/logs/xen-devel-idx/2026-12.html:3913`) is in flight on xen-devel and would eliminate the bug by comparing `v == current` directly, but is not yet merged in 4.22.0 or 4.23-unstable (`119f9b8f47`).
  - `xsa-history.tsv`: no XSA for `svm_vmcb_dump`.
  - Tracker (`/srv/qubes-lab/tracker`): `git grep svm_vmcb_dump` returned only `EXP-U56` diff excerpts and the `xen-devel` mail index entry above; no bug/advisory filed for this union confusion.

- **Comparison with r43:**
  `r43` (Xen 4.19.6) has the exact same code in `xen/arch/x86/hvm/svm/svmdebug.c:27` (`if ( vmcb == curr->arch.hvm.svm.vmcb )`), before commit `0a55f32a2c` moved `svm_vmcb_dump` into `vmcb.c`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/vmcb.c:svm_vmcb_dump -k 15`:
    - `xen/arch/x86/hvm/vmx/vmcs.c:vmcs_dump_vcpu` (rank 4, score 0.7993): takes `struct vcpu *v` and checks `if ( v == current )` (`vmcs.c:1974`) — clean, no union confusion.
    - `xen/arch/x86/traps.c:vcpu_show_execution_state` (rank 14, score 0.7381): takes `struct vcpu *v`, checks `if ( v == current )` (`traps.c:930`) and `is_hvm_vcpu(v)` (`traps.c:945`) — clean.
    - `xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_dump` (rank 12, score 0.7417): uses `vcpu_vpmu(v)` (outside the `pv`/`hvm` union) — clean.
  - `xenidx.py query --tree r44 "access current arch.hvm without checking is_hvm_vcpu union confusion" -k 15`:
    - Returned `is_hvm_vcpu`, `arch_initialise_vcpu`, `hvm_get_reg`, `hvm_get_cpl`, `hvm_guest_x86_mode`, `hvm_vcpu_initialise`, etc.; none of the chunk's other functions access `current->arch.hvm` unguarded.

- **Optional features / parameters:**
  - Debug key `'v'` (`vmcb_dump`): always registered on AMD SVM hosts (`setup_vmcb_dump()` in `vmcb.c:432-435`), accessible only to dom0 (`XEN_SYSCTL_debug_keys`) or physical serial console. Guest cannot invoke it.

- **Ratings:**
  - `defect: medium` — Clear C union type confusion (`curr->arch.hvm.svm.vmcb` read on PV/idle `current`) that could invoke `svm_sync_vmcb()` on a PV vCPU if the overlapping field matched an HVM VMCB address; trivial fix (`is_hvm_vcpu(curr) && ...` or passing `struct vcpu *v`).
  - `trigger under Qubes defaults: low` — Requires dom0 or physical serial console operator to invoke debug key `'v'`; not triggerable by an untrusted guest alone.
