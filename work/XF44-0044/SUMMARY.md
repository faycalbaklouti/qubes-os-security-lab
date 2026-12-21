# Summary for Chunk X44-0044 (`xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`)

## Counts
- Total functions reviewed: 30 (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue; `xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`)
- `clean`: 1 (`nsvm_vcpu_destroy`)
- `lead`: 12 (`nestedsvm_vmcb_map`, `nsvm_vcpu_reset`, `nsvm_vcpu_hostrestore`, `nestedsvm_vmcb_set_nestedp2m`, `nsvm_vmcb_prepare4vmrun`, `nsvm_vcpu_vmrun`, `nsvm_vmcb_guest_intercepts_ioio`, `nsvm_vmcb_guest_intercepts_exitcode`, `nsvm_vmcb_guest_intercepts_event`, `nsvm_vmcb_prepare4vmexit`, `nsvm_vcpu_switch`, `svm_vmexit_do_stgi`)
- `unreachable`: 17
- `not-built`: 0
- `ledger_check.py`: `OK X44-0044 rows=30` (exit 0)
- Distinct leads written to `FINDINGS.md`: 11 (`X44-0044-01` through `X44-0044-11`)

## Reachability under Qubes OS defaults
- Verified `scope.tsv` note against code and Qubes configuration: `XEN_DOMCTL_CDF_nested_virt` defaults to `false` (`tools/libs/light/libxl_create.c:468`, and `qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `vmx` and `svm`). An untrusted qube, stub domain, or driver domain cannot enable nested virtualization (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `xen/arch/x86/hvm/hvm.c:4166`; `XEN_DOMCTL_CDF_nested_virt` is dom0-only at domain creation in `xen/common/domain.c:809`).
- Under Qubes defaults on AMD hosts, only 3 of the 30 functions execute for an HVM/PVH guest:
  - `nsvm_vcpu_destroy`: clean on vCPU teardown.
  - `nsvm_vcpu_switch`: returns immediately at line 1369 when `!nestedhvm_enabled(v->domain)`.
  - `svm_vmexit_do_stgi`: injects `#UD` immediately at line 1482 when `!nestedhvm_enabled(v->domain)`.
- All 11 leads therefore have `trigger under Qubes defaults: low` (requiring `XEN_DOMCTL_CDF_nested_virt` on an AMD host).

## Leads by defect rating (all `trigger under Qubes defaults: low`)

### High defect rating (6 leads)
1. `LEAD X44-0044-01` (`nestedsvm.c:904`): Guest-triggerable host `BUG()` panic in `nsvm_vmcb_guest_intercepts_exitcode` on `VMEXIT_RDPRU` (unconditionally intercepted in `construct_vmcb()`), newer `general2` intercepts, and exception vectors >= 20. **Fixed upstream** in 4.23 (`d1a5335baaa1`), unfixed in Qubes `r44` and `r43`.
2. `LEAD X44-0044-02` (`nestedsvm.c:464`): Double-fetch of live `ns_vmcb->_efer` triggers `hvm_set_efer()` -> `nestedhvm_vcpu_reset()` mid-VMRUN, unmapping `nv->nv_vvmcx` before line 472 (ring-0 page fault / UAF); plus single-vCPU L2 `WRMSR MSR_EFER` clearing `EFER_SVME` runs `nsvm_vcpu_reset()` leaving `svm->vmcb` stuck on `nv_n2vmcx` with `nv_guestmode=0`. **Unfixed upstream**.
3. `LEAD X44-0044-03` (`nestedsvm.c:422`): Unfiltered 64-bit guest `_vintr` (including `AVIC_ENABLE`, `X2AVIC_ENABLE`, `vgif_enable`, `vnmi_enable`), `virt_ext`, `_g_pat`, and `_debugctlmsr` copied directly to hardware `n2vmcb`, and `_general3_intercepts` (`GENERAL3_INTERCEPT_BUS_LOCK`) omitted from `n2vmcb`. **Unfixed upstream**.
4. `LEAD X44-0044-04` (`nestedsvm.c:950`): Unconditional `svm_vmsave_pa(nv->nv_n1vmcx_pa)` in `nsvm_vmcb_prepare4vmexit()` when `vmcb_sync_state == vmcb_needs_vmload` (after a context switch while in L2) saves Xen's host `TR`/`LDTR`/`FS`/`GS`/`KernelGSBase`/`STAR`/`LSTAR`/`CSTAR`/`SFMASK`/`SYSENTER_*` registers into L1's VMCB and loads them into L1 (hypervisor address leak / KASLR bypass). **Unfixed upstream**.
5. `LEAD X44-0044-06` (`nestedsvm.c:26`): `nestedsvm_vmcb_map()` unmaps active `nv->nv_vvmcx` before validating the new mapping; via L2 `VMLOAD`/`VMSAVE` (on hosts without `vloadsave`, through `nsvm_get_nvmcb_page()`), an unmapped/RO operand leaves `nv->nv_vvmcx == NULL` while in guestmode, causing a deterministic ring-0 NULL pointer dereference at `svm.c:2563` / `nestedsvm.c:973` on the next exit. Also lacks 4 KB alignment check and exposes live guest RAM without a private copy. **Unfixed upstream**.
6. `LEAD X44-0044-11` (`nestedsvm.c:938`): `nsvm_vmcb_guest_intercepts_event()` adds unchecked `uint8_t event->vector` to `VMEXIT_EXCEPTION_DE` (64), hitting `BUG()` (`r44`/`r43`) / `domain_crash()` (upstream HEAD) for vectors `20..31` and `78..255` and aliasing non-exception VMEXIT codes (`VMEXIT_INTR..VMEXIT_XSETBV`) for vectors `32..77`. Sibling VMX variant in `vvmx.c:nvmx_intercepts_exception()` hits `ASSERT(vector < 32)` / UB shift. **Unfixed upstream**.

### Medium defect rating (5 leads)
7. `LEAD X44-0044-05` (`nestedsvm.c:692`): `nsvm_vcpu_vmrun()` / `nsvm_vcpu_switch()` error recovery on `NSVM_ERROR_VMENTRY` injects stale `svm->ns_vmexit.exitcode`, ignores `nestedsvm_vcpu_vmexit()` `FATALERROR` return, and can leave `nv_vmswitch_in_progress = 1`. **Unfixed upstream**.
8. `LEAD X44-0044-07` (`nestedsvm.c:339`): `nestedsvm_vmcb_set_nestedp2m()` writes `n2vmcb->_h_cr3` directly without `vmcb_set_h_cr3()`, leaving `cleanbits.np == 1` after a cross-CPU nested p2m shootdown from `nsvm_vcpu_switch:1408`. **Unfixed upstream**.
9. `LEAD X44-0044-08` (`nestedsvm.c:207`): `nsvm_vcpu_hostrestore()` and `nsvm_vmcb_prepare4vmrun()` pre-overwrite `guest_cr[0,4]` before `hvm_set_cr4`/`hvm_set_cr0` (suppressing `old ^ new` transition handling such as `CR0.CD` / `handle_cd` and paging/TLB updates) and restore `CR4` before `CR0` (breaking `CR4.CET` restore when L2 cleared `CR0.WP`). **Unfixed upstream**.
10. `LEAD X44-0044-09` (`nestedsvm.c:833`): Inverted multi-byte I/O port intercept loop in `nsvm_vmcb_guest_intercepts_ioio()` allows L2 multi-byte `IN`/`OUT` spanning an unintercepted port and an intercepted port to bypass L1's IOPM. **Fixed upstream** in 4.23 (`221f87ad399d`), unfixed in `r44` and `r43`.
11. `LEAD X44-0044-10` (`nestedsvm.c:1472`): `svm_vmexit_do_stgi()` lacks a `vmcb_get_cpl(vmcb) == 0` check, allowing ring-3 L1 userspace to set GIF when `nestedhvm=1` and `STGI` is intercepted (same missing CPL check in sibling handlers `CLGI`, `VMRUN`, `VMLOAD`, `VMSAVE`, `INVLPGA` outside this chunk). **Unfixed upstream**.

## Model Record
- All steps (source review, caller/input tracing, bug-class audit, duplicate/upstream/variant checks, and report drafting): `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns in session transcript; no refusal fallbacks occurred).
- Note: No patches, PRs, issues, mails, or user-facing docs were authored or queued (source-review-only finder lane).
