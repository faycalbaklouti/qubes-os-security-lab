# Findings: X44-0048 (`xen/arch/x86/hvm/svm/svm.c:2499-3074`)

## LEAD X44-0048-01 | xen/arch/x86/hvm/svm/svm.c:2563 | Unchecked NULL dereference of nv->nv_vvmcx after L2 VMLOAD/VMSAVE unmaps virtual VMCB

- **Path from the attacker to the line:**
  1. An HVM/PVH guest running on an AMD host with nested virtualization enabled (`nestedhvm_enabled(v->domain)`) sets `EFER.SVME = 1` and launches an L2 guest via `VMRUN`, entering L2 guest mode (`nv_guestmode == 1`, `nv->nv_vvmcx != NULL`, `nv->nv_vvmcxaddr == L1_VMCB_GPA`). Because `nsvm_vmcb_prepare4vmrun()` copies `ns_vmcb->_efer` into `v->arch.hvm.guest_efer` (`xen/arch/x86/hvm/svm/nestedsvm.c:464`) and `svm_vmcb_isvalid()` requires `EFER_SVME` to be set (`xen/arch/x86/hvm/svm/nestedsvm.c:576` -> `xen/arch/x86/hvm/svm/vmcb.c:340`), `nsvm_efer_svm_enabled(v)` is true while executing L2.
  2. L2 executes `VMLOAD` or `VMSAVE` at CPL 0 with a guest-controlled `regs->rax` pointing to an unmapped or read-only GPA distinct from `nv->nv_vvmcxaddr`, triggering a VMEXIT handled by L0 (`NESTEDHVM_VMEXIT_HOST`):
     - On AMD CPUs without `cpu_has_svm_vloadsave` (e.g., Zen 1): `n1vmcb->_general2_intercepts` keeps `GENERAL2_INTERCEPT_VMLOAD | GENERAL2_INTERCEPT_VMSAVE` (`vmcb.c:62`), which `nsvm_vmcb_prepare4vmrun()` ORs into `n2vmcb->_general2_intercepts` (`nestedsvm.c:396-397`). Leaving those bits clear in L1's `ns_vmcb->_general2_intercepts` causes `nestedsvm_check_intercepts()` to return `NESTEDHVM_VMEXIT_HOST`.
     - Even on AMD CPUs with `cpu_has_svm_vloadsave` (Zen 2+): on a first `VMRUN`, L1 leaves `GENERAL2_INTERCEPT_VMLOAD` clear in `ns_vmcb->_general2_intercepts` so `svm->ns_general2_intercepts` caches it as 0 (`nestedsvm.c:369`) and the subsequent VMEXIT records `svm->ns_ovvmcb_pa = nv->nv_vvmcxaddr` (`nestedsvm.c:955`). On a second `VMRUN` using the same VMCB GPA, L1 sets `ns_vmcb->cleanbits.intercepts = 1` while setting `GENERAL2_INTERCEPT_VMLOAD` in `ns_vmcb->_general2_intercepts`. `nestedsvm.c:363` skips reloading `svm->ns_general2_intercepts`, while `nestedsvm.c:396-397` ORs `ns_vmcb->_general2_intercepts` directly into `n2vmcb->_general2_intercepts` (taking precedence over `vloadsave_enable` per AMD APM). Hardware intercepts L2's `VMLOAD`, while `nsvm_vmcb_guest_intercepts_exitcode()` checks stale `svm->ns_general2_intercepts` (`0`) and returns `NESTEDHVM_VMEXIT_HOST`.
     - (A multi-vCPU L1 race on guest-writable `ns_vmcb->_general2_intercepts` between `nestedsvm.c:369` and `nestedsvm.c:576` can similarly route `VMEXIT_VMRUN` at `svm.c:2948` to `svm_vmexit_do_vmrun()` while `vcpu_guestmode == 1`.)
  3. `svm_asm_do_resume` (`xen/arch/x86/hvm/svm/entry.S:158`) -> `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2500`):
     - `vcpu_guestmode = 1` (`svm.c:2523-2524`).
     - `nestedsvm_check_intercepts(v, regs, exit_reason)` (`svm.c:2565`) returns `NESTEDHVM_VMEXIT_HOST` (`svm.c:2571-2572`), falling through into the main `switch (exit_reason)` with `vcpu_guestmode == 1`.
     - `case VMEXIT_VMLOAD:` (`svm.c:2951-2953`) or `case VMEXIT_VMSAVE:` (`svm.c:2954-2956`) calls `svm_vmexit_do_vmload()` (`svm.c:2163`) / `svm_vmexit_do_vmsave()` (`svm.c:2198`) -> `nsvm_get_nvmcb_page(v, regs->rax)` (`svm.c:2138-2160`) -> `nestedsvm_vmcb_map(v, regs->rax)` (`nestedsvm.c:22-52`).
     - `nestedsvm_vmcb_map()` unmaps L1's virtual VMCB, sets `nv->nv_vvmcx = NULL` and `nv->nv_vvmcxaddr = INVALID_PADDR`, fails `hvm_map_guest_frame_rw()` on the invalid/read-only GPA, and returns `0`.
     - `svm_vmexit_do_vmload()`/`vmsave()` injects `#GP(0)` and returns while the vCPU remains in L2 guest mode (`nv_guestmode == 1`) with `nv->nv_vvmcx == NULL`.
  4. On the next VMEXIT from L2 (or immediately on the injected `#GP(0)` if L1 intercepts `#GP`, via `hvm_inject_event()` -> `nsvm_vcpu_vmexit_event()` -> `nsvm_vcpu_switch()` -> `nestedsvm_vcpu_vmexit()` -> `nsvm_vmcb_prepare4vmexit()` at `nestedsvm.c:947,973`), `svm_vmexit_handler()` executes `svm.c:2550-2564` and dereferences `ns_vmcb->exitinfo1` with `ns_vmcb == NULL`.

- **What the attacker controls and what goes wrong:**
  The L1/L2 guest controls `regs->rax` (the GPA operand to `VMLOAD`/`VMSAVE`) and `ns_vmcb` fields (`_general2_intercepts`, `cleanbits.intercepts`). In `svm_vmexit_handler()`:
  ```c
  /* xen/arch/x86/hvm/svm/svm.c:2550-2565 */
  if ( vcpu_guestmode )
  {
      enum nestedhvm_vmexits nsret;
      struct nestedvcpu *nv = &vcpu_nestedhvm(v);
      struct vmcb_struct *ns_vmcb = nv->nv_vvmcx;
      uint64_t exitinfo1, exitinfo2;

      paging_update_nestedmode(v);

      /* Write real exitinfo1 back into virtual vmcb.
       * nestedsvm_check_intercepts() expects to have the correct
       * exitinfo1 value there.
       */
      exitinfo1 = ns_vmcb->exitinfo1;
      ns_vmcb->exitinfo1 = vmcb->exitinfo1;
      nsret = nestedsvm_check_intercepts(v, regs, exit_reason);
  ```
  And in the dispatch switch below it (lacking any `vcpu_guestmode` check, unlike `VMEXIT_VMMCALL` at `svm.c:2916` or VMX's `nvmx_handle_vmx_insn()` at `vvmx.c:2087-2093`):
  ```c
  /* xen/arch/x86/hvm/svm/svm.c:2948-2956 */
  case VMEXIT_VMRUN:
      svm_vmexit_do_vmrun(regs, v, regs->rax);
      break;
  case VMEXIT_VMLOAD:
      svm_vmexit_do_vmload(vmcb, regs, v, regs->rax);
      break;
  case VMEXIT_VMSAVE:
      svm_vmexit_do_vmsave(vmcb, regs, v, regs->rax);
      break;
  ```
  Called through `nsvm_get_nvmcb_page()` (`svm.c:2144`):
  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:22-49 */
  int nestedsvm_vmcb_map(struct vcpu *v, uint64_t vmcbaddr)
  {
      struct nestedvcpu *nv = &vcpu_nestedhvm(v);

      if ( nv->nv_vvmcx != NULL && nv->nv_vvmcxaddr != vmcbaddr )
      {
          ASSERT(vvmcx_valid(v));
          hvm_unmap_guest_frame(nv->nv_vvmcx, 1);
          nv->nv_vvmcx = NULL;
          nv->nv_vvmcxaddr = INVALID_PADDR;
      }

      if ( !nv->nv_vvmcx )
      {
          bool writable;
          void *vvmcx = hvm_map_guest_frame_rw(paddr_to_pfn(vmcbaddr), 1,
                                               &writable);

          if ( !vvmcx )
              return 0;
  ```
  Consequences:
  1. `shown`: Unchecked NULL pointer dereference in Xen (`ns_vmcb->exitinfo1` at `svm.c:2563`, offset `0x78` from NULL) on the next L2 VMEXIT (or at `nestedsvm.c:973` if L1 intercepts `#GP`), causing a fatal hypervisor page fault and host crash (DoS). In debug builds, `ASSERT(nv->nv_vvmcx != NULL)` at `nestedsvm.c:763`/`1313` also trips if L1 intercepts `#GP`.
  2. `shown`: If `regs->rax` is a different valid writable guest GPA instead of an unmapped GPA, `nestedsvm_vmcb_map()` unmaps L1's virtual VMCB and silently replaces `nv->nv_vvmcx` and `nv->nv_vvmcxaddr` with the VMLOAD/VMSAVE target page while the vCPU remains in L2 guest mode, causing subsequent L2 VMEXIT state writes (`svm.c:2564`, `nestedsvm.c:973-1105`) to corrupt that unrelated guest page instead of L1's VMCB.

- **Preconditions under Qubes defaults and unknowns:**
  - Host CPU must be AMD with SVM and required nested-SVM capabilities (`hap`, `lbrv`, `nrips`, `flushbyasid`, `decode`, `nestedsvm.c:1594-1599`).
  - Target domain must be an HVM or PVH domain with `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm = 1`) and `cpuid.extd.svm` enabled by dom0. XSM is off (`# CONFIG_XSM is not set`).
  - Not established from source alone: whether AMD silicon raises any unexpected fault before VMEXIT when both `n2vmcb->virt_ext.fields.vloadsave_enable == 1` and `n2vmcb->_general2_intercepts & GENERAL2_INTERCEPT_VMLOAD` are set on Zen 2+ (AMD APM Vol 2 specifies the intercept takes precedence; on CPUs without `cpu_has_svm_vloadsave`, `vloadsave_enable` is 0 and the intercept triggers unconditionally).

- **Decisive observation for a lab test:**
  On an AMD host running Xen `r44` (or `r43`) with a throwaway HVM domain explicitly configured with `nested_hvm=1`, have L1 launch an L2 guest where `n2vmcb` intercepts `VMLOAD` while `svm->ns_general2_intercepts` has `GENERAL2_INTERCEPT_VMLOAD` clear, then execute `VMLOAD` in L2 with an unmapped GPA in `RAX` followed by any exiting instruction (e.g., `CPUID`). Observe Xen logging `VMLOAD: mapping failed, injecting #GP` followed immediately by a Xen hypervisor fatal page fault at address `0x0000000000000078` in `svm_vmexit_handler` (or `0x000000000000005c` in `nsvm_vmcb_prepare4vmexit` if `#GP` is intercepted by L1).

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): `git log -L 2562,2590:xen/arch/x86/hvm/svm/svm.c` and `git log -L 2137,2226:xen/arch/x86/hvm/svm/svm.c` confirm `svm.c:2566,2575-2576`, `svm.c:2964-2969`, and `nestedsvm.c:23-53` are unchanged except for the `struct vmcb_struct` -> `struct vmcb` rename (`97bf370375`). Not fixed upstream.
  - `xsa-history.tsv`: none of the 12 XSAs for `svm.c` (`XSA-27,110,156,191,196,260,267,269,293,348,444,454`) address `nestedsvm_vmcb_map` unmapping `nv->nv_vvmcx` during L2 `VMLOAD`/`VMSAVE`.
  - Tracker grep (`/srv/qubes-lab/tracker`): grep for `svm_vmexit_handler`, `nestedsvm_vmcb_map`, and `VMEXIT_VMLOAD` found no prior finding or advisory.

- **Comparison with `r43`:**
  Present identically in `r43` (`xen/arch/x86/hvm/svm/svm.c:2580-2595,2972-2977` and `xen/arch/x86/hvm/svm/nestedsvm.c:39-69`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_vmexit_handler -k 15`: top relevant hits checked:
    - `xen/arch/x86/hvm/vmx/vmx.c:vmx_vmexit_handler` (rank 2, 0.8940) and `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_n2_vmexit_handler` (rank 3, 0.8761) and `nvmx_handle_vmx_insn` (rank 10, 0.8126): checked `vvmx.c:2087-2093` and `vvmx.c:2486-2498`. Unlike SVM, VMX forces all VMX instructions (`VMCLEAR`, `VMPTRLD`, `VMLAUNCH`, `VMRESUME`, etc.) to be injected to L1 in `nvmx_n2_vmexit_handler()` AND explicitly checks `if ( nestedhvm_vcpu_in_guestmode(curr) ) { ASSERT_UNREACHABLE(); domain_crash(curr->domain); return X86EMUL_UNHANDLEABLE; }` in `nvmx_handle_vmx_insn()`. Not vulnerable to this variant.
    - `xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_vmexit_inject` (rank 4, 0.8722), `nestedsvm_vcpu_vmexit` (rank 5, 0.8701), `nestedsvm_vmexit_n2n1` (rank 12, 0.8087): these share the same assumption that `nv->nv_vvmcx != NULL` while in guestmode and form the secondary crash site (`nsvm_vmcb_prepare4vmexit` at `nestedsvm.c:947,973` and `nsvm_vcpu_vmexit_inject` at `nestedsvm.c:724,755`) if `#GP` triggers an L2->L1 exit immediately after `nestedsvm_vmcb_map()` fails.
  - `xenidx.py query --tree r44 "nested virtual vmcb or vmcs unmapped leaving null pointer dereferenced on vmexit" -k 15`: checked `vvmx.c:nvmx_purge_vvmcs` (rank 2, 0.8227 — only called from `nvmx_handle_vmxoff`/`nvmx_vcpu_destroy`/`nvmx_vcpu_reset`, not during L2 execution), `nestedsvm.c:nestedsvm_vmcb_map` (rank 4, 0.8116 — the exact helper unmapping `nv->nv_vvmcx`), and `svm.c:svm_vmexit_do_vmrun` (rank 12, 0.7627) / `svm_vmexit_do_vmsave` (rank 15, 0.7602 — the exact dispatch callees covered by this lead).

- **Optional features / Qubes defaults:**
  - `nested_hvm` (`XEN_DOMCTL_CDF_nested_virt` and CPUID `extd.svm`): **off by default** in Qubes OS. `qubes-core-admin/templates/libvirt/xen.xml` (lines 24-26) explicitly sets `<feature name='vmx' policy='disable'/>` and `<feature name='svm' policy='disable'/>` for every non-PV qube, and `tools/libs/light/libxl_create.c:437` sets `libxl_defbool_setdefault(&b_info->nested_hvm, false)`. A guest cannot enable `nested_hvm` or set `EFER.SVME` (`hvm_efer_valid()` at `xen/arch/x86/hvm/hvm.c:969` rejects `EFER_SVME` unless `p->extd.svm && nestedhvm_enabled(d)`).
  - `cpu_has_svm_vloadsave` (hardware CPUID 0x8000000A EDX bit 15): hardware-dependent (off on Zen 1, on on Zen 2+); guest cannot change it, and the bug is reachable both without `vloadsave` (directly) and with `vloadsave` (via `cleanbits.intercepts = 1` mismatch at `nestedsvm.c:363,396-397`).

- **Ratings:**
  - `defect: high` — Unchecked NULL pointer dereference in Xen hypervisor (`svm.c:2563`) causing a host crash, plus virtual VMCB pointer corruption when `regs->rax` is a valid writable GPA; still unfixed in upstream 4.23-unstable.
  - `trigger under Qubes defaults: low` — Requires `nested_hvm` (`XEN_DOMCTL_CDF_nested_virt` + `cpuid.extd.svm`), which Qubes explicitly disables by default for all qubes and which no guest can enable.

---

## LEAD X44-0048-02 | xen/arch/x86/hvm/svm/svm.c:2565 | L2 VMEXIT_RDPRU (and VMEXIT_EXCEPTION_CP) forwarded to nestedsvm_check_intercepts hits BUG() at nestedsvm.c:904

- **Path from the attacker to the line:**
  1. An HVM/PVH guest running on an AMD Zen 2+ host with nested virtualization enabled (`nestedhvm_enabled(v->domain)`) creates an L1 VMCB where `construct_vmcb()` unconditionally sets `GENERAL2_INTERCEPT_RDPRU` in `n1vmcb->_general2_intercepts` (`xen/arch/x86/hvm/svm/vmcb.c:67`).
  2. When L1 runs `VMRUN` to enter L2, `nsvm_vmcb_prepare4vmrun()` merges `n2vmcb->_general2_intercepts = n1vmcb->_general2_intercepts | ns_vmcb->_general2_intercepts` (`xen/arch/x86/hvm/svm/nestedsvm.c:396-397`), so `GENERAL2_INTERCEPT_RDPRU` is unconditionally set in `n2vmcb`.
  3. Any code inside L2 (including unprivileged CPL 3 userspace on AMD Zen 2+ CPUs supporting `RDPRU`) executes `RDPRU` (`0x0f 0x01 0xfd`), triggering hardware VMEXIT with `exit_reason = VMEXIT_RDPRU` (`142`, `0x8e`). (Similarly, if L1 sets bit 21 (`X86_EXC_CP`) in `ns_vmcb->_exception_intercepts` and L2 raises `#CP` when CET is active, hardware exits with `VMEXIT_EXCEPTION_CP` (`85`, `0x55`).)
  4. `svm_asm_do_resume` (`xen/arch/x86/hvm/svm/entry.S:158`) -> `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2500`):
     - `vcpu_guestmode = 1` (`svm.c:2523-2524`).
     - Calls `nestedsvm_check_intercepts(v, regs, exit_reason)` (`svm.c:2565`) -> `nsvm_vmcb_guest_intercepts_exitcode(v, regs, exitcode)` (`xen/arch/x86/hvm/svm/nestedsvm.c:851-933`).
     - `VMEXIT_RDPRU` (`142`) falls outside `case VMEXIT_VMRUN ... VMEXIT_XSETBV:` (`128..141`, `nestedsvm.c:888`) and hits `default: BUG();` at `nestedsvm.c:904`.

- **What the attacker controls and what goes wrong:**
  In `svm_vmexit_handler()`:
  ```c
  /* xen/arch/x86/hvm/svm/svm.c:2565 */
  nsret = nestedsvm_check_intercepts(v, regs, exit_reason);
  ```
  Although `svm_vmexit_handler()` handles `VMEXIT_RDPRU` for non-nested guests (`svm.c:2944`), every L2 exit is first passed unconditionally to `nestedsvm_check_intercepts()` (`nestedsvm.c:1216`) -> `nsvm_vmcb_guest_intercepts_exitcode()` (`nestedsvm.c:851-906`), where the switch omits `VMEXIT_RDPRU` (`142`, immediately after `VMEXIT_XSETBV` `141`) and `VMEXIT_EXCEPTION_CP` (`85`, after `VMEXIT_EXCEPTION_XF` `83`):
  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:876-906 */
  case VMEXIT_EXCEPTION_DE ... VMEXIT_EXCEPTION_XF:
      exit_bits = 1ULL << (exitcode - VMEXIT_EXCEPTION_DE);
      if ( svm->ns_exception_intercepts & exit_bits )
          break;
      return 0;
  ...
  case VMEXIT_VMRUN ... VMEXIT_XSETBV:
      exit_bits = 1ULL << (exitcode - VMEXIT_VMRUN);
      if ( svm->ns_general2_intercepts & exit_bits )
          break;
      return 0;
  ...
  default:
      gdprintk(XENLOG_ERR, "Illegal exitcode %#"PRIx64"\n", exitcode);
      BUG();
      break;
  ```
  Note: the root-cause missing `case` and `BUG()` sit in callee `xen/arch/x86/hvm/svm/nestedsvm.c:888-904` (chunk `X44-0044`), reached directly from `svm_vmexit_handler()` at `svm.c:2565`.
  Consequences:
  1. `shown`: In both `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6-9), executing `RDPRU` anywhere inside an L2 guest (even ring 3) on an AMD Zen 2+ host immediately hits `BUG()` at `nestedsvm.c:904` and panics the Xen host (DoS).
  2. `shown`: In `r44` and `r43`, if L1 sets bit 21 in `ns_vmcb->_exception_intercepts` (or any other unhandled intercept bit supported by the CPU) and L2 triggers that exit (`VMEXIT_EXCEPTION_CP = 85`, etc.), `nestedsvm.c:904` likewise hits `BUG()` and panics the host.

- **Preconditions under Qubes defaults and unknowns:**
  - AMD host with SVM and `RDPRU` support (AMD Zen 2 and newer) plus nested-SVM capabilities (`nestedsvm.c:1594-1599`).
  - Target domain must be an HVM/PVH domain with `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm = 1`) and `cpuid.extd.svm` enabled by dom0. XSM is off (`# CONFIG_XSM is not set`).
  - No unknowns for `RDPRU`: `GENERAL2_INTERCEPT_RDPRU` is unconditionally set in `vmcb.c:67` and merged in `nestedsvm.c:396-397`, and `RDPRU` requires no `CR4` enable bit or CPL 0 on Zen 2+.

- **Decisive observation for a lab test:**
  On an AMD Zen 2+ host running Xen `r44` (4.22.0) or `r43` (4.19.6-9) with a throwaway HVM domain explicitly configured with `nested_hvm=1`, launch any L2 guest and execute a single `rdpru` instruction (`0f 01 fd`) inside L2. Observe Xen logging `Illegal exitcode 0x8e` followed immediately by a `Xen BUG at arch/x86/hvm/svm/nestedsvm.c:904` host crash.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): **partially fixed post-4.22** by commit `d1a5335baaa1` (2026-09-04, `"nestedsvm: Crash domain rather than Xen on unexpected VMEXIT"`), which replaced `BUG();` with `domain_crash(v->domain);` at `nestedsvm.c:907` (note `VMEXIT_RDPRU` is still absent from `case VMEXIT_VMRUN ... VMEXIT_XSETBV:`, so on 4.23-unstable L2 executing `RDPRU` crashes the L1+L2 domain rather than Xen; neither `r44` 4.22.0 nor `r43` 4.19.6-9 carries `d1a5335baaa1`).
  - `xsa-history.tsv`: no XSA entry for `svm.c` or `nestedsvm.c` covers this.
  - Tracker grep (`/srv/qubes-lab/tracker`): grep for `VMEXIT_RDPRU` and `nsvm_vmcb_guest_intercepts` returned no prior finding or advisory.

- **Comparison with `r43`:**
  Present identically in `r43`: `xen/arch/x86/hvm/svm/vmcb.c:63` sets `GENERAL2_INTERCEPT_RDPRU`, `xen/arch/x86/hvm/svm/svm.c:2595` calls `nestedsvm_check_intercepts()`, and `xen/arch/x86/hvm/svm/nestedsvm.c:965-982` ends `case VMEXIT_VMRUN ... VMEXIT_XSETBV:` before `VMEXIT_RDPRU` and hits `default: BUG();` at `nestedsvm.c:981`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/svm.c:svm_vmexit_handler -k 15`: checked `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_n2_vmexit_handler` (rank 3, 0.8761, lines 2430-2768) — its `default:` branch at `vvmx.c:2760-2764` calls `domain_crash(v->domain)`, not `BUG()`.
  - `xenidx.py query --tree r44 "nested virtualization intercept check switch missing vmexit exitcode hitting BUG" -k 15`: checked `nestedsvm.c:nestedsvm_vcpu_vmexit` (rank 1, 0.8598 — `BUG()` at line 1329 only on impossible `NESTEDHVM_VMEXIT_HOST` from `nestedsvm_vmexit_n2n1`), `nestedsvm.c:nestedsvm_check_intercepts` (rank 2, 0.8499 — `BUG()` at line 1250 only on host shadow + guest shadow paging, unreachable with HAP), and `nestedsvm.c:nsvm_vmcb_guest_intercepts_exitcode` (rank 3, 0.8402 — exact `BUG()` site at line 904).

- **Optional features / Qubes defaults:**
  - `nested_hvm` (`XEN_DOMCTL_CDF_nested_virt` and CPUID `extd.svm`): **off by default** in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml` lines 24-26 disable `vmx` and `svm`; `tools/libs/light/libxl_create.c:437` defaults `nested_hvm` to `false`). A guest cannot enable it.

- **Ratings:**
  - `defect: high` — Unconditional `BUG()` host crash in both `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6-9) on any L2 `RDPRU` instruction (already fixed to `domain_crash` in upstream 4.23-unstable commit `d1a5335baaa1`; root-cause switch/BUG is in callee `nestedsvm.c:888-904`).
  - `trigger under Qubes defaults: low` — Requires `nested_hvm` (`XEN_DOMCTL_CDF_nested_virt` + `cpuid.extd.svm`), explicitly disabled by default in Qubes OS and unchangeable by guests.
