# Bug-Class Checklist for X44-0044 (`xen/arch/x86/hvm/svm/nestedsvm.c:1-1492`)

Reachability scope check against `scope.tsv`:
- `scope.tsv` marks `xen/arch/x86/hvm/svm/nestedsvm.c` as class `G` with the note: *"reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"*.
- Against the code in `r44`:
  - Three functions in this chunk execute for every AMD HVM/PVH guest under Qubes defaults (where `XEN_DOMCTL_CDF_nested_virt` is off: `libxl_create.c:468` defaults `nested_hvm` to `false`, and `qubes-core-admin/templates/libvirt/xen.xml:26-27` disables `vmx` and `svm`):
    1. `nsvm_vcpu_destroy` (lines 85-123) via `hvm_vcpu_destroy` (`hvm.c:1698`) and `hvm_vcpu_initialise` error path (`hvm.c:1674`) — clean on all default paths.
    2. `nsvm_vcpu_switch` (lines 1362-1410) via `svm_asm_do_resume` (`entry.S:31`) — immediately returns at line 1369 when `!nestedhvm_enabled(v->domain)`.
    3. `svm_vmexit_do_stgi` (lines 1472-1492) via `svm_vmexit_handler` (`svm.c:2958`) — immediately injects `#UD` at lines 1480-1484 when `!nestedhvm_enabled(v->domain)`.
  - The remaining 27 functions in this chunk are gated on `nestedhvm_enabled(d)` (`XEN_DOMCTL_CDF_nested_virt`, dom0-only domain creation flag, non-mutable by a guest; `HVM_PARAM_NESTEDHVM` is deprecated and returns `-EINVAL` in `hvm.c:4166`).
  - Therefore, no defect in this chunk is triggerable under Qubes OS defaults; all leads below require an AMD host and `XEN_DOMCTL_CDF_nested_virt` enabled for the attacking domain.

## Bug-Class Pass (a-l)

### a. Sizes, counts, and indices from a guest
- Checked `nsvm_vmcb_guest_intercepts_msr` (lines 776-801): `msr` (`regs->ecx`) is range-checked by `svm_msrbit()` (`svm.c:217-232`) across the three 8192-MSR ranges (`0..0x1fff`, `0xc0000000..0xc0001fff`, `0xc0010000..0xc0011fff`) returning `NULL` otherwise; `msr &= 0x1fff` bounds `msr * 2 + 1 <= 0x3fff` inside the 2048-byte slice of the 8 KB `MSRPM_SIZE` allocation.
- Checked `nsvm_vmcb_guest_intercepts_ioio` (lines 804-848): `port` is `uint16_t` (`0..0xffff`), `size` is 1, 2, or 4. `switch (port)` maps `0..32767` to page 0 and `32768..65535` to page 1 (`++gfn`), and the loop at lines 835-840 handles crossing from bit 32767 into page 2 (IOPM is 3 pages = 12 KB, so bit 0 of page 2 is valid if the guest has a 3rd page; `hvm_map_guest_frame_ro` safely returns `NULL` if unmapped). However, the loop exit condition at line 833 (`if ( !enabled || !--size ) break;`) is inverted relative to AMD APM multi-byte I/O intercept semantics -> `LEAD X44-0044-09`.
- Checked `nsvm_vmcb_guest_intercepts_exitcode` (lines 851-933): bit shift `1ULL << (exitcode - base)` in each case range is bounded to `0..31` (for CR: `0..31`, DR: `0..31`, exceptions: `0..19`, general1: `0..31`, general2: `0..13`), so no UB shift overflow occurs. However, `VMEXIT_RDPRU` (142), `VMEXIT_BUS_LOCK` (165), `VMEXIT_EXCEPTION_CP` (85), and `general2` intercept bits 14..31 are missing from the switch and fall into `default: BUG()` at line 904 -> `LEAD X44-0044-01`.
- Checked `nsvm_vmcb_guest_intercepts_event` (lines 935-940): `event->vector` (`unsigned int`, `uint8_t` 0..255 from `hvm_inject_event`) is added unchecked to `VMEXIT_EXCEPTION_DE` (64). Values `20..31` and `78..255` hit `default: BUG()` at line 904; values `32..77` collide with non-exception VMEXIT codes (`VMEXIT_INTR..VMEXIT_XSETBV`) -> `LEAD X44-0044-01` and `LEAD X44-0044-11`.
- Checked `nsvm_vmrun_permissionmap` (lines 274-324): `MSRPM_SIZE` (8192) is constant and matches `alloc_xenheap_pages(get_order_from_bytes(MSRPM_SIZE), 0)` in `nsvm_vcpu_initialise` (lines 61, 67). Loop `i < MSRPM_SIZE / BYTES_PER_LONG` stays strictly in bounds. Note: `ns_vmcb->_msrpm_base_pa` low 12 bits are not masked in `r44`/`r43` (fixed upstream in `8d46c7de2d`) and `_iopm_base_pa` range is not validated against `maxphysaddr` (fixed upstream in `8c36d5a500`).
- Checked `nsvm_vmcb_prepare4vmrun` (lines 342-597) and `nsvm_vmcb_prepare4vmexit` (lines 943-1108): fixed-size field copies (`sizeof(ns_vmcb->guest_ins)` = 15 bytes).
- Leads from class a: `LEAD X44-0044-01`, `LEAD X44-0044-09`, `LEAD X44-0044-11`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses and bit-test operations across lines 1-1492:
  - `nsvm_vmrun_permissionmap`: `test_bit(0x80, ns_viomap)` and `test_bit(0xed, ns_viomap)` use constant bit indices (lines 306-307); `svm->ns_merged_msrpm[i]` iterates with constant bound `MSRPM_SIZE / BYTES_PER_LONG` (lines 317-318).
  - `nsvm_vmcb_guest_intercepts_msr`: `msr` is masked with `msr &= 0x1fff` (bitmask, not a speculative-bypassable branch bound; though `svm_msrbit()` selects one of three offsets by range comparison, the resulting `msr_bit` pointer stays within the 8 KB `ns_cached_msrpm` buffer or is `NULL`).
  - `nsvm_vmcb_guest_intercepts_ioio`: `port` is `uint16_t`, reduced into `0..32767` inside a single 4 KB mapped guest page (`io_bitmap`); speculative execution cannot exceed the 4 KB page via `port` because `port < 8 * PAGE_SIZE` is enforced only by the `switch` and `port -= 8 * PAGE_SIZE`—however, the `io_bitmap` is the guest's own page, so speculative out-of-bounds read past the 4 KB `map_domain_page` mapping if `port` were speculated across `switch` cases is bounded to at most +4 KB (`0xffff` bit = byte 8191) and `port` is a 16-bit value from hardware `exitinfo1` (`0..65535`).
  - No other guest-indexed arrays exist in lines 1-1492.
- Leads from class b: none.

### c. Guest memory read twice (double fetch) / unvalidated live guest memory / guest copies
- Checked `nestedsvm_vmcb_map` (lines 22-52), `nsvm_vcpu_vmentry` (lines 600-656), `nsvm_vmcb_prepare4vmrun` (lines 342-597), `nsvm_vmrun_permissionmap` (lines 274-324), `nestedsvm_vmcb_set_nestedp2m` (lines 326-340), `nsvm_vmcb_guest_intercepts_exitcode` (lines 851-933), `nsvm_vcpu_vmexit_inject` (lines 711-758):
  - `nv->nv_vvmcx` is a permanent direct mapping of live guest-writable RAM (`hvm_map_guest_frame_rw(paddr_to_pfn(vmcbaddr), 1, &writable)`), never copied to a Xen-private scratch buffer before validation/use.
  - Any other vCPU of the same domain (or DMA from a passed-through PCI device in a driver domain) can mutate `ns_vmcb` concurrently during VMRUN preparation and VMEXIT handling:
    1. **Double fetch of `ns_vmcb->_efer` causing ring-0 UAF / NULL-pointer dereference (`nsvm_vmcb_prepare4vmrun:464-465`)**: line 464 reads `ns_vmcb->_efer` into `v->arch.hvm.guest_efer` (with `EFER_SVME=1`), then line 465 re-reads `ns_vmcb->_efer` (now modified to `EFER_SVME=0`) and passes it to `hvm_set_efer()`. Because `v->arch.hvm.guest_efer` has `EFER_SVME=1` and `value` has `EFER_SVME=0`, `hvm_set_efer()` (`hvm.c:2161-2168`) calls `nestedhvm_vcpu_reset(v)`, which **unmaps `nv->nv_vvmcx`** (`hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` at `nestedhvm.c:36`) and sets `nv->nv_vvmcx = NULL`! Immediately afterward, line 472 dereferences the unmapped `ns_vmcb->_cr4`, causing an immediate ring-0 page fault / hypervisor crash (or UAF if another CPU reuses the global map slot). Also `nsvm_vcpu_reset` fails to restore `svm->vmcb` from `nv_n2vmcx` back to `nv_n1vmcx` -> `LEAD X44-0044-02`.
    2. **Double fetch across `nsvm_vmcb_prepare4vmrun` and `svm_vmcb_isvalid` (lines 365-397, 464-595)**: `ns_vmcb` is read into `svm->ns_*_intercepts` (lines 365-369), re-read into `n2vmcb` (lines 388-397), re-read in `svm_vmcb_isvalid(..., ns_vmcb, ...)` (line 576), and re-read into `regs->{rax,rip,rsp,rflags}` (lines 591-594). Also `ns_vmcb->exitinfo1` and `ns_vmcb->_iopm_base_pa` in `nsvm_vmcb_guest_intercepts_exitcode` (lines 917, 925-926) are fetched directly from live guest RAM (with `svm.c:2564` writing `vmcb->exitinfo1` into guest-writable `ns_vmcb->exitinfo1` and line 917/926 reading it back!). -> `LEAD X44-0044-02`, `LEAD X44-0044-06`.
    3. **`nestedsvm_vmcb_map` unmaps previous `nv_vvmcx` before verifying new mapping (lines 26-49)**: if mapping the new `vmcbaddr` fails (invalid GFN or read-only page), `nv->nv_vvmcx` is left `NULL` and `nv->nv_vvmcxaddr = INVALID_PADDR`. Any subsequent code assuming `nv_vvmcx != NULL` (e.g. `nestedsvm_vcpu_vmexit`, `nsvm_vcpu_vmexit_inject`, `svm_vmexit_handler:2563`) dereferences NULL -> `LEAD X44-0044-06`.
- Checked `hvm_copy_from_guest_phys` in `nsvm_vmrun_permissionmap` (line 289): copies into private `svm->ns_cached_msrpm` and checks `ret != HVMTRANS_okay`.
- Leads from class c: `LEAD X44-0044-02`, `LEAD X44-0044-06`.

### d. Locking, RCU, races with vCPU or domain teardown, use after free
- Checked vCPU ownership and concurrency:
  - Almost all functions execute on `v == current` inside SVM VMEXIT / VMENTRY paths.
  - `nsvm_vcpu_initialise` and `nsvm_vcpu_destroy` run during vCPU creation/destruction (dom0 / domain teardown when vCPU is not running).
  - `nestedsvm_vmcb_set_nestedp2m` calls `p2m_get_nestedp2m(v)` which acquires `nestedp2m_lock(d)` and `p2m_lock(p2m)` properly (`p2m.c:1522-1575`).
  - **Use-after-unmap of `nv_vvmcx` in `nsvm_vmcb_prepare4vmrun` via `hvm_set_efer` -> `nestedhvm_vcpu_reset`** (same root cause as class c, `LEAD X44-0044-02`): no lock protects `nv->nv_vvmcx` against unmapping triggered from inside `hvm_set_efer()` during `nsvm_vmcb_prepare4vmrun()`.
  - **Stale `n2vmcb->_h_cr3` cleanbit after cross-CPU nested p2m shootdown (`nestedsvm_vmcb_set_nestedp2m:339`)**: `nestedhvm_flushtlb_ipi` (`nestedhvm.c:74-92`) sets `nv->nv_p2m = NULL` and flushes ASID on remote pCPUs; `entry.S:42-54` loops back to `nsvm_vcpu_switch()`, which calls `nestedsvm_vmcb_set_nestedp2m()` (`nestedsvm.c:1408`). That writes `n2vmcb->_h_cr3` directly without `vmcb_set_h_cr3()`, leaving `n2vmcb->cleanbits.np == 1` (set at `svm.c:2631`). On CPUs with VMCB Clean Bits, hardware can cache and keep using the old `h_cr3` even after shootdown -> `LEAD X44-0044-07`.
- Leads from class d: `LEAD X44-0044-02`, `LEAD X44-0044-07`.

### e. Reference counts (`get_page`/`put_page`, `hvm_map_guest_frame_*`/`hvm_unmap_guest_frame`, domain refs)
- Checked every mapping/allocation pair in lines 1-1492:
  - `nestedsvm_vmcb_map` (lines 22-52): unmaps old `nv_vvmcx` (`hvm_unmap_guest_frame(..., 1)`) before remapping; if `!writable`, unmaps `vvmcx` (`hvm_unmap_guest_frame(vvmcx, 1)`) before returning 0. Balanced refcounts.
  - `nsvm_vcpu_initialise` / `nsvm_vcpu_destroy` (lines 55-123): allocates `ns_cached_msrpm`, `ns_merged_msrpm`, `nv_n2vmcx`; on error calls `nsvm_vcpu_destroy(v)` which frees all non-NULL pointers and NULLs them out, and calls `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)`. Balanced and idempotent.
  - `nsvm_vmrun_permissionmap` (lines 303-309): `hvm_map_guest_frame_ro(..., 0)` is always paired with `hvm_unmap_guest_frame(ns_viomap, 0)` when non-NULL.
  - `nsvm_vmcb_guest_intercepts_ioio` (lines 830-842): maps page 0/1 with `hvm_map_guest_frame_ro(gfn, 0)`; on page boundary crossing (lines 837-838) unmaps old `io_bitmap` before mapping `++gfn`; after loop calls `hvm_unmap_guest_frame(io_bitmap, 0)` (safe if NULL). Balanced.
  - `nsvm_vcpu_hostrestore` (lines 244-246): shadow-on-shadow `put_page(pagetable_get_page(v->arch.guest_table))` is dead code because `start_nested_svm` requires `caps.hap` (and `CONFIG_SHADOW_PAGING` is disabled in Qubes `xen/.config`).
- Leads from class e: none.

### f. Error paths that leave state half-updated
- Checked `nestedsvm_vmcb_map` (lines 26-49): unmaps old `nv_vvmcx` and clears `nv_vvmcxaddr = INVALID_PADDR` before trying to map the new `vmcbaddr`; failure leaves `nv_vvmcx == NULL` -> `LEAD X44-0044-06`.
- Checked `nsvm_vcpu_reset` (lines 125-150): called from `nestedhvm_vcpu_reset` via `hvm_set_efer` (`hvm.c:2167`) when `EFER_SVME` transitions 1->0, even if `v` is currently using `nv_n2vmcx` (either in L2 guestmode or mid-vmswitch). Clears `nv_guestmode` and unmaps `nv_vvmcx`, but never restores `v->arch.hvm.svm.vmcb = nv->nv_n1vmcx` / `vmcb_pa = nv->nv_n1vmcx_pa` -> `LEAD X44-0044-02`.
- Checked `nsvm_vcpu_hostrestore` (lines 178-272):
  1. Overwrites `v->arch.hvm.guest_efer`, `guest_cr[4]`, `guest_cr[0]` *before* calling `hvm_set_efer`, `hvm_set_cr4`, `hvm_set_cr0`, defeating `old ^ new` transition checks in `hvm_set_cr0`/`hvm_set_cr4` (e.g. `X86_CR0_PG`, `X86_CR0_CD`, `X86_CR4_PCIDE`, `X86_CR4_PAE/PSE/PGE/SMEP` TLB/paging mode updates).
  2. Restores CR4 before CR0: if L1 had `CR4.CET=1` (`CR0.WP=1`) and L2 cleared `CR0.WP=0`, `hvm_set_cr4(n1vmcb->_cr4, true)` fails with `X86EMUL_EXCEPTION` (`hvm.c:2487`), injects `#GP` into L1, and ignores the error (still returns 0). Same if L1 had `CR4.PCIDE=1` and L2 was non-long-mode or had non-zero low CR3 bits (`hvm.c:2495`).
  3. Always returns 0 even when `hvm_set_efer/cr4/cr0/cr3` fail -> `LEAD X44-0044-08`.
- Checked `nsvm_vmcb_prepare4vmrun` (lines 464-521): same pre-overwrite of `guest_efer`/`guest_cr[4]`/`guest_cr[0]`, CR4 before CR0 ordering, and ignored `X86EMUL_EXCEPTION` errors (injects `#GP` into `n2vmcb` and continues VMRUN setup) -> `LEAD X44-0044-02`, `LEAD X44-0044-08`.
- Checked `nsvm_vcpu_vmrun` (lines 659-708) and `nsvm_vcpu_switch` (lines 1362-1410):
  1. On `NSVM_ERROR_VMENTRY` (`ret == 2`, line 692) or `nsvm_vmrun_permissionmap` failure (`ret == 1`, line 412 -> `NSVM_ERROR_VVMCB` only by coincidence of `1 == NSVM_ERROR_VVMCB`!), when `ret == NSVM_ERROR_VMENTRY`: `nsvm_vcpu_vmrun` enters guestmode (`line 682`), injects `#UD` into `n2vmcb` (`line 696`), clears `nv_vmswitch_in_progress = 0` (`line 698`), and returns `1` (`line 699`) **without setting `svm->ns_vmexit.exitcode`**. Caller `nsvm_vcpu_switch` sees `if ( ret ) goto vmexit;` (`lines 1394-1395`), invokes `nestedsvm_vcpu_vmexit` with **stale** `svm->ns_vmexit.exitcode`, which overwrites `n1vmcb` and `ns_vmcb` and cancels/corrupts the `#UD` path; if `nestedsvm_vcpu_vmexit` returns `NESTEDHVM_VMEXIT_FATALERROR`, `nsvm_vcpu_switch` ignores the return value (`line 1383`) instead of calling `domain_crash()` -> `LEAD X44-0044-05`.
  2. On `NSVM_ERROR_VVMCB` (`ret == 1`), `nsvm_vcpu_vmrun` returns `-1` at line 691 with `nv->nv_vmswitch_in_progress` still `1` (though `nestedsvm_vcpu_vmexit` clears it on normal exit, on `FATALERROR` at line 1327 it stays `1`).
- Leads from class f: `LEAD X44-0044-02`, `LEAD X44-0044-05`, `LEAD X44-0044-06`, `LEAD X44-0044-08`.

### g. Hypercall continuations and preemption
- None of the 30 functions in `nestedsvm.c:1-1492` are hypercall handlers or contain unbounded guest-controlled loops.
- Loops in the chunk:
  - `nsvm_vmrun_permissionmap:317`: fixed 1024 iterations (`MSRPM_SIZE / BYTES_PER_LONG`).
  - `nsvm_vmcb_guest_intercepts_ioio:830`: bounded to `size` in `{1, 2, 4}` iterations.
- Leads from class g: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Audited every `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, `panic` in lines 1-1492:
  1. `nestedsvm.c:904` (`nsvm_vmcb_guest_intercepts_exitcode`): `BUG()` in `default:` branch. Directly reachable by an L1/L2 guest (with `nestedhvm_enabled`) via:
     - L2 executing `RDPRU` (`VMEXIT_RDPRU = 142`, unconditionally intercepted in `construct_vmcb()` at `vmcb.c:67` and OR'd into `n2vmcb` at `nestedsvm.c:397`);
     - L1 setting bits 14..31 of `ns_vmcb->_general2_intercepts` (e.g., `INVPCID`, `MCOMMIT`, `INVLPGB`, `TLBSYNC`) and L2 executing the instruction;
     - L2 triggering `#CP` (`VMEXIT_EXCEPTION_CP = 85`, past `VMEXIT_EXCEPTION_XF = 83`);
     - `hvm_inject_event` passing a vector `>= 20` (e.g., software interrupt or `#CP` or `#VE`) through `nsvm_vmcb_guest_intercepts_event` (`VMEXIT_EXCEPTION_DE + vector`).
     - Causes an immediate **host Xen hypervisor panic** (fixed upstream in commit `d1a5335baa` by changing `BUG()` to `domain_crash(v->domain)`, still unfixed in `r44` 4.22.0 and `r43` 4.19.6) -> `LEAD X44-0044-01`.
  2. `nestedsvm.c:826` (`nsvm_vmcb_guest_intercepts_ioio`): `BUG()` in `default:` of `switch (port)` where `port` is `uint16_t` and cases cover `0..65535` exhaustively (`0..32767` and `32768..65535`). Unreachable (replaced by `BUILD_ERROR` upstream in `0c8460766a`).
  3. `nestedsvm.c:1250` (`nestedsvm_check_intercepts`): `BUG()` on `VMEXIT_NPF` when neither `nestedhvm_paging_mode_hap(v)` nor `paging_mode_hap(v->domain)`. Unreachable because `start_nested_svm()` requires `caps.hap` (and `CONFIG_SHADOW_PAGING` is off in Qubes).
  4. `nestedsvm.c:1329` (`nestedsvm_vcpu_vmexit`): `BUG()` on `NESTEDHVM_VMEXIT_HOST`. Unreachable because `nestedsvm_vmexit_n2n1` only returns `DONE`, `ERROR`, or `FATALERROR`.
  5. `nestedsvm.c:1445` (`nestedsvm_vcpu_interrupt`): `BUG()` in `default:` of `switch (intack.source)`. All 6 enumerators of `enum hvm_intsrc` (`none, pic, lapic, nmi, mce, vector`) are covered.
  6. `ASSERT(nv->nv_vvmcx != NULL)` at lines 353, 609, 674, 763, 1313: stripped in release builds (`# CONFIG_DEBUG is not set`); if `nv_vvmcx` becomes `NULL` via `nestedsvm_vmcb_map` failure or `hvm_set_efer` -> `nestedhvm_vcpu_reset`, release builds perform a ring-0 NULL dereference -> `LEAD X44-0044-02`, `LEAD X44-0044-06`.
  7. `ASSERT(vcpu_nestedhvm(v).nv_vmexit_pending == 0)` at line 1215 (`nestedsvm_check_intercepts`): debug-only check; harmless if `nv_vmexit_pending` is always consumed in `nsvm_vcpu_switch` before VMRUN.
- Leads from class h: `LEAD X44-0044-01`, `LEAD X44-0044-02`, `LEAD X44-0044-06`.

### i. Data copied to a guest that wasn't fully initialised / host state leakage
- Checked `nsvm_vmcb_prepare4vmexit` (lines 943-1108):
  1. **Host segment/SYSCALL/SYSENTER state leak via unconditional `svm_vmsave_pa(nv->nv_n1vmcx_pa)` at line 950**: If a vCPU is in L2 guestmode and gets descheduled (`svm_ctxt_switch_from`, `svm.c:875-876` loads `per_cpu(host_vmcb, cpu)` into hardware FS/GS/TR/LDTR/STAR/LSTAR/CSTAR/SFMASK/SYSENTER/KernelGSBase and sets `vmcb_sync_state = vmcb_needs_vmload`), and before the next `VMRUN` (when `svm_vmenter_helper` would normally call `svm_sync_vmcb(curr, vmcb_needs_vmsave)`), an interrupt or deferred exit triggers `nsvm_vcpu_switch -> nestedsvm_vcpu_vmexit -> nestedsvm_vmexit_n2n1 -> nsvm_vmcb_prepare4vmexit`, line 950 executes `svm_vmsave_pa(nv->nv_n1vmcx_pa)` while **host** state is loaded in hardware registers! This overwrites `n1vmcb`'s FS/GS/TR/LDTR/KernelGSBase/STAR/LSTAR/CSTAR/SFMASK/SYSENTER fields with Xen's own host state (including Xen host TR/GDT/SYSCALL RIPs/GS base) and leaves `vmcb_sync_state = vmcb_needs_vmload` so `svm_vmenter_helper` then loads Xen's host state back into L1 on the next `VMRUN`! L1 can then read Xen's host `LSTAR`/`CSTAR`/`STAR`/`KERNEL_GS_BASE`/`FS`/`GS`/`TR` (defeating KASLR/leaking hypervisor addresses, and corrupting host/guest TR) -> `LEAD X44-0044-04`.
  2. **Unfiltered host `_vintr` bits copied back to `ns_vmcb->_vintr` (line 976) and unfiltered guest `_vintr` / `virt_ext` copied to hardware `n2vmcb` (`nsvm_vmcb_prepare4vmrun:422,438-439`)**:
     - At `nsvm_vmcb_prepare4vmrun:422`: `n2vmcb->_vintr = ns_vmcb->_vintr;` copies ALL 64 bits of guest-supplied `_vintr` straight into the hardware shadow VMCB `n2vmcb` without masking reserved/host-only feature bits such as `vgif_enable` (bit 25), `vnmi_enable` (bit 26), `AVIC_ENABLE` (bit 31), `X2AVIC_ENABLE` (bit 30), `v_nmi_mask`, `v_nmi_pending`, and reserved bits! On Zen 4 / Zen 5 (e.g., Qubes AMD Zen 5 host), enabling `AVIC_ENABLE` or `X2AVIC_ENABLE` in `n2vmcb->_vintr` causes hardware to use `n2vmcb`'s zeroed/unconfigured AVIC backing/logical/physical APIC ID pointers (physical address `0x00000000` -> host physical page 0!) or fail VMRUN with `VMEXIT_INVALID`, and clearing `vnmi_enable` / setting `vgif_enable` desynchronizes Xen's vNMI/vGIF handling (`intr.c:36`, `svm.c:502`).
     - At `nsvm_vmcb_prepare4vmrun:438-439`: `n2vmcb->virt_ext.bytes = n1vmcb->virt_ext.bytes | ns_vmcb->virt_ext.bytes;` ORs all 64 bits of guest-supplied `virt_ext` directly into hardware `n2vmcb->virt_ext`, letting L1 set `vloadsave_enable` (bit 1) even when `paging_mode_hap` or host policy didn't enable it, or set `lbr_enable` (bit 0) without Xen managing host LBRs, or set reserved/future hardware extension bits (e.g. `v_vmsave_vmload`, etc.) directly in hardware VMCB.
     - Also `nsvm_vmcb_prepare4vmrun:388-397` omits `n2vmcb->_general3_intercepts = n1vmcb->_general3_intercepts | ns_vmcb->_general3_intercepts;` (`GENERAL3_INTERCEPT_BUS_LOCK` set in `construct_vmcb` at `vmcb.c:74` is silently dropped while running L2, allowing L2 to bypass Xen's bus-lock DoS rate-limiter).
     - Also `nsvm_vmcb_prepare4vmexit:1060-1064` copies raw hardware `n2vmcb->_efer`, `_cr4`, `_cr0` (which contain Xen's forced `HVM_CR4_HOST_MASK` and `EFER_SVME`) back to `ns_vmcb` (fixed upstream in `b5fadd35f8`).
     - -> `LEAD X44-0044-03`, `LEAD X44-0044-04`.
- Leads from class i: `LEAD X44-0044-03`, `LEAD X44-0044-04`.

### j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- `nestedsvm.c` is SVM HVM/PVH only; PV domains and PV stub domains never run SVM VMCBs.
- Both HVM and PVH guests run under SVM on AMD hosts (`nsvm_vcpu_destroy`, `nsvm_vcpu_switch`, `svm_vmexit_do_stgi` execute for both; all other functions require `XEN_DOMCTL_CDF_nested_virt`).
- Guest mode bit-width: `svm_vmexit_do_stgi` (lines 1472-1492) does not check `vmcb_get_cpl(v->arch.hvm.svm.vmcb) == 0` (nor does `svm_vmexit_do_clgi` just outside the chunk at line 1494, or `svm_vmexit_do_vmrun/vmload/vmsave` in `svm.c`), so ring-3 (CPL > 0) code inside an L1 guest (32-bit or 64-bit) can execute `STGI` (setting `ns_gif = 1` instead of raising `#GP(0)` per AMD APM Vol 2 & 3) and break L1 kernel's `CLGI`-protected critical sections -> `LEAD X44-0044-10`.
- Cross-vCPU interaction: another vCPU of the same domain can concurrently modify the guest page permanently mapped at `nv->nv_vvmcx` while this vCPU is in `nsvm_vmcb_prepare4vmrun` (`LEAD X44-0044-02`).
- Leads from class j: `LEAD X44-0044-02`, `LEAD X44-0044-10`.

### k. XSM checks
- No hypercalls or domctls reside in `nestedsvm.c:1-1492`.
- Enabling `XEN_DOMCTL_CDF_nested_virt` happens only at domain creation via `XEN_DOMCTL_createdomain` (`xen/common/domain.c:809`, `xen/arch/x86/domain.c:597`), protected by `xsm_domctl` (dom0-only under Qubes dummy XSM policy). Neither an unprivileged qube, a stub domain, nor a driver domain can enable `XEN_DOMCTL_CDF_nested_virt` for itself or another domain.
- Leads from class k: none.

### l. Chunk's own XSA history
- `xsa-history.tsv` lists no prior XSAs touching `xen/arch/x86/hvm/svm/nestedsvm.c`.
- Cross-checked related nested-virt XSA patterns (guest-triggerable `BUG()`/`ASSERT()`, missing CPL checks on privileged virtualization instructions, unfiltered hardware VMCS/VMCB control fields, double-fetch of guest VMCB/VMCS, stale nested P2M/TLB, host register leak across nested exits): all found patterns in `nestedsvm.c:1-1492` are recorded in `FINDINGS.md`.
- Leads from class l: covered by `LEAD X44-0044-01` through `LEAD X44-0044-11`.
