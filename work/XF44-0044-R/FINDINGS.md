# Findings — Chunk X44-0044 (`r44` `xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`)

All line citations below refer to `/srv/lanes/xenwave/trees/r44/` (Xen 4.22.0 + Qubes `main` queue) unless explicitly labeled `r43` or `4.23-unstable`.

## LEAD X44-0044R-01 | xen/arch/x86/hvm/svm/nestedsvm.c:113 | Circular page/domain refcount deadlock prevents destroying nested-SVM domains (permanent zombie domain and memory leak)

- **Path from attacker to the line:**
  1. An HVM or PVH guest on an AMD SVM host with nested virtualization enabled (`XEN_DOMCTL_CDF_nested_virt`) enables `EFER.SVME` (`WRMSR MSR_EFER` -> `xen/arch/x86/hvm/hvm.c:969,2113`) and executes `VMRUN`, `VMLOAD`, or `VMSAVE` with `rax` pointing to a writable guest RAM page.
  2. `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2948-2956`) calls `svm_vmexit_do_vmrun()` (`svm.c:2126`) or `svm_vmexit_do_vmload()`/`svm_vmexit_do_vmsave()` -> `nsvm_get_nvmcb_page()` (`svm.c:2144`) -> `nestedsvm_vmcb_map()` (`xen/arch/x86/hvm/svm/nestedsvm.c:22-52`).
  3. `nestedsvm_vmcb_map()` (`nestedsvm.c:37`) calls `hvm_map_guest_frame_rw(paddr_to_pfn(vmcbaddr), 1, &writable)` -> `_hvm_map_guest_frame()` (`xen/arch/x86/hvm/hvm.c:2706-2749`), which acquires a guest page reference via `check_get_page_from_gfn()` -> `get_page(page, d)`, appends a `struct hvm_write_map` to `d->arch.hvm.write_map.list`, and stores the persistent global mapping in `nv->nv_vvmcx`.
  4. When the domain exits, crashes, or is destroyed by dom0 (`domain_kill()` at `xen/common/domain.c:1306-1356`), Xen runs `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2505-2612`) -> `hvm_domain_relinquish_resources(d)` (`xen/arch/x86/hvm/hvm.c:742-765`).
  5. `hvm_domain_relinquish_resources()` (`hvm.c:749-750`) checks `hvm_funcs.nhvm_domain_relinquish_resources`, which is `NULL` in `svm_function_table` (`xen/arch/x86/hvm/svm/svm.c:2414-2422`).
  6. The only teardown call that unmaps `nv->nv_vvmcx` is `nsvm_vcpu_destroy()` (`nestedsvm.c:113`), reached solely from `complete_domain_destroy()` (`xen/common/domain.c:1503`) -> `arch_vcpu_destroy()` (`xen/arch/x86/domain.c:586`) -> `hvm_vcpu_destroy()` (`hvm.c:1698`) -> `nestedhvm_vcpu_destroy()` (`xen/arch/x86/hvm/nestedhvm.c:71`), which only runs after `d->refcnt` reaches 0.

- **What the attacker controls and what goes wrong:**
  The guest controls whether any vCPU executes `VMRUN`, `VMLOAD`, or `VMSAVE` on a writable guest RAM frame (establishing `nv->nv_vvmcx != NULL`) and then shuts down or crashes without first clearing `EFER.SVME`.

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:85-123 */
  void cf_check nsvm_vcpu_destroy(struct vcpu *v)
  {
      struct nestedvcpu *nv = &vcpu_nestedhvm(v);
      struct nestedsvm *svm = &vcpu_nestedsvm(v);

      if ( nv->nv_n1vmcx )
          v->arch.hvm.svm.vmcb = nv->nv_n1vmcx;
      ...
      hvm_unmap_guest_frame(nv->nv_vvmcx, 1);
      nv->nv_vvmcx = NULL;
      if ( nv->nv_n2vmcx )
      {
          free_vmcb(nv->nv_n2vmcx);
          nv->nv_n2vmcx = NULL;
          nv->nv_n2vmcx_pa = INVALID_PADDR;
      }

      svm->ns_iomap = NULL;
  }
  ```

  ```c
  /* xen/arch/x86/hvm/hvm.c:749-750 */
      if ( hvm_funcs.nhvm_domain_relinquish_resources )
          alternative_vcall(hvm_funcs.nhvm_domain_relinquish_resources, d);
  ```

  ```c
  /* xen/arch/x86/hvm/svm/svm.c:2414-2422 — .nhvm_domain_relinquish_resources is absent */
      .nhvm_vcpu_initialise = nsvm_vcpu_initialise,
      .nhvm_vcpu_destroy = nsvm_vcpu_destroy,
      .nhvm_vcpu_reset = nsvm_vcpu_reset,
      .nhvm_vcpu_vmexit_event = nsvm_vcpu_vmexit_event,
      .nhvm_vcpu_p2m_base = nsvm_vcpu_hostcr3,
      .nhvm_vmcx_guest_intercepts_event = nsvm_vmcb_guest_intercepts_event,
      .nhvm_vmcx_hap_enabled = nsvm_vmcb_hap_enabled,
      .nhvm_intr_blocked = nsvm_intr_blocked,
      .nhvm_hap_walk_L1_p2m = nsvm_hap_walk_L1_p2m,
  ```

  Consequences:
  1. **Permanent zombie domain and resource leak (`shown`):** Because `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` is never called during `domain_relinquish_resources()`, each vCPU's mapped virtual VMCB page keeps `page->count_info >= 1`. `put_page()` (`xen/arch/x86/mm.c:2528`) never calls `free_domheap_page()`, so `d->tot_pages` remains `>= 1` (`xen/common/page_alloc.c:2996`), the page-backed domain reference is never dropped, `d->refcnt` remains `>= 1` after `domain_kill()` drops the creation reference (`xen/common/domain.c:1351`), and `complete_domain_destroy()` -> `nsvm_vcpu_destroy()` is never invoked. The destroyed domain persists forever as a zombie, leaking `struct domain`, all `struct vcpu` allocations, xenheap VMCB/MSRPM pages (7 pages per vCPU: `nv_n1vmcx`, `nv_n2vmcx`, `svm->msrpm`, `ns_cached_msrpm`, `ns_merged_msrpm`), the pinned guest VMCB page(s), `hvm_write_map` allocations, and (when `map_domain_page_global` uses `vmap`) global vmap slots.
  2. **Stale `v->arch.hvm.svm.vmcb_pa` and `nv->nv_vvmcxaddr` in `nsvm_vcpu_destroy()` (`shown`):** Even if `nsvm_vcpu_destroy()` is reached, lines 96-97 restore `v->arch.hvm.svm.vmcb = nv->nv_n1vmcx` without restoring `v->arch.hvm.svm.vmcb_pa = nv->nv_n1vmcx_pa`, leaving `vmcb_pa` pointing to the physical address of the freed `nv->nv_n2vmcx` after line 117 (`free_vmcb(nv->nv_n2vmcx)`). Line 114 also clears `nv->nv_vvmcx = NULL` without resetting `nv->nv_vvmcxaddr = INVALID_PADDR`. (Secondary hygiene defect; no subsequent teardown path in `r44` dereferences `vmcb_pa` or `nv_vvmcxaddr`.)

- **Preconditions under Qubes defaults:**
  - AMD SVM host CPU with nested-SVM capabilities (`hap`, `lbrv`, `nrips`, `flushbyasid`, `decode` per `start_nested_svm()` at `nestedsvm.c:1585-1595`).
  - Target domain is HVM or PVH with `XEN_DOMCTL_CDF_nested_virt` enabled at domain creation (not enabled under Qubes OS defaults; requires explicit dom0/toolstack configuration).
  - XSM is off (`# CONFIG_XSM is not set`); `CONFIG_DEBUG` is off (`# CONFIG_DEBUG is not set`, bug applies to both release and debug builds).
  - Could not establish whether any Qubes-supported user workflow or third-party extension enables `nested_hvm` on AMD hosts.

- **Decisive observation for a lab test:**
  Start an AMD HVM/PVH domain with `nested_hvm=1`, have the guest enable `EFER.SVME` and execute `VMRUN` (or `VMLOAD`/`VMSAVE`) on one writable RAM page, then destroy the domain (`xl destroy`). Observe `xl list` and Xen debug-key `q` (`xl debug-keys q; xl dmesg`): the domain remains permanently in dying/zombie state (`dying`, `refcnt=1`, `tot_pages>=1`) instead of being reaped, whereas a domain that did not map a VMCB (or after adding `.nhvm_domain_relinquish_resources`) is fully reaped.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`, Xen 4.23-unstable): **fixed upstream after Xen 4.22.0** by commit `4d069a84ee ("nestedsvm: Allow destroying the domain fully", 2026-06-30, Fixes: bcf557675d85)`, which adds `nsvm_domain_relinquish_resources()` and registers `.nhvm_domain_relinquish_resources = nsvm_domain_relinquish_resources` in `svm.c:2426`. Neither `r44` (Xen 4.22.0) nor `r43` (Xen 4.19.6) carries this commit. (Note: even after `4d069a84ee`, `nsvm_vcpu_destroy()` still leaves `v->arch.hvm.svm.vmcb_pa` unrestored and `nsvm_domain_relinquish_resources()` still does not reset `nv->nv_vvmcxaddr = INVALID_PADDR`.)
  - `xsa-history.tsv`: no XSA listed for `xen/arch/x86/hvm/svm/nestedsvm.c`.
  - Tracker (`/srv/qubes-lab/tracker/advisories/`, `docs/`, `proofs/`): no advisory, submission (`docs/submissions.md`), or proof mentions `nsvm_vcpu_destroy`.

- **Other tree (`r43`):**
  `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:102-140`, unmap at line 130, and `r43/xen/arch/x86/hvm/svm/svm.c:2460-2468`) has the **exact same vulnerable code** and likewise lacks `.nhvm_domain_relinquish_resources`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_destroy`: top hits `nvmx_vcpu_destroy` (`vvmx.c:144-184`), `svm_vcpu_destroy` (`svm.c:1113`), `svm_destroy_vmcb` (`vmcb.c:220`), `nestedhvm_vcpu_destroy` (`nestedhvm.c:69`), `hvm_vcpu_destroy` (`hvm.c:1689`). Checked `nvmx_vcpu_destroy` and `nvmx_domain_relinquish_resources` (`vvmx.c:193-202`, `vmx.c:2892`): VMX already fixed this exact bug in commit `a5ba0ff7c7 ("nvmx: fix resource relinquish for nested VMX")` by unmapping `nvcpu->nv_vvmcx`, `iobitmap`, and `msrbitmap` in `nvmx_domain_relinquish_resources()`, and `nvmx_vcpu_destroy()` restores `vmcs_pa = nvcpu->nv_n1vmcx_pa` (`vvmx.c:156-157`).
  - `xenidx.py query --tree r44 "unmap permanent guest frame mapping only during vcpu destroy instead of domain relinquish resources"`: top hits `hvm_unmap_guest_frame` (`hvm.c:2763`), `unmap_guest_area` (`domain.c:1965`), `viridian_unmap_guest_page` (`viridian.c:1080`), `event_fifo.c:unmap_guest_page` (`446`). Checked: `unmap_guest_area` is called in `domain_kill()` (`domain.c:1342`) and `domain_relinquish_resources()` (`arch/x86/domain.c:2545`), `viridian_domain_deinit()` is called in `hvm_domain_relinquish_resources()` (`hvm.c:752`), and `evtchn_destroy()` runs before `put_domain(d)` (`domain.c:1332`); SVM's `nv_vvmcx` is the sole unaddressed variant.

- **Optional features/modes/parameters required:**
  - `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm`): Qubes default is **off (`false`)**, set in `qubes-core-admin/templates/libvirt/xen.xml` (`<feature name='vmx' policy='disable'/>`, `<feature name='svm' policy='disable'/>`) and `tools/libs/light/libxl_create.c:468` (`libxl_defbool_setdefault(&b_info->nested_hvm, false)`). Guest cannot change it (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `hvm.c:4166,4442`; `XEN_DOMCTL_CDF_nested_virt` is dom0-only at `XEN_DOMCTL_createdomain`).
  - AMD SVM host with `hap`, `lbrv`, `nrips`, `flushbyasid`, `decode`: hardware-determined (`start_nested_svm()`, `nestedsvm.c:1585`), guest cannot change it.

- **Ratings:**
  - `defect: high` — Deterministic circular reference deadlock causing permanent zombie domains and leaking domain/vCPU/xenheap/guest memory on every nested-SVM guest teardown (independently confirmed by upstream fix `4d069a84ee`).
  - `trigger under Qubes defaults: low` — Unreachable under stock Qubes defaults because `XEN_DOMCTL_CDF_nested_virt` is disabled in `qubes-core-admin/templates/libvirt/xen.xml` and `libxl_create.c:468` and cannot be enabled by a guest; triggers reliably if an administrator enables nested virtualization on an AMD host.

---

## LEAD X44-0044R-02 | xen/arch/x86/hvm/svm/nestedsvm.c:904 | Guest-reachable `BUG()` host panic in `nsvm_vmcb_guest_intercepts_exitcode()` on `VMEXIT_RDPRU` and other unhandled hardware SVM exitcodes

- **Path from attacker to the line:**
  1. An HVM or PVH domain on AMD SVM with `nestedhvm_enabled(d)` runs an L2 guest via `VMRUN` (`nv_guestmode == 1`).
  2. Xen's `construct_vmcb()` (`xen/arch/x86/hvm/svm/vmcb.c:67`) unconditionally sets `GENERAL2_INTERCEPT_RDPRU` (`1 << 14`) in `n1vmcb->_general2_intercepts` (and sets `n1vmcb->_dr_intercepts = ~0u` at `vmcb.c:77`).
  3. `nsvm_vmcb_prepare4vmrun()` (`xen/arch/x86/hvm/svm/nestedsvm.c:388-397`) bitwise-ORs `n1vmcb` intercepts with guest `ns_vmcb` intercepts into `n2vmcb`, unconditionally enabling `GENERAL2_INTERCEPT_RDPRU` on `n2vmcb` and also allowing L1 to set bits 15..31 of `_general2_intercepts` (e.g. `EFER`/`CR0..15` write traps, exitcodes `0x8f..0x9f`) and bits 20..31 of `_exception_intercepts` (including `VMEXIT_EXCEPTION_CP = 0x55`).
  4. L2 executes `RDPRU` (`0F 01 FD`, available even at ring 3 on AMD Zen 2+ CPUs) — or triggers `#CP` (`0x55`) or an L1-enabled EFER/CR write trap (`0x8f..0x9f`) or `DR8..15` intercept (`0x28..0x2f`, `0x38..0x3f`).
  5. Hardware exits to L0 Xen with `vmcb->exitcode = VMEXIT_RDPRU` (`142`, `0x8e`) (or `0x55`, `0x8f..0x9f`, etc.).
  6. `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2565`) sees `vcpu_guestmode == 1` and calls `nestedsvm_check_intercepts(v, regs, exit_reason)` (`nestedsvm.c:1210`) -> `nsvm_vmcb_guest_intercepts_exitcode(v, regs, exitcode)` (`nestedsvm.c:851`).
  7. `exitcode` does not match any `case` in `nestedsvm.c:860-901` and falls into `default: BUG();` at `nestedsvm.c:904`.

- **What the attacker controls and what goes wrong:**
  Even an unprivileged L2 instruction (`RDPRU` on AMD Zen 2+) triggers `VMEXIT_RDPRU` (`142`) without L1 setting any special intercept bit, because Xen itself unconditionally enables `GENERAL2_INTERCEPT_RDPRU` in `vmcb.c:67`. L1 also directly controls all 32 bits of `ns_vmcb->_general2_intercepts` and `ns_vmcb->_exception_intercepts` merged into `n2vmcb` at `nestedsvm.c:392-397`.

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:869-906 */
      case VMEXIT_DR0_READ ... VMEXIT_DR7_READ:
      case VMEXIT_DR0_WRITE ... VMEXIT_DR7_WRITE:
          exit_bits = 1ULL << (exitcode - VMEXIT_DR0_READ);
          if ( svm->ns_dr_intercepts & exit_bits )
              break;
          return 0;

      case VMEXIT_EXCEPTION_DE ... VMEXIT_EXCEPTION_XF:
          exit_bits = 1ULL << (exitcode - VMEXIT_EXCEPTION_DE);
          if ( svm->ns_exception_intercepts & exit_bits )
              break;
          return 0;

      case VMEXIT_INTR ... VMEXIT_SHUTDOWN:
          exit_bits = 1ULL << (exitcode - VMEXIT_INTR);
          if ( svm->ns_general1_intercepts & exit_bits )
              break;
          return 0;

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

  Consequences:
  1. **Immediate Xen host panic (`shown`):** `VMEXIT_RDPRU` (`142`) exceeds `VMEXIT_XSETBV` (`141`), `VMEXIT_EXCEPTION_CP` (`85`) exceeds `VMEXIT_EXCEPTION_XF` (`83`), L1-set `_general2_intercepts` bits 15..31 produce exitcodes `143..159`, and `DR8..15` intercepts produce `40..47` / `56..63`. All reach `BUG()` at `nestedsvm.c:904`, unconditionally crashing the entire Xen host in both debug and release builds.

- **Preconditions under Qubes defaults:**
  - AMD SVM host with `nestedhvm_enabled(d)` enabled for an HVM/PVH domain (off by default in Qubes).
  - For `VMEXIT_RDPRU`: AMD Zen 2+ host CPU (`X86_FEATURE_RDPRU`, e.g., Ryzen 3000+/9000+ or EPYC Rome+); for `EFER`/`CR` write traps or `#CP`: host CPU supporting those AMD SVM intercepts.
  - Release build (`# CONFIG_DEBUG is not set`): `BUG()` is always active in release builds.

- **Decisive observation for a lab test:**
  On an AMD Zen 2+ host with a nested-SVM-enabled HVM/PVH guest running L2, execute the `RDPRU` instruction inside L2 (ring 0 or ring 3). Observe Xen console output showing `Illegal exitcode 0x8e` (in debug builds) followed by an immediate Xen `BUG` panic at `nestedsvm.c:904` (in both debug and release builds).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`, Xen 4.23-unstable): **host panic fixed upstream after Xen 4.22.0** by commit `d1a5335baa ("nestedsvm: Crash domain rather than Xen on unexpected VMEXIT", 2026-09-04, Fixes: 9a779e4fc161)`, which replaces `BUG();` with `domain_crash(v->domain);`. Neither `r44` (Xen 4.22.0) nor `r43` (Xen 4.19.6) includes `d1a5335baa`. (Note: even in 4.23-unstable, `VMEXIT_RDPRU` and `VMEXIT_EXCEPTION_CP` remain absent from the switch, so executing `RDPRU` in L2 still triggers `domain_crash()`.)
  - `xsa-history.tsv`: no XSA listed for `nestedsvm.c`.
  - Tracker (`/srv/qubes-lab/tracker/advisories/`, `docs/`, `proofs/`): no advisory, submission, or proof mentions `nsvm_vmcb_guest_intercepts_exitcode`.

- **Other tree (`r43`):**
  `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:928-1009`, `BUG()` at line 981, and `r43/xen/arch/x86/hvm/svm/vmcb.c:63` setting `GENERAL2_INTERCEPT_RDPRU`) has the **exact same vulnerable code**.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_exitcode`: top hits `nestedsvm_check_intercepts` (`1210-1278`, line 1251 `BUG()` is unreachable because `start_nested_svm` requires HAP), `nsvm_vmcb_guest_intercepts_event` (`935-940`, see LEAD `X44-0044R-03`), `nestedsvm_vcpu_vmexit` (`1305-1359`, line 1329 `BUG()` unreachable), `nestedsvm_vcpu_interrupt` (`1414-1457`, line 1445 `BUG()` unreachable because all 6 `enum hvm_intsrc` values are handled).
  - `xenidx.py query --tree r44 "switch on vmexit exitcode falling through to BUG for unhandled hardware intercept"`: checked `svm_vmexit_handler` (`svm.c:3046`, uses `svm_crash_or_fault(v)` rather than `BUG()`), `nvmx_n2_vmexit_handler` (`vvmx.c:2760`, uses `domain_crash(v->domain)` rather than `BUG()`), and `vmx_vmexit_handler` (`vmx.c:4865`, crashes domain). Only SVM's `nsvm_vmcb_guest_intercepts_exitcode` calls `BUG()`.

- **Optional features/modes/parameters required:**
  - `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm`): Qubes default **off (`false`)** (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_create.c:468`), guest cannot change it.
  - `GENERAL2_INTERCEPT_RDPRU`: unconditionally enabled by Xen (`vmcb.c:67`), guest cannot disable it; hardware `RDPRU` execution requires AMD Zen 2+.

- **Ratings:**
  - `defect: high` — Unconditional Xen hypervisor `BUG()` host panic triggered by executing `RDPRU` (even from ring 3) inside an L2 guest (confirmed by upstream fix `d1a5335baa`).
  - `trigger under Qubes defaults: low` — Requires `nested_hvm=1` on an AMD host, which is off by default in Qubes and cannot be enabled by a guest; trivial one-instruction trigger whenever nested SVM is enabled.

---

## LEAD X44-0044R-03 | xen/arch/x86/hvm/svm/nestedsvm.c:938 | Unbounded event vector in `nsvm_vmcb_guest_intercepts_event()` and `nsvm_vcpu_vmexit_event()` triggers host `BUG()` panic or misroutes VMEXITs

- **Path from attacker to the line:**
  1. A compromised stub domain for a nested-SVM-enabled HVM domain invokes `HYPERVISOR_dm_op(XEN_DMOP_inject_event)` (`xen/arch/x86/hvm/dm.c:523-534` -> `inject_event()` `dm.c:302-322`) with an arbitrary `uint8_t data->vector` (`0..255`) and `data->type` (neither field is validated in `dm.c`). (Alternatively, under `opt_hvm_fep` via `hvm_ud_intercept()` at `hvm.c:3882` or under `CONFIG_VM_EVENT` via `hvm_emulate_one_vm_event()` at `emulate.c:2920`, `x86_emulate()` decodes `INT n` into `X86_ET_SW_INT` with `vector` `0..255` at `x86_emulate.c:2407`.)
  2. When the target HVM vCPU resumes while in L2 guestmode (`nv_guestmode == 1`), `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:540-545`) calls `hvm_inject_event(&v->arch.hvm.inject_event)` (`hvm.c:1767`).
  3. `hvm_inject_event()` (`hvm.c:1780-1788`) does not filter on `event->type == X86_ET_HW_EXC` or `event->vector < 20` and calls `nhvm_vmcx_guest_intercepts_event(curr, event->vector, event->error_code)` -> `nsvm_vmcb_guest_intercepts_event()` (`nestedsvm.c:935-940`).
  4. `nsvm_vmcb_guest_intercepts_event()` (`nestedsvm.c:938-939`) calls `nsvm_vmcb_guest_intercepts_exitcode(v, guest_cpu_user_regs(), VMEXIT_EXCEPTION_DE + vector)` (`nestedsvm.c:851-933`).
  5. If `nsvm_vmcb_guest_intercepts_exitcode()` returns true, `hvm_inject_event()` (`hvm.c:1788`) calls `nsvm_vcpu_vmexit_event()` (`nestedsvm.c:760-768`), which calls `nestedsvm_vmexit_defer(v, VMEXIT_EXCEPTION_DE + event->vector, ...)`.

- **What the attacker controls and what goes wrong:**
  The stub domain (via `XEN_DMOP_inject_event`) controls `vector` (`0..255`) and `type`. Neither `hvm_inject_event()`, `nsvm_vmcb_guest_intercepts_event()`, nor `nsvm_vcpu_vmexit_event()` verifies that the event is a hardware exception or that `vector` lies within `VMEXIT_EXCEPTION_DE .. VMEXIT_EXCEPTION_XF` (`0..19`).

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:935-940 */
  bool cf_check nsvm_vmcb_guest_intercepts_event(
      struct vcpu *v, unsigned int vector, int errcode)
  {
      return nsvm_vmcb_guest_intercepts_exitcode(v,
          guest_cpu_user_regs(), VMEXIT_EXCEPTION_DE + vector);
  }
  ```

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:760-768 */
  int cf_check nsvm_vcpu_vmexit_event(
      struct vcpu *v, const struct x86_event *event)
  {
      ASSERT(vcpu_nestedhvm(v).nv_vvmcx != NULL);

      nestedsvm_vmexit_defer(v, VMEXIT_EXCEPTION_DE + event->vector,
                             event->error_code, event->cr2);
      return NESTEDHVM_VMEXIT_DONE;
  }
  ```

  Consequences:
  1. **Immediate Xen host panic (`shown`):** Passing any `vector` in `20..31` or `78..255` (for example `vector = 0x80` -> `VMEXIT_EXCEPTION_DE + 0x80 = 0xC0`) reaches `default: BUG();` at `nestedsvm.c:904`, crashing the Xen host in both `r44` and `r43`.
  2. **Exitcode aliasing and misrouted VMEXIT injection (`shown`):** Passing `vector` in `32..77` adds `64` (`VMEXIT_EXCEPTION_DE`) to produce unrelated exitcodes `96..141` (`VMEXIT_INTR .. VMEXIT_XSETBV`). For example, `vector = 0x20` (`32`) evaluates to `VMEXIT_INTR` (`96`) and `vector = 0x40` (`64`) evaluates to `VMEXIT_VMRUN` (`128`), causing `nsvm_vmcb_guest_intercepts_event()` to test `ns_general1_intercepts` / `ns_general2_intercepts` (or enter `VMEXIT_MSR`/`VMEXIT_IOIO` special cases!) and `nsvm_vcpu_vmexit_event()` to defer a spurious non-exception VMEXIT to L1. This persists even after upstream commit `d1a5335baa`.

- **Preconditions under Qubes defaults:**
  - AMD SVM host with `nestedhvm_enabled(d)` enabled on an HVM domain running with a stub domain (e.g., Qubes's default PV64 Linux stubdom for HVM qubes), with the HVM domain currently in L2 guestmode (`nv_guestmode == 1`).
  - `nested_hvm` is off by default in Qubes; XSM is off; `CONFIG_HVM_FEP` is off.
  - Note: in `hvm_inject_event()` (`hvm.c:1770-1778`), debug-only `ASSERT`s check `error_code` consistency with `has_ec`, so a stub domain passing `type = X86_ET_EXT_INTR` or `X86_ET_SW_INT` with `error_code = X86_EVENT_NO_EC` satisfies even debug `ASSERT`s before reaching line 1783.

- **Decisive observation for a lab test:**
  With an AMD HVM guest (`nested_hvm=1`) executing inside L2, have its device model / stubdom issue `XEN_DMOP_inject_event` with `type = X86_ET_SW_INT`, `vector = 0x80`, `error_code = X86_EVENT_NO_EC`. On `r44`/`r43`, observe an immediate Xen host `BUG` panic at `nestedsvm.c:904` (`Illegal exitcode 0xc0`). With `vector = 0x3c` (`VMEXIT_MSR`), observe `nsvm_vmcb_guest_intercepts_exitcode` entering the `VMEXIT_MSR` branch and `nsvm_vcpu_vmexit_event` deferring `VMEXIT_MSR` to L1.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`, Xen 4.23-unstable): **unfixed** in `nsvm_vmcb_guest_intercepts_event()` (`nestedsvm.c:937-942`) and `nsvm_vcpu_vmexit_event()` (`nestedsvm.c:765-773`). Upstream commit `d1a5335baa` downgraded the `nestedsvm.c:904` host `BUG()` to `domain_crash(v->domain)` in 4.23-unstable, but did not add bounds/type checks in `nsvm_vmcb_guest_intercepts_event()`, `nsvm_vcpu_vmexit_event()`, or `hvm_inject_event()`.
  - `xsa-history.tsv`: no XSA listed for `nestedsvm.c`.
  - Tracker (`/srv/qubes-lab/tracker/advisories/`, `docs/`, `proofs/`): no matches.

- **Other tree (`r43`):**
  `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:837-845` and `1012-1017`) has the **exact same vulnerable code**.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_guest_intercepts_event` and `xenidx.py query --tree r44 "nested hvm check whether L1 intercepts injected exception vector without checking event type or vector range"`: top hit **`nvmx_intercepts_exception` (`xen/arch/x86/hvm/vmx/vvmx.c:508-527`)** — **SAME BUG VARIANT ON VMX**:
    ```c
    /* xen/arch/x86/hvm/vmx/vvmx.c:514-517 */
    ASSERT(vector < 32);

    exception_bitmap = get_vvmcs(v, EXCEPTION_BITMAP);
    r = exception_bitmap & (1 << vector) ? 1: 0;
    ```
    Calling `hvm_inject_event()` with `vector >= 32` (via `XEN_DMOP_inject_event`) hits `ASSERT(vector < 32)` in debug builds and executes undefined shift `1 << vector` in release builds on VMX as well!
  - Also checked `hvm_inject_event()` (`hvm.c:1767-1805`): the shared caller lacks an `event->type == X86_ET_HW_EXC && event->vector < 32` guard before invoking `nhvm_vmcx_guest_intercepts_event()`.

- **Optional features/modes/parameters required:**
  - `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm`): Qubes default **off (`false`)** (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_create.c:468`), guest/stubdom cannot enable it.
  - HVM domain with stub domain (Qubes default for HVM qubes per `xen.xml:157`, `linux-stubdom` true by default).

- **Ratings:**
  - `defect: high` — Unbounded vector addition reaches `BUG()` host panic in `r44`/`r43` and aliases non-exception events onto unrelated VMEXITs in all trees (plus debug `ASSERT`/UB shift variant in VMX `vvmx.c:514`).
  - `trigger under Qubes defaults: low` — Requires `nested_hvm=1` on the target HVM domain (off by default in Qubes and not guest/stubdom-controllable).

---

## LEAD X44-0044R-04 | xen/arch/x86/hvm/svm/nestedsvm.c:464 | Double fetch of live guest `ns_vmcb->_efer` in `nsvm_vmcb_prepare4vmrun()` triggers `nestedhvm_vcpu_reset()` mid-entry, causing ring-0 use-after-unmap and NULL dereference host panic

- **Path from attacker to the line:**
  1. An SMP HVM or PVH guest (`vcpus >= 2`) on AMD SVM with `nestedhvm_enabled(d)` enables `EFER.SVME` on vCPU0 and executes `VMRUN` pointing to a shared guest RAM page mapped into `nv->nv_vvmcx` by `nestedsvm_vmcb_map()` (`nestedsvm.c:37`).
  2. `svm_asm_do_resume` (`xen/arch/x86/hvm/svm/entry.S:31`) -> `nsvm_vcpu_switch()` (`nestedsvm.c:1393`) -> `nsvm_vcpu_vmrun()` (`nestedsvm.c:677`) -> `nsvm_vcpu_vmentry()` (`nestedsvm.c:647`) -> `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:342-597`).
  3. At line 350, `ns_vmcb = nv->nv_vvmcx` points directly to the live, guest-writable VMCB RAM page (no private hypervisor copy is made).
  4. At line 464, vCPU0 reads `ns_vmcb->_efer` (containing `EFER_SVME`, with `EFER_LME = 0`) into `v->arch.hvm.guest_efer`.
  5. Concurrently, vCPU1 in the same guest writes `0` (clearing `EFER_SVME`) to `ns_vmcb->_efer` in the shared VMCB page.
  6. At line 465, vCPU0 reads `ns_vmcb->_efer` a second time (now `0`) and passes it to `hvm_set_efer(0)` (`xen/arch/x86/hvm/hvm.c:2113`).
  7. In `hvm_set_efer(0)` (`hvm.c:2161-2168`), `nestedhvm_enabled(v->domain) && cpu_has_svm && ((0 & EFER_SVME) == 0) && ((0 ^ v->arch.hvm.guest_efer) & EFER_SVME)` evaluates true, invoking `nestedhvm_vcpu_reset(v)` (`xen/arch/x86/hvm/nestedhvm.c:26-49`).
  8. `nestedhvm_vcpu_reset(v)` (`nestedhvm.c:36-38`) calls `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` (unmapping `ns_vmcb` and dropping the page ref) and sets `nv->nv_vvmcx = NULL; nv->nv_vvmcxaddr = INVALID_PADDR; nv->nv_vmswitch_in_progress = 0;`.
  9. `hvm_set_efer(0)` returns `X86EMUL_OKAY` to `nsvm_vmcb_prepare4vmrun()`, which immediately dereferences the stale local pointer `ns_vmcb` at line 472 (`ns_vmcb->_cr4`) and returns with `nv->nv_vvmcx == NULL`.

- **What the attacker controls and what goes wrong:**
  The guest controls two vCPUs sharing write access to the live `ns_vmcb` page mapped at `nv->nv_vvmcx`.

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:463-485 */
      /* EFER */
      v->arch.hvm.guest_efer = ns_vmcb->_efer;
      rc = hvm_set_efer(ns_vmcb->_efer);
      if ( rc == X86EMUL_EXCEPTION )
          hvm_inject_hw_exception(X86_EXC_GP, 0);
      if ( rc != X86EMUL_OKAY )
          gdprintk(XENLOG_ERR, "hvm_set_efer failed, rc: %u\n", rc);

      /* CR4 */
      v->arch.hvm.guest_cr[4] = ns_vmcb->_cr4;
      rc = hvm_set_cr4(ns_vmcb->_cr4, true);
  ```

  ```c
  /* xen/arch/x86/hvm/hvm.c:2161-2168 */
      if ( nestedhvm_enabled(v->domain) && cpu_has_svm &&
         ((value & EFER_SVME) == 0 ) &&
         ((value ^ v->arch.hvm.guest_efer) & EFER_SVME) )
      {
          /* Cleared EFER.SVME: Flush all nestedp2m tables */
          p2m_flush_nestedp2m(v->domain);
          nestedhvm_vcpu_reset(v);
      }
  ```

  ```c
  /* xen/arch/x86/hvm/nestedhvm.c:36-38 */
      hvm_unmap_guest_frame(nv->nv_vvmcx, 1);
      nv->nv_vvmcx = NULL;
      nv->nv_vvmcxaddr = INVALID_PADDR;
  ```

  Consequences:
  1. **Xen ring-0 use-after-unmap / page-fault host panic (`shown`):** When `map_domain_page_global()` uses `vmap` (debug builds, or MFNs above `HYPERVISOR_VIRT_END` in release builds per `xen/arch/x86/domain_page.c:304-322`), `hvm_unmap_guest_frame()` calls `vunmap()`, so line 472 (`ns_vmcb->_cr4`) immediately dereferences an unmapped kernel VA, causing a fatal ring-0 `#PF` host panic (or reading an unrelated page if the vmap slot is concurrently reused). In release builds using the direct map (`NDEBUG`), `put_page()` still drops the page reference while `ns_vmcb` continues to be read through line 594 (use-after-free if vCPU1 concurrently releases the GFN via `XENMEM_decrease_reservation`).
  2. **Deterministic ring-0 NULL pointer dereference host panic in ALL builds, including release direct-map builds (`shown`):** Regardless of whether `unmap_domain_page_global` unmaps the PTE, `nestedhvm_vcpu_reset()` sets `nv->nv_vvmcx = NULL`. When `nsvm_vmcb_prepare4vmrun()` then fails `svm_vmcb_isvalid(ns_vmcb)` at line 575 (returning `NSVM_ERROR_VVMCB` because `ns_vmcb->_efer` has `EFER_SVME == 0`), `nsvm_vcpu_vmrun()` (`nestedsvm.c:682-691`) sets `nv_guestmode = 1` and returns `-1`, `nsvm_vcpu_switch()` (`nestedsvm.c:1394`) jumps to `vmexit:` -> `nestedsvm_vcpu_vmexit()` (`nestedsvm.c:1322`) -> `nestedsvm_vmexit_n2n1()` (`nestedsvm.c:1289`) -> `nsvm_vmcb_prepare4vmexit()` (`nestedsvm.c:947,975`), which loads `ns_vmcb = nv->nv_vvmcx` (`NULL`) and writes `ns_vmcb->tlb_control = 0` — an immediate ring-0 NULL pointer dereference host panic! (If vCPU1 restored `EFER_SVME` before line 575 so `nsvm_vmcb_prepare4vmrun()` returns `0`, vCPU0 enters L2 with `nv->nv_vvmcx == NULL` and hits the same NULL dereference at `svm.c:2554,2563` on the very next VMEXIT.)
  3. **Additional TOCTOU/validation flaws in the same function (`shown`):** `nsvm_vmcb_prepare4vmrun()` also double-fetches `_*_intercepts` (lines 363-369 vs 388-397, ignoring `clean.intercepts` on the second read; see LEAD `X44-0044R-05`), double-fetches `_cr4`/`_cr0` (lines 472-481, overwriting `v->arch.hvm.guest_cr[]` before validation and ignoring `hvm_set_*` errors), and calls `svm_vmcb_isvalid(ns_vmcb)` at line 575 on live guest memory after already copying fields into `n2vmcb`.

- **Preconditions under Qubes defaults:**
  - AMD SVM host with `nestedhvm_enabled(d)` enabled on an HVM or PVH domain configured with at least 2 vCPUs (Qubes default vCPU count for normal qubes is 2; `nested_hvm` is off by default).
  - Applies in both release (`# CONFIG_DEBUG is not set`) and debug builds; XSM is off.
  - Requires winning a narrow race window between lines 464 and 465, repeatable arbitrarily often in a tight loop by vCPU0 (`VMRUN`) and vCPU1 (toggling `ns_vmcb->_efer` bit 12).

- **Decisive observation for a lab test:**
  In an AMD nested-SVM guest with 2 vCPUs, have vCPU0 execute `VMRUN` repeatedly against a shared VMCB page while vCPU1 flips bit 12 (`EFER_SVME`) of that VMCB's `_efer` field between `EFER_SVME` and `0`. Observe a Xen ring-0 page fault (`#PF`) panic at `nsvm_vmcb_prepare4vmrun` (vmap/debug builds) or at `nsvm_vmcb_prepare4vmexit` / `svm_vmexit_handler` dereferencing `nv->nv_vvmcx == NULL` (release direct-map builds).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`, Xen 4.23-unstable): **unfixed** (`xen/arch/x86/hvm/svm/nestedsvm.c:476-477` still has the exact double fetch `v->arch.hvm.guest_efer = ns_vmcb->_efer; rc = hvm_set_efer(ns_vmcb->_efer);` on live `nv->nv_vvmcx`).
  - `xsa-history.tsv`: no XSA listed for `nestedsvm.c`.
  - Tracker (`/srv/qubes-lab/tracker/advisories/`, `docs/`, `proofs/`): no advisory, submission, or proof mentions this defect.

- **Other tree (`r43`):**
  `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:539-540`) has the **exact same vulnerable code**.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vmcb_prepare4vmrun`: checked `nsvm_vmcb_prepare4vmexit` (`943-1108`, writes to `ns_vmcb` without calling `hvm_set_efer`), `nsvm_vcpu_hostrestore` (`178-272`, reads Xen-owned `n1vmcb`, not guest-writable `ns_vmcb`), and VMX `virtual_vmentry` (`vvmx.c:1200-1240`, does not call `hvm_set_efer()`, and `hvm.c:2161` is gated on `cpu_has_svm`).
  - `xenidx.py query --tree r44 "read guest control structure field twice from live guest mapping triggering reset and unmap"`: checked `hvm_map_guest_frame_rw` callers in `vvmx.c` (`1790,1901`) and `nestedsvm.c` (`37`); only `nsvm_vmcb_prepare4vmrun` triggers `hvm_set_efer()` -> `nestedhvm_vcpu_reset()` via a double fetch of live guest memory.

- **Optional features/modes/parameters required:**
  - `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm`): Qubes default **off (`false`)** (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_create.c:468`), guest cannot enable it.
  - `vcpus >= 2`: Qubes default is 2 vCPUs (`qubes-core-admin` default `vcpus=2`), guest cannot change it.

- **Ratings:**
  - `defect: high` — Unfixed in Xen 4.19, 4.22, and 4.23-unstable; causes deterministic Xen ring-0 use-after-unmap/UAF and NULL pointer dereference host panic once the race hits.
  - `trigger under Qubes defaults: low` — Requires `nested_hvm=1` on an AMD host (off by default in Qubes and not guest-controllable); once enabled on a 2+ vCPU guest, triggerable directly from guest memory.

---

## LEAD X44-0044R-05 | xen/arch/x86/hvm/svm/nestedsvm.c:26 | `nestedsvm_vmcb_map()` destroys active `nv->nv_vvmcx` before validating replacement frame, enabling single-vCPU ring-0 NULL dereference host panic on all AMD SVM CPUs

- **Path from attacker to the line:**
  1. An HVM or PVH guest on AMD SVM with `nestedhvm_enabled(d)` enters L2 via `VMRUN` (`nv_guestmode == 1`, `nv->nv_vvmcx != NULL`). Note `svm_vmcb_isvalid()` (`vmcb.c:340`) requires `ns_vmcb->_efer` to have `EFER_SVME = 1`, so `nsvm_efer_svm_enabled(v)` is true inside L2.
  2. To guarantee a `VMEXIT_VMLOAD` or `VMEXIT_VMSAVE` from L2 that L0 handles (not L1):
     - On AMD CPUs without `cpu_has_svm_vloadsave`: L1 simply leaves `GENERAL2_INTERCEPT_VMLOAD` clear in `ns_vmcb->_general2_intercepts`, while `n1vmcb` has it set (`vmcb.c:62`).
     - **Even on AMD Zen 1..5 CPUs WITH `cpu_has_svm_vloadsave = 1`:** L1 runs one VMRUN with `GENERAL2_INTERCEPT_VMLOAD` clear (caching `svm->ns_general2_intercepts` with `VMLOAD = 0` at `nestedsvm.c:368`), then runs a second VMRUN on the same `vmcbaddr` with `ns_vmcb->cleanbits.intercepts = 1` and `ns_vmcb->_general2_intercepts |= GENERAL2_INTERCEPT_VMLOAD`. Because `clean.intercepts` is 1, `nestedsvm.c:362` skips updating `svm->ns_general2_intercepts` (stays `VMLOAD = 0`), whereas `nestedsvm.c:396` unconditionally re-reads `ns_vmcb->_general2_intercepts` and sets `GENERAL2_INTERCEPT_VMLOAD = 1` on `n2vmcb` (and `svm_nested_features_on_efer_update()` at `nestedsvm.c:1540` does not clear it because `n2vmcb->virt_ext.fields.vloadsave_enable` is already 1 from `nestedsvm.c:436`).
  3. L2 executes `VMLOAD` (or `VMSAVE`) with `rax` set to an unmapped or read-only GPA (`!= nv->nv_vvmcxaddr`).
  4. `svm_vmexit_handler()` (`svm.c:2565`) calls `nestedsvm_check_intercepts()` (`nestedsvm.c:1210`) -> `nsvm_vmcb_guest_intercepts_exitcode()` (`nestedsvm.c:890`), which checks `svm->ns_general2_intercepts` (`VMLOAD == 0`) and returns `NESTEDHVM_VMEXIT_HOST`.
  5. `svm_vmexit_handler()` falls through to `svm.c:2952` -> `svm_vmexit_do_vmload()` (`svm.c:2163-2187`) -> `nsvm_get_nvmcb_page(v, regs->rax)` (`svm.c:2144`) -> `nestedsvm_vmcb_map(v, regs->rax)` (`nestedsvm.c:22-52`).
  6. `nestedsvm_vmcb_map()` (`nestedsvm.c:26-31`) unmaps L1's active `nv->nv_vvmcx` and clears `nv->nv_vvmcx = NULL; nv->nv_vvmcxaddr = INVALID_PADDR;` before attempting `hvm_map_guest_frame_rw()`, which fails and returns `0`.
  7. `svm_vmexit_do_vmload()` (`svm.c:2180-2185`) injects `#GP(0)` and returns while `v` remains in L2 guestmode (`nv_guestmode == 1`) with `nv->nv_vvmcx == NULL`.

- **What the attacker controls and what goes wrong:**
  The guest controls `ns_vmcb->cleanbits.intercepts`, `ns_vmcb->_general2_intercepts`, and L2's `regs->rax` operand to `VMLOAD`/`VMSAVE`. `nestedsvm_vmcb_map()` mutates and destroys the active `nv->nv_vvmcx` mapping before confirming that the new `vmcbaddr` can be mapped writable.

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:22-52 */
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
          if ( !writable )
          {
              hvm_unmap_guest_frame(vvmcx, 1);
              return 0;
          }
          nv->nv_vvmcx = vvmcx;
          nv->nv_vvmcxaddr = vmcbaddr;
      }

      return 1;
  }
  ```

  Consequences:
  1. **Single-vCPU ring-0 NULL pointer dereference / Xen host panic (`shown`):** When `nestedsvm_vmcb_map()` returns `0` with `nv->nv_vvmcx == NULL` while `nv_guestmode == 1`, either `#GP` interception (`hvm_inject_event` -> `nestedsvm_vcpu_vmexit` -> `nsvm_vmcb_prepare4vmexit` at `nestedsvm.c:947,975`) or the very next L2 VMEXIT (`svm_vmexit_handler` at `svm.c:2554,2563`: `struct vmcb_struct *ns_vmcb = nv->nv_vvmcx; exitinfo1 = ns_vmcb->exitinfo1;`) dereferences `NULL` in ring 0, crashing the Xen host on a single vCPU with zero timing race on all AMD SVM CPUs (including Zen 1..5 with `cpu_has_svm_vloadsave=1`).
  2. **VMCB pointer redirection (`shown`):** If L2 supplies a valid writable L1 GPA `vmcbaddr != nv->nv_vvmcxaddr`, `nestedsvm_vmcb_map()` replaces L1's active `nv->nv_vvmcx` with that page (looked up directly in L1's P2M rather than through L2's NPT), causing subsequent L2->L1 VMEXIT writebacks to overwrite that page instead of L1's VMCB.

- **Preconditions under Qubes defaults:**
  - AMD SVM host with `nestedhvm_enabled(d)` enabled for an HVM/PVH domain (off by default in Qubes).
  - Works on a single vCPU and on both pre-Zen (`!cpu_has_svm_vloadsave`) and Zen 1..5 (`cpu_has_svm_vloadsave = 1`, via `clean.intercepts = 1` mismatch at `nestedsvm.c:362-396`).
  - Release build (`# CONFIG_DEBUG is not set`) and debug build both crash.

- **Decisive observation for a lab test:**
  On an AMD nested-SVM guest (single vCPU), enter L2 with `svm->ns_general2_intercepts` having `VMLOAD` clear while `n2vmcb->_general2_intercepts` has `VMLOAD` set (directly when `!cpu_has_svm_vloadsave`, or on Zen 1..5 via a second VMRUN setting `cleanbits.intercepts=1` and `GENERAL2_INTERCEPT_VMLOAD=1`), and execute `VMLOAD` in L2 with an unmapped GPA in `rax`, followed by any VMEXIT (e.g., `CPUID`). Observe an immediate Xen ring-0 `#PF` host panic dereferencing `NULL` at `svm_vmexit_handler` (`svm.c:2563`) or `nsvm_vmcb_prepare4vmexit` (`nestedsvm.c:975`).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`, Xen 4.23-unstable): **unfixed** (`nestedsvm_vmcb_map` at lines 23-53 and `nsvm_vmcb_prepare4vmrun` lines 362-396 are unchanged).
  - `xsa-history.tsv`: no XSA listed for `nestedsvm.c`.
  - Tracker (`/srv/qubes-lab/tracker/`): `work/XF44-0047/FINDINGS.md` (`X44-0047-01`) previously reported the caller side (`nsvm_get_nvmcb_page` in `svm.c:2144`) as requiring `!cpu_has_svm_vloadsave`; no public advisory or submission exists in `advisories/`, `docs/submissions.md`, or `proofs/`. This lead covers the defective helper `nestedsvm_vmcb_map()` in `X44-0044` and additionally shows via `nestedsvm.c:362-396` that the `!cpu_has_svm_vloadsave` restriction does not prevent triggering on Zen 1..5.

- **Other tree (`r43`):**
  `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:39-69`, and `437-471` for the `clean.intercepts` mismatch) has the **exact same vulnerable code**.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nestedsvm_vmcb_map` and `xenidx.py query --tree r44 "unmap previous guest vmcb or vmcs frame before mapping replacement guest address"`: checked `nvmx_purge_vvmcs` (`vvmx.c:836-852`) and `nvmx_handle_vmptrld` (`vvmx.c:1784-1825`). While `nvmx_handle_vmptrld` also calls `nvmx_purge_vvmcs()` before mapping the new `gpa`, VMX `VMPTRLD` is rejected/exited back to L1 when executed in L2 guestmode, so L2 cannot invoke it on L1's active `nv_vvmcx`.

- **Optional features/modes/parameters required:**
  - `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm`): Qubes default **off (`false`)** (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_create.c:468`), guest cannot enable it.
  - `cpu_has_svm_vloadsave`: host CPU feature; defect triggers both when off and when on (via `clean.intercepts = 1`).

- **Ratings:**
  - `defect: high` — Deterministic single-vCPU Xen ring-0 NULL pointer dereference host panic across all AMD SVM CPUs, unfixed in Xen 4.19, 4.22, and 4.23-unstable.
  - `trigger under Qubes defaults: low` — Requires `nested_hvm=1` on an AMD host (off by default in Qubes and not guest-controllable).

---

## LEAD X44-0044R-06 | xen/arch/x86/hvm/svm/nestedsvm.c:125 | `nsvm_vcpu_reset()` fails to restore `v->arch.hvm.svm.vmcb`/`vmcb_pa` to `nv_n1vmcx` when L2 clears `EFER.SVME`, leaving vCPU in host mode running on `n2vmcx`

- **Path from attacker to the line:**
  1. An HVM or PVH guest on AMD SVM with `nestedhvm_enabled(d)` runs L2 via `VMRUN` (`nv_guestmode == 1`, `v->arch.hvm.svm.vmcb == nv->nv_n2vmcx`, `v->arch.hvm.svm.vmcb_pa == nv->nv_n2vmcx_pa`). Per `svm_vmcb_isvalid()` (`vmcb.c:340`), L2's `v->arch.hvm.guest_efer` has `EFER_SVME = 1`.
  2. L1 leaves the `MSR_EFER` (`0xC0000080`) write bit clear in its guest MSRPM (while Xen's `arch_svm->msrpm` always intercepts `MSR_EFER` via `memset(svm->msrpm, 0xff, MSRPM_SIZE)` at `vmcb.c:91`).
  3. L2 executes `WRMSR` to `MSR_EFER` with `EFER_SVME = 0`.
  4. `svm_vmexit_handler()` (`svm.c:2565`) calls `nestedsvm_check_intercepts()` -> `nsvm_vmcb_guest_intercepts_exitcode()` -> `nsvm_vmcb_guest_intercepts_msr()` (`nestedsvm.c:776`), which returns `NESTEDHVM_VMEXIT_HOST`.
  5. `svm_vmexit_handler()` (`svm.c:2928-2929`) calls `svm_do_msr_access()` (`svm.c:2056`) -> `hvm_msr_write_intercept()` (`hvm.c:3682-3683`) -> `hvm_set_efer()` (`hvm.c:2161-2168`).
  6. `hvm_set_efer()` does not check `!nestedhvm_vcpu_in_guestmode(v)`. Seeing `(value & EFER_SVME) == 0 && ((value ^ v->arch.hvm.guest_efer) & EFER_SVME)`, it calls `p2m_flush_nestedp2m(v->domain)` and `nestedhvm_vcpu_reset(v)` (`xen/arch/x86/hvm/nestedhvm.c:26-49`) -> `nsvm_vcpu_reset(v)` (`nestedsvm.c:125-150`).

- **What the attacker controls and what goes wrong:**
  The guest controls L1's MSRPM (`MSR_EFER` write unintercepted) and L2's `WRMSR MSR_EFER` value (clearing `EFER_SVME`). `nestedhvm_vcpu_reset()` unmaps `nv->nv_vvmcx`, sets `nv->nv_p2m = NULL`, clears `nv->nv_guestmode = 0`, and calls `nsvm_vcpu_reset()`, which resets fields of `struct nestedsvm` without switching `v->arch.hvm.svm.vmcb` and `v->arch.hvm.svm.vmcb_pa` back from `nv->nv_n2vmcx` to `nv->nv_n1vmcx` (and without clearing `ns_iomap_pa`, `ns_oiomap_pa`, or `ns_vmexit.exitcode`).

  ```c
  /* xen/arch/x86/hvm/svm/nestedsvm.c:125-150 */
  int cf_check nsvm_vcpu_reset(struct vcpu *v)
  {
      struct nestedsvm *svm = &vcpu_nestedsvm(v);

      svm->ns_msr_hsavepa = INVALID_PADDR;
      svm->ns_ovvmcb_pa = INVALID_PADDR;
      ...
      svm->ns_vmexit.exitinfo1 = 0;
      svm->ns_vmexit.exitinfo2 = 0;

      svm->ns_iomap = NULL;

      svm->ns_gif = 1;
      return 0;
  }
  ```

  Consequences:
  1. **Hypervisor VMCB pointer/state-machine corruption (`shown`):** After `hvm_set_efer()` returns, the vCPU is in host mode (`nv_guestmode == 0`) while `v->arch.hvm.svm.vmcb == nv->nv_n2vmcx` and `v->arch.hvm.svm.vmcb_pa == nv->nv_n2vmcx_pa`. Subsequent `hvm_update_guest_efer()` (`hvm.c:2172`) -> `svm_nested_features_on_efer_update()` (`nestedsvm.c:1525`) updates `n2vmcx` instead of `n1vmcx`, leaving `n1vmcx` stale.
  2. **Stale flushed nested-P2M `_h_cr3` / unrecoverable NPF loop (`shown`):** When L1 used NPT (`ns_hap_enabled == 1`), `n2vmcx->_h_cr3` still points to the nested p2m table that `p2m_flush_nestedp2m()` (`hvm.c:2166`) just flushed, while `svm_do_nested_pgfault()` treats the vCPU as host mode (`nv_guestmode == 0`) and resolves faults against `hostp2m` instead of `nested_p2m`, trapping the vCPU in repeated NPFs (domain-local hang; Xen still preempts the vCPU via softirqs/scheduler).
  3. **Corrupted subsequent VMRUN (`inferred`):** If L1 used shadow paging (`n2vmcx->_h_cr3 == n1vmcb->_h_cr3`), the vCPU continues running in host mode on `n2vmcx` with L2's `ns_merged_msrpm`, `ns_iomap`, and merged intercepts; a subsequent `VMRUN` saves host state into `nv->nv_n1vmcx` (`nsvm_vcpu_hostsave`) instead of the active `n2vmcx` and overwrites `n2vmcx`. (Does not cause host crash or cross-domain memory corruption because `nsvm_vcpu_destroy()` restores `vmcb = nv_n1vmcx` before `svm_destroy_vmcb()`.)

- **Preconditions under Qubes defaults:**
  - AMD SVM host with `nestedhvm_enabled(d)` enabled on an HVM/PVH domain (off by default in Qubes).
  - Applies in both release and debug builds; single vCPU; XSM off.

- **Decisive observation for a lab test:**
  In an AMD nested-SVM guest (single vCPU), enter L2 with `MSR_EFER` write unintercepted in L1's MSRPM and execute `WRMSR` to `MSR_EFER` with `EFER_SVME = 0`. Inspect Xen debug-key `v` (`svm_vmcb_dump`) or VMCB pointers: `nv_guestmode == 0` while `v->arch.hvm.svm.vmcb == nv->nv_n2vmcx` (and if L1 used NPT, `v` continuously takes `VMEXIT_NPF` against the flushed nested p2m).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`, Xen 4.23-unstable): **unfixed** (`nsvm_vcpu_reset()` at `nestedsvm.c:137-162` and `hvm_set_efer()` at `hvm.c:2161` still have the exact same code).
  - `xsa-history.tsv`: no XSA listed for `nestedsvm.c`.
  - Tracker (`/srv/qubes-lab/tracker/advisories/`, `docs/`, `proofs/`): no advisory, submission, or proof mentions this defect.

- **Other tree (`r43`):**
  `r43` (`xen/arch/x86/hvm/svm/nestedsvm.c:142-167`) has the **exact same vulnerable code**.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_reset` and `xenidx.py query --tree r44 "reset nested virtualization vcpu state without restoring L1 vmcb or vmcs pointer"`: checked `nestedhvm_vcpu_reset` (`nestedhvm.c:26-50`) and `nvmx_vcpu_reset` (`vvmx.c:204-207`). Neither restores `vmcb`/`vmcs_pa`, but `hvm_set_efer()` (`hvm.c:2161`) only calls `nestedhvm_vcpu_reset()` on `cpu_has_svm`, so VMX is not reachable from L2 guestmode via `WRMSR MSR_EFER`.

- **Optional features/modes/parameters required:**
  - `XEN_DOMCTL_CDF_nested_virt` (`nested_hvm`): Qubes default **off (`false`)** (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_create.c:468`), guest cannot enable it.

- **Ratings:**
  - `defect: medium` — Corrupts Xen's active VMCB pointer (`svm.vmcb == n2vmcx` in host mode), unfixed in Xen 4.19, 4.22, and 4.23-unstable, though impact is confined to the attacking domain rather than crashing the host or leaking cross-domain memory.
  - `trigger under Qubes defaults: low` — Requires `nested_hvm=1` on an AMD host (off by default in Qubes and not guest-controllable).
