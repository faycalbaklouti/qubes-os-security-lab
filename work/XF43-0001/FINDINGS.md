# Findings — X43-0001 (`xen/arch/x86/domain.c:1-1078`, tree `r43`)

## LEAD X43-0001-01 | xen/arch/x86/domain.c:1063 | arch_domain_soft_reset() acquires domain_lock under host p2m_lock and skips time-area teardown when shared_info is unmapped

- **Path from attacker to line:**
  1. An HVM qube (such as `sys-net`, `sys-usb`, or any HVM AppVM) calls `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` -> `domain_shutdown(d, SHUTDOWN_soft_reset)` (`xen/common/domain.c:1080`).
  2. Dom0 `libvirtd` (`libvirt_driver_libxl.so`, `libxlDomainShutdownThread`, verified at `0x1454b..0x14708` on `perf3bm`) handles `LIBXL_SHUTDOWN_REASON_SOFT_RESET` (5) unconditionally by calling `libxl_domain_soft_reset()` (`tools/libs/light/libxl_create.c:2493-2506`, checking `info->type == LIBXL_DOMAIN_TYPE_HVM`) -> `xc_domain_soft_reset()` (`tools/libs/light/libxl_domain.c:1641`).
  3. `do_domctl(XEN_DOMCTL_soft_reset)` (`xen/common/domctl.c:720-727`) -> `domain_soft_reset(d, false)` (`xen/common/domain.c:1472, 1501`) -> `arch_domain_soft_reset(d)` (`xen/arch/x86/domain.c:972`).
  4. When `shared_info` is unmapped (`gfn == INVALID_GFN`), line `1017-1018` jumps to `exit_put_page`, bypassing lines `1060-1064`. When `shared_info` is mapped, line `1020` calls `get_gfn_query(d, gfn_x(gfn), &p2mt)` (acquiring `p2m_lock(hostp2m)` via `xen/arch/x86/mm/mm-locks.h:314-331`) and holds it through line `1063` `unmap_guest_area(v, &v->arch.time_guest_area)` -> `domain_lock(d)` (`xen/common/domain.c:1672`) until `put_gfn()` at line `1067`.

- **Attacker control, missing check, and consequences:**
  ```c
  /* xen/arch/x86/domain.c:1017-1069 */
  if ( gfn_eq(gfn, INVALID_GFN) )
      goto exit_put_page;

  if ( !mfn_eq(get_gfn_query(d, gfn_x(gfn), &p2mt), mfn) )
  ...
  for_each_vcpu ( d, v )
  {
      set_xen_guest_handle(v->arch.time_info_guest, NULL);
      unmap_guest_area(v, &v->arch.time_guest_area);
  }

   exit_put_gfn:
      put_gfn(d, gfn_x(gfn));
   exit_put_page:
      put_page(page);
  ```
  - `shown` — **Lock-order inversion (`p2m_lock` -> `domain_lock`)**: `arch_domain_soft_reset()` acquires `domain_lock(d)` (via `unmap_guest_area` at `domain.c:1063` -> `common/domain.c:1672`) while holding `p2m_lock(hostp2m)` from `get_gfn_query()` (`domain.c:1020-1067`). Xen's existing lock order acquires `domain_lock(d)` before `p2m_lock(hostp2m)` in `hvm_vcpu_reset_state()` (`xen/arch/x86/hvm/hvm.c:4000` `domain_lock(d)` -> `hvm.c:4067` `paging_update_paging_modes(v)` -> `xen/arch/x86/mm/hap/hap.c:779` `get_gfn(d, cr3_gfn, &t)`), reachable from `hvm_s3_suspend()` (`hvm.c:4082,4108`) and `vlapic_init_sipi_one()` (`xen/arch/x86/hvm/vlapic.c:304`). Concurrent execution of the two paths deadlocks both pCPUs (ABBA spinlock hang).
  - `shown` — **Skipped `time_info_guest` and `time_guest_area` cleanup**: If `shared_info` is never mapped or removed from the guest physmap before soft reset (`gfn == INVALID_GFN`), line `1018` returns `0` without clearing `v->arch.time_info_guest` or unmapping `v->arch.time_guest_area`, leaving Xen writing secondary time updates to the pre-reset guest area after `domain_resume(d)`. (This affects only the resetting guest's own RAM and still cleans up on `domain_relinquish_resources` at `domain.c:2479`.)

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: HVM qube (`libxl_domain_soft_reset` at `libxl_create.c:2502` rejects PVH with `ERROR_INVAL`, while `arch_domain_soft_reset` admits any `is_hvm_domain(d)`). Default Qubes HVM qubes include `sys-net`, `sys-usb`, and HVM AppVMs.
  - Config / XSM: `CONFIG_XSM` is unset (`xsm_domctl` restricts `XEN_DOMCTL_soft_reset` to dom0, invoked by `libvirtd`).
  - Unknowns: Because `libxl__domain_destroy()` pauses the stubdom and pauses `d` (`libxl_domain.c:1639`) before `xc_domain_soft_reset()`, we could not establish by source review alone whether a delayed `vlapic_init_sipi_action` tasklet or concurrent external caller can still overlap `arch_domain_soft_reset()` under Qubes defaults to hit the ABBA deadlock in practice.

- **Decisive lab observation (description only):**
  - Lock-order inversion: under a debug Xen build with lock-order checking or concurrent `XEN_DOMCTL_soft_reset` and `hvm_vcpu_reset_state` on an HVM domain with `shared_info` mapped, observe a lock-order diagnostic or two pCPUs stalling in `unmap_guest_area` (`domain_lock`) and `hap_update_paging_modes` (`p2m_lock`).
  - Skipped cleanup: on an HVM guest that registers `VCPUOP_register_vcpu_time_phys_area` and leaves `shared_info` unmapped before `SHUTDOWN_soft_reset`, observe that `arch_domain_soft_reset()` returns `0` with `v->arch.time_guest_area.map` still non-NULL and secondary time updates continuing into the pre-reset frame.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `dev-qubes` `HEAD` `119f9b8f47`): `git log -L :arch_domain_soft_reset:xen/arch/x86/domain.c` ends at `dedbb0e212` ("domain: adjust soft-reset arch dependency"); neither defect is fixed in `119f9b8f47`.
  - `xsa-history.tsv`: lists `XSA-222`, `XSA-277`, and `XSA-548` for `arch_domain_soft_reset`. Upstream `xsa548.patch` does not fix the lock-order inversion or the skipped time-area cleanup on `INVALID_GFN`.
  - Tracker grep (`/srv/qubes-lab/tracker`): already recorded on `r44` by sibling wave lane `XF44-0002` as `X44-0002-01` (`work/XF44-0002/FINDINGS.md:3`). **Not a duplicate of any upstream XSA or pre-wave submission; matches wave lane `XF44-0002` (`X44-0002-01`) on `r44`.**

- **Comparison with `r44`:**
  - Identical code in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/domain.c` (`diff -u` of `arch_domain_soft_reset` between `r43` and `r44` is empty).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/domain.c:arch_domain_soft_reset -k 15`: checked `domain_soft_reset` (`common/domain.c:1472`, calls `unmap_guest_area` without holding `p2m_lock`), `vcpu_reset` (`common/domain.c:1510`), `arch_vcpu_reset` (`domain.c:1551`), `arch_domain_destroy` (`domain.c:930`), and `pt_pirq_softirq_reset` (`drivers/passthrough/x86/hvm.c:116`). None nest `domain_lock` under `p2m_lock`.
  - `xenidx.py query --tree r43 "hold p2m lock or get_gfn while calling domain_lock or unmap_guest_area during reset" -k 12`: checked top hits `unmap_guest_area` (`common/domain.c:1663`), `map_guest_area` (`common/domain.c:1545`, calls `check_get_page_from_gfn` which releases `put_gfn` before `domain_lock` at line 1604), `map_domain_gfn` (`arch/x86/mm/guest_walk.c:533`), `hvm_unmap_guest_frame` (`hvm/hvm.c:2790`), `hvmemul_acquire_page` (`hvm/emulate.c:468`). No other caller nests `domain_lock` inside `p2m_lock`.

- **Optional features/parameters and Qubes defaults:**
  - Soft-reset dispatch in `libvirtd`: enabled unconditionally in Qubes's shipped `libvirt_driver_libxl.so` (`0x1454b` branches on reason `5` before checking `on_reboot=preserve` from `qubes-core-admin/templates/libvirt/xen.xml:114`). Guest cannot change libvirt config, but an HVM guest initiates `SHUTDOWN_soft_reset` directly.
  - HVM vs PVH mode: `sys-net`, `sys-usb`, and HVM qubes use `<type>hvm</type>` (`LIBXL_DOMAIN_TYPE_HVM`, accepted by `libxl_domain_soft_reset` at `libxl_create.c:2502`); standard AppVMs default to PVH (`LIBXL_DOMAIN_TYPE_PVH`, rejected by `libxl_domain_soft_reset`). Guest cannot change its domain type.

- **Ratings:**
  - `defect: high` — Unconditional `p2m_lock -> domain_lock` lock-order inversion against `hvm_vcpu_reset_state()` and unconditionally skipped time-area teardown on `gfn == INVALID_GFN`.
  - `trigger under Qubes defaults: low` — For the ABBA deadlock security impact, `libxl` pauses both stubdom and target domain before `xc_domain_soft_reset()`, making an overlapping `hvm_vcpu_reset_state()` hard to achieve under default Qubes flow (though the non-security skipped time-area cleanup is trivially reachable from any HVM qube).

---

## LEAD X43-0001-02 | xen/arch/x86/domain.c:1007 | Unpatched XSA-548: arch_domain_soft_reset() ignores page_get_owner_and_reference() failure and underflows shared_info refcount in put_page()

- **Path from attacker to line:**
  1. An HVM qube (e.g. `sys-net`, `sys-usb`, or any HVM AppVM) maps `d->shared_info` at a GFN via `XENMEM_add_to_physmap(XENMAPSPACE_shared_info)` and then calls `XENMEM_decrease_reservation` on that GFN -> `guest_remove_page()` (`xen/common/memory.c:315, 421, 435-436`), which calls `put_page_alloc_ref(page)` without excluding xenheap pages, clearing `PGC_allocated` and dropping `count_info` on `virt_to_page(d->shared_info)` to `PGC_xen_heap | 0`.
  2. The HVM qube invokes `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`.
  3. Dom0 `libvirtd` (`libvirt_driver_libxl.so`, `0x1454b..0x14708`) calls `libxl_domain_soft_reset()` (`tools/libs/light/libxl_create.c:2493-2506`) -> `xc_domain_soft_reset()` (`tools/libs/light/libxl_domain.c:1641`) -> `do_domctl(XEN_DOMCTL_soft_reset)` (`xen/common/domctl.c:720-727`) -> `domain_soft_reset()` (`xen/common/domain.c:1472, 1501`) -> `arch_domain_soft_reset()` (`xen/arch/x86/domain.c:972, 1007-1008, 1069`).

- **Attacker control, missing check, and consequences:**
  ```c
  /* xen/arch/x86/domain.c:1007-1018, 1068-1069 */
  owner = page_get_owner_and_reference(page);
  ASSERT( owner == d );

  mfn = page_to_mfn(page);
  gfn = mfn_to_gfn(d, mfn);

  if ( gfn_eq(gfn, INVALID_GFN) )
      goto exit_put_page;
  ...
   exit_put_page:
      put_page(page);
  ```
  - `shown` — **Reference-count underflow and host crash (`BUG()`)**: When `page->count_info` is `PGC_xen_heap | 0`, `page_get_owner_and_reference(page)` (`xen/arch/x86/mm.c:2542-2554`) returns `NULL` without incrementing the count. `ASSERT( owner == d )` at `domain.c:1008` is compiled out in the Qubes release build (`# CONFIG_DEBUG is not set` in `r43` `xen/.config`). Execution then takes `gfn == INVALID_GFN` -> `goto exit_put_page` (`1017-1018`) and calls `put_page(page)` (`1069`), decrementing `count_info` from `0x4000000000000000` to `0x3fffffffffffffff` (clearing `PGC_xen_heap` and corrupting `PGC_state`/`PGC_broken`), which triggers a deterministic host `BUG()` panic in `mark_page_free()` (`xen/common/page_alloc.c:1427-1442`) during subsequent domain teardown.

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any HVM qube (`sys-net`, `sys-usb`, or HVM AppVM; `LIBXL_DOMAIN_TYPE_HVM`). PVH qubes are blocked at `libxl_domain_soft_reset()` (`libxl_create.c:2502`).
  - Config / XSM: `CONFIG_DEBUG` is unset in `r43` `xen/.config`; `CONFIG_XSM` is unset; `r43` (`4.19.6-9`) does not yet include `XSA-548`.
  - Unknowns: none for source reachability (live Xen/libvirt conditions on Qubes 4.3.2 were already established in prior tracker records).

- **Decisive lab observation (description only):**
  - On `r43` (`4.19.6-9`), after an HVM qube drops the allocation reference on its `shared_info` page via `XENMEM_decrease_reservation` and requests `SHUTDOWN_soft_reset`, observe `virt_to_page(d->shared_info)->count_info` underflowing to `0x3fffffffffffffff` in `arch_domain_soft_reset()` followed by a Xen host `BUG()` crash when the domain is torn down.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `dev-qubes` `HEAD` `119f9b8f47`): still unpatched on `dev-qubes` (`git log -L :arch_domain_soft_reset:xen/arch/x86/domain.c` ends at `dedbb0e212`), though fixed upstream in Xen `staging` (`13bb384d4a`) and `stable-4.19` (`1d0012de0d`) as **XSA-548 (CVE-2026-142565)**.
  - `xsa-history.tsv`: explicitly lists `XSA-548:13bb384d4a1e(+6)` for `xen/arch/x86/domain.c`, absent from `r43` `4.19.6-9` (`meta/r43/patches.tsv` stops at `0514-xsa552-4.19-2.patch` without `XSA-548`).
  - Tracker grep (`/srv/qubes-lab/tracker`): **Known / duplicate** of XSA-548 (`CVE-2026-142565`), tracker `11327-04` (`patches/verified/xen-qemu/11327-04-xen-419-soft-reset-shared-info-refcount.patch`), and wave lane `XF44-0002` (`X44-0002-02`). Do not file a duplicate upstream report.

- **Comparison with `r44`:**
  - Identical vulnerable code in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/domain.c` (`diff -u` of `arch_domain_soft_reset` is empty; `XSA-548` is unpatched in `r44` `4.22.0-1` as well).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/domain.c:arch_domain_soft_reset -k 15`: none of the top similar reset functions call `page_get_owner_and_reference()`.
  - `xenidx.py query --tree r43 "call page_get_owner_and_reference with only ASSERT check before put_page" -k 12` plus full `grep` of all `page_get_owner_and_reference()` callers in `r43/xen/`: checked `arch/x86/mm/p2m.c:351`, `arch/x86/mm.c:878,2568,4399`, `arch/x86/include/asm/p2m.h:1054`, `arch/x86/pv/ro-page-fault.c:325`, `common/grant_table.c:1147,2868,3618`, and `common/page_alloc.c:1680`. Every other caller explicitly checks the returned owner pointer before calling `put_page()`; `arch_domain_soft_reset()` is the only unchecked site.

- **Optional features/parameters and Qubes defaults:**
  - `CONFIG_DEBUG`: unset in `r43` `xen/.config` (`# CONFIG_DEBUG is not set`), stripping `ASSERT( owner == d )`. Guest cannot change it.
  - HVM mode and `libvirt_driver_libxl.so` soft-reset handling: HVM default for `sys-net`, `sys-usb`, and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml`); `libvirt_driver_libxl.so` invokes `libxl_domain_soft_reset()` unconditionally on `SHUTDOWN_soft_reset`. Guest cannot change domain type or libvirt config, but initiates both hypercalls directly.

- **Ratings:**
  - `defect: high` — Unchecked `page_get_owner_and_reference()` with unconditional `put_page()` directly corrupts `page_info.count_info` and panics the Xen host (`BUG()`).
  - `trigger under Qubes defaults: high` — Directly reachable on unpatched Qubes OS 4.3.2 (`r43` `4.19.6-9`) from default HVM qubes (`sys-net`, `sys-usb`, or any HVM AppVM) via `XENMEM_decrease_reservation` + `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (already tracked as XSA-548 / `11327-04`).
