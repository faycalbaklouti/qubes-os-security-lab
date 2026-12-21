# Findings — X43-0080 (`tools/libs/light/libxl_pci.c:1416-2769`, r43)

## LEAD X43-0080-01 | tools/libs/light/libxl_pci.c:1850 | `device_pci_add_done()` fails to roll back stubdom PCI attach and IOMEM/IOPORT/IRQ grants on hotplug failure

- **Path:** Dom0 initiates PCI hotplug (`starting == false`) to a running HVM qube with a PV stubdomain: `libxl_device_pci_add()` (`libxl_pci.c:1655`) -> `libxl__device_pci_add()` (`1747-1750`) -> `do_pci_add(egc, stubdomid, pas)` (`1188`) -> `pci_add_dm_done()` (`1459,1469,1493,1501,1522,1553`, granting stubdom IOPORT/IOMEM/IRQ, pciback `allow_interrupt_control`, and xen-pciback export) -> `device_pci_add_stubdom_wait()` (`1777`, compromised stubdom can delay `Connected` until timeout) or `device_pci_add_stubdom_done()` (`1841`) -> `do_pci_add(egc, domid, pas)` -> `pci_add_qmp_device_add()`/`pci_add_qmp_query_pci_cb()`/`pci_add_timeout()` (compromised stubdom QEMU returns QMP error, invalid JSON, or timeout) -> `pci_add_dm_done()` (`1440`, skips `xc_assign_device(domid)`) -> `device_pci_add_done()` (`1850-1878`).
- **Attacker control and defect:** The compromised stubdomain controls pcifront attach acknowledgment and QMP `device_add`/`query-pci` responses. When it induces any non-zero `rc` after `do_pci_add(egc, stubdomid, pas)` succeeded, `device_pci_add_done()` removes `/libxl/pci/<bdf>/domid` and reports attach failure without detaching the PCI device from `stubdomid` or revoking its Xen grants:
  ```c
  // tools/libs/light/libxl_pci.c:1747-1752
      if (stubdomid != 0 && !starting) {
          pas->callback = device_pci_add_stubdom_wait;
          do_pci_add(egc, stubdomid, pas); /* must be last */
          return;
      }
  // tools/libs/light/libxl_pci.c:1859-1877
      if (rc) {
          ...
          pci_info_xs_remove(gc, pci, "domid");
      }
      libxl_device_pci_dispose(pci);
      aodev->rc = rc;
      aodev->callback(egc, aodev);
  ```
  - **Consequences:**
    - `shown`: `device_pci_add_done()` leaves `pci` exported in `/local/domain/0/backend/pci/<stubdomid>/0/` with `allow_interrupt_control` enabled and retains `stubdomid`'s Xen `iomem_permission`, `ioport_permission`, and `irq_permission` while clearing `/libxl/pci/<bdf>/domid` and leaving the device unassigned from `domid` in Xen (`DOMID_IO`).
    - `inferred`: If dom0 subsequently attaches the supposedly free PCI device to another qube or rebinds it to dom0, the compromised PV64 stubdomain still holds Xen IOMEM/IOPORT/IRQ permissions (and pciback access until unbound) to that device's physical BARs and IRQ, breaking cross-qube / dom0 device isolation.
- **Preconditions under Qubes defaults:** Target qube is a running HVM with a PV64 Linux stubdomain (Qubes default for HVM qubes with PCI devices) and compromised stubdom QEMU/kernel; dom0/user attempts a runtime PCI hotplug (`starting == false`) into that qube, and later reassigns or rebinds the device after hotplug fails. XSM is off (dummy policy). Whether `qubesd`/libvirt performs any external rollback on `libxl_device_pci_add` failure was not established here (`unknown`).
- **Decisive lab observation:** Hotplug a PCI device into a running stubdom-backed HVM whose stubdomain returns a QMP error on `device_add`; observe `libxl_device_pci_add` returning non-zero and `/libxl/pci/<bdf>/domid` absent while `xl pci-list <stubdom>` (or `/local/domain/0/backend/pci/<stubdom>/0/`) still lists the BDF and `xl debug-keys q` / Xen rangesets show `stubdomid` still holding IOMEM/IOPORT/IRQ permissions for the device's BARs.
- **Duplicate search:**
  - Newest upstream (`dev-qubes`): unchanged in `device_pci_add_done()` (`git log -L :device_pci_add_done:tools/libs/light/libxl_pci.c`).
  - `xsa-history.tsv`: XSA-61 (`826eb17271d3`) added `xc_test_assign_device()`, not stubdom hotplug rollback; XSA-302 (`319f9a0ba94c`) added `DOMID_IO` quarantine, leaving the device quarantined while still attached to `stubdomid`.
  - Tracker grep: `XF44-0241-09` only noted dom0-only clearing of `/libxl/pci/<bdf>/domid` on early `xc_test_assign_device` failure; the stubdom-induced hotplug leak of IOMEM/IOPORT/IRQ/pciback grants is not previously reported.
- **Comparison with `r44`:** Same code in `r44` (`tools/libs/light/libxl_pci.c:1755-1783`).
- **Variants (`xenidx.py`):** Checked `similar` hits `add_pcis_done` (startup multidev; domain destroyed on boot failure), `pci_remove_done` (covered by `X43-0080-03`), `pci_add_dm_done` (clean on `rc != 0`), and `query` hits `libxl__device_pci_add_xenstore` / `pci_remove_detached`. No other hotplug-add rollback path exists in this chunk.
- **Optional features/modes:**
  - Linux stubdomain (`linux-stubdom`): default `True` in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - Runtime PCI hotplug (`starting == false`): triggered by dom0 `qvm-pci attach` on a running HVM; guest cannot initiate it.
- **Ratings:**
  - `defect: high` — Clear missing rollback of hypervisor hardware permissions and pciback export on an attacker-inducible error path.
  - `trigger under Qubes defaults: medium` — Reached under default Linux-stubdom HVM configuration, but requires dom0 to attempt runtime PCI hotplug into a compromised qube and then reuse the device elsewhere.

## LEAD X43-0080-02 | tools/libs/light/libxl_pci.c:1958 | `qemu_pci_remove_xenstore()` dereferences NULL `state` from stubdom-writable xenstore node in `strlen()`

- **Path:** HVM PCI detach with `QEMU_XEN_TRADITIONAL`: `libxl_device_pci_remove()`/`libxl_device_pci_destroy()` (`2484`/`2500`) -> `libxl__device_pci_remove_common()` -> `device_pci_remove_common_next()` (`2452`) -> `do_pci_remove()` (`2032-2039`) -> `pci_remove_qemu_trad_watch_state_cb()` (`2073`) -> `qemu_pci_remove_xenstore()` (`1938,1958`).
- **Attacker control and defect:** The stubdomain (`dm_domid`) owns `/local/domain/<dm_domid>/device-model/<domid>/` and can remove `.../state` after `check_qemu_running()` sees `"running"` and before line `1938` re-reads it. Line `1938` does not check `state != NULL`, so line `1958` passes `NULL` to `strlen()`:
  ```c
  // tools/libs/light/libxl_pci.c:1937-1939, 1957-1958
      path = DEVICE_MODEL_XS_PATH(gc, dm_domid, domid, "/state");
      state = libxl__xs_read(gc, XBT_NULL, path);
      ...
      path = DEVICE_MODEL_XS_PATH(gc, dm_domid, domid, "/state");
      xs_write(ctx->xsh, XBT_NULL, path, state, strlen(state));
  ```
  - **Consequences:**
    - `shown`: `strlen(NULL)` triggers a `SIGSEGV` crash inside dom0 `libxl` (`libvirtd` / `xl`).
- **Preconditions under Qubes defaults:** Requires `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` (`linux-stubdom` feature disabled, i.e., legacy mini-os stubdomain), plus PCI detach against that HVM. XSM is off.
- **Decisive lab observation:** Under a `QEMU_XEN_TRADITIONAL` stubdomain, remove `/local/domain/<dm_domid>/device-model/<domid>/state` between `"running"` and `qemu_pci_remove_xenstore()` line 1938 during PCI detach; observe `SIGSEGV` at `strlen(state)` in dom0 `libxl`.
- **Duplicate search:**
  - Newest upstream (`dev-qubes`): fixed/removed by commit `19ab8356ab` (*"tools: remove support for running a guest with qemu-traditional"*).
  - `xsa-history.tsv`: `XSA-57` tightened PV console xenstore permissions, not `device-model/<domid>/state`.
  - Tracker grep: no existing report for `qemu_pci_remove_xenstore`.
- **Comparison with `r44`:** Not present in `r44` (`qemu_pci_remove_xenstore` and `qemu_pci_add_xenstore` were deleted in Xen 4.22).
- **Variants (`xenidx.py`):** `similar` hit `qemu_pci_add_xenstore` (`libxl_pci.c:1053,1078`, outside this chunk) has the identical missing `NULL` check on `state` and `vdevfn`; `query` hits in `libxl_xshelp.c` were clean.
- **Optional features/modes:**
  - `QEMU_XEN_TRADITIONAL` (`linux-stubdom=False`): non-default in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:196` defaults `linux-stubdom` to `True`, which uses `QEMU_XEN`); guest cannot change it.
- **Ratings:**
  - `defect: high` — Direct unchecked NULL pointer dereference on a stubdom-writable xenstore node.
  - `trigger under Qubes defaults: low` — Requires non-default legacy `qemu-traditional` stubdomain (and removed in `r44`).

## LEAD X43-0080-03 | tools/libs/light/libxl_pci.c:2373 | `pci_remove_done()` and `pci_remove_stubdom_done()` discard PV/stubdom xenstore detach errors, reporting success while `xen-pciback` keeps the device exported

- **Path:** Dom0 detaches a PCI device from a PV driver domain or from a stubdom-backed HVM: `libxl_device_pci_remove()`/`libxl_device_pci_destroy()` (`2484`/`2500`) -> `libxl__device_pci_remove_common()` -> `device_pci_remove_common_next()` -> `do_pci_remove()` -> `pci_remove_detached()` (`2347` for stubdom cascade, `2354` for PV) -> `pci_remove_done()` (`2373`) -> `libxl__device_pci_remove_xenstore()` (`247,278`, waits for PV `xen-pcifront` to release device) -> `device_pci_remove_common_next()` (`2464`) -> `pci_remove_stubdom_done()` (`2362`).
- **Attacker control and defect:** A compromised PV stubdomain or PV driver domain controls its `xen-pcifront` frontend state and can refuse to acknowledge `XenbusStateClosing`/`XenbusStateReconfiguring`, causing `libxl__wait_for_backend()` (`libxl_pci.c:247,278`) to time out and `libxl__device_pci_remove_xenstore()` to return `ERROR_FAIL` before removing `dev-i` from xenstore. `pci_remove_done()` ignores that return value, and `pci_remove_stubdom_done()` unconditionally passes `0` instead of `aodev->rc`:
  ```c
  // tools/libs/light/libxl_pci.c:2357-2376
  static void pci_remove_stubdom_done(libxl__egc *egc, libxl__ao_device *aodev)
  {
      pci_remove_state *prs = CONTAINER_OF(aodev, *prs, stubdom_aodev);
      pci_remove_done(egc, prs, 0);
  }

  static void pci_remove_done(libxl__egc *egc, pci_remove_state *prs, int rc)
  {
      EGC_GC;
      if (rc) goto out;
      libxl__device_pci_remove_xenstore(gc, prs->domid, &prs->pci);
  out:
      device_pci_remove_common_next(egc, prs, rc);
  }
  ```
  - **Consequences:**
    - `shown`: `libxl_device_pci_remove()`/`libxl_device_pci_destroy()` clears `/libxl/pci/<bdf>/domid` (`2464`) and returns `0` (success) while `dev-i` remains in `/local/domain/0/backend/pci/<domid>/0/` with `xen-pciback` still bound to the refusing PV/stubdom frontend.
    - `inferred`: The compromised PV stubdomain or PV domain retains live `xen-pciback` config-space/MSI access over its `xen-pcifront` ring even as dom0 treats the detach as complete and may reassign the device.
- **Preconditions under Qubes defaults:** Runtime PCI hot-unplug from a running PV driver domain or stubdom-backed HVM while the domain remains alive (note `EXP-U18/finding-03` established that `qvm-pci detach` on running HVMs is currently refused/broken in Qubes due to missing `backend/pci/<hvm>/0`, whereas direct `libxl_device_pci_destroy` with `force=true` or PV hot-unplug reaches `pci_remove_done`). On full domain destroy, `stubdomid` is destroyed anyway. XSM is off.
- **Decisive lab observation:** Trigger `libxl_device_pci_destroy` (or PV `libxl_device_pci_remove`) while the PV stubdomain/domain refuses `xen-pcifront` detach; observe `libxl` returning `rc = 0` and clearing `/libxl/pci/<bdf>/domid` while `/local/domain/0/backend/pci/<stubdom_or_pv>/0/dev-0` remains present in `Closing`/`Reconfiguring` state.
- **Duplicate search:**
  - Newest upstream (`dev-qubes`): unchanged (`git log -L :pci_remove_stubdom_done:tools/libs/light/libxl_pci.c`).
  - `xsa-history.tsv`: not addressed by any prior XSA.
  - Tracker grep: overlaps with `XF44-0241-02` (r44 chunk for the same functions).
- **Comparison with `r44`:** Same code in `r44` (`tools/libs/light/libxl_pci.c:2200-2219`).
- **Variants (`xenidx.py`):** Checked `similar` hits `device_pci_add_done` (`X43-0080-01`), `pci_remove_detached` (also overwrites `xc_deassign_device` error with `rc = 0` at `2352`), and `do_pci_remove`.
- **Optional features/modes:**
  - Runtime PCI hot-unplug on running PV domain or `force=true` HVM detach: non-default for HVM in Qubes (`qubesd` refuses HVM hot-unplug per `EXP-U18`); PV PCI passthrough requires opt-in PV virtualization mode. Guest cannot change virtualization mode.
- **Ratings:**
  - `defect: high` — Silently discards detach failures and clears ownership metadata while leaving backend export live.
  - `trigger under Qubes defaults: low` — HVM hot-unplug is currently blocked in `qubesd` (`EXP-U18`) and full shutdown destroys the stubdomain; mainly impacts PV driver domains or direct `libxl_device_pci_destroy`.

## LEAD X43-0080-04 | tools/libs/light/libxl_pci.c:2584 | `libxl__device_pci_destroy_all()` skips `xc_deassign_device()` for every stubdom-backed HVM, exposing `domain_kill()` with live IOMMU-assigned PCI devices

- **Path:** Normal shutdown or kill of any Qubes HVM driver domain with PCI passthrough (`sys-net`, `sys-usb`): `libxl_domain_destroy()` (`libxl_domain.c:1084`) -> `libxl__domain_destroy()` (`1147,1156`) -> `libxl__destroy_domid(egc, &dds->domain)` (`1245`) -> `libxl__device_pci_destroy_all(egc, domid, &dis->multidev)` (`libxl_pci.c:2584`) -> `libxl_device_pci_list()` -> `libxl__device_pci_get_path()` (`2571`) -> reads `/local/domain/0/backend/pci/<domid>/0/num_devs` (absent because `pci_add_dm_done:1552` skipped `libxl__device_pci_add_xenstore` for stubdom-backed HVMs) -> returns `NULL` -> `libxl__device_pci_destroy_all()` returns at `2586` -> `destroy_domid_pci_done()` -> `xc_domain_destroy(domid)` (`XEN_DOMCTL_destroydomain` -> Xen `domain_kill(domid)`).
- **Attacker control and defect:** A compromised HVM driver domain (`sys-net`/`sys-usb`) controls its assigned PCI device's DMA engine and holds active writable foreign grant mappings (`GNTMAP_host_map`) from victim frontend qubes (e.g., `sys-firewall` or AppVMs). Because `pci_add_dm_done:1552` never creates `backend/pci/<domid>/0` when `libxl_get_stubdom_id(CTX, domid) != 0`, `libxl__device_pci_destroy_all(domid)` always returns at line `2586` without calling `xc_deassign_device(domid)` or `libxl__device_pci_reset()`:
  ```c
  // tools/libs/light/libxl_pci.c:1552-1555
      if (!libxl_get_stubdom_id(CTX, domid))
          rc = libxl__device_pci_add_xenstore(gc, domid, pci, starting);
      else
          rc = 0;
  // tools/libs/light/libxl_pci.c:2584-2587
      pcis = libxl_device_pci_list(CTX, domid, &num);
      if ( pcis == NULL )
          return;
  ```
  Meanwhile, `libxl__destroy_domid(stubdomid)` skips `xc_deassign_device()` because `isstubdom == true` (`libxl_pci.c:2321,2328`).
  - **Consequences:**
    - `shown`: For every stubdom-backed HVM domain with PCI passthrough, `libxl` never calls `xc_deassign_device(domid)` before `xc_domain_destroy(domid)`, so `XEN_DOMCTL_destroydomain` (`domain_kill(domid)`) always runs with `!list_empty(&domid->pdev_list)`.
    - `inferred`: Directly removes the `libxl` pre-deassignment mitigation that prior tracker reviews (`EXP-U67-ver`, `XV-011`, `XF44-0098`) relied on to downgrade Xen's `domain_kill()` ordering bug (`gnttab_release_mappings()` freeing foreign grant refs before `pci_release_devices()` / `iommu_free_pgtables()`), making that DMA use-after-free window reachable on normal `sys-net`/`sys-usb` teardown.
- **Preconditions under Qubes defaults:** Standard Qubes OS HVM driver domain (`sys-net` or `sys-usb`, HVM with default `linux-stubdom=True` and PCI passthrough) holding foreign grant mappings from another qube when shut down or destroyed. XSM is off. Whether `stubdom`'s `libxl__device_pci_reset()` in `libxl__destroy_domid(stubdomid)` completes before `xc_domain_destroy(domid)` depends on `stubdomid` destroy timing (note `libxl__domain_destroy` starts `stubdom` destroy before `domain` destroy at `libxl_domain.c:1147-1156`, and `stubdom` runs synchronous `libxl__device_pci_reset()` before `libxl__wait_for_backend()` on PV stubdoms — whether an unresettable/no-strict-reset device or concurrent `libxl__destroy_domid` path preserves live DMA across `gnttab_release_mappings()` should be confirmed in lab testing).
- **Decisive lab observation:** Destroy a stubdom-backed HVM qube (`sys-net` or test HVM with PCI passthrough) under `xl -vvv` or Xen hypervisor trace; observe `libxl__device_pci_destroy_all(domid)` returning immediately with zero `xc_deassign_device(domid)` calls and Xen `domain_kill(domid)` entering `gnttab_release_mappings()` with `!list_empty(&d->pdev_list)`.
- **Duplicate search:**
  - Newest upstream (`dev-qubes`): unchanged (`libxl__device_pci_destroy_all` untouched since `7499b22ba1`; `pci_add_dm_done:1552` since `83aa53f11094`).
  - `xsa-history.tsv`: XSA-302 (`319f9a0ba94c`) relies on deassigning/quarantining PCI devices cleanly.
  - Tracker grep: `EXP-U18/finding-03` documented `libxl_device_pci_list(hvm)` returning `NULL` for hot-unplug, and `EXP-U67-02`/`XV-011`/`XF44-0098` assumed `libxl__device_pci_destroy_all()` deassigned PCI devices before `xc_domain_destroy()`; the interaction breaking pre-deassignment on stubdom-backed HVM teardown is not in `XF44-0241` or prior reports.
- **Comparison with `r44`:** Same code in `r44` (`tools/libs/light/libxl_pci.c:1457,2420-2442`).
- **Variants (`xenidx.py`):** Checked `similar` hit `do_pci_remove` (same `libxl_device_pci_list` bug, tracked in `EXP-U18`) and `query` hits `libxl__domain_destroy` / `libxl__destroy_domid` / `destroy_domid_pci_done`.
- **Optional features/modes:**
  - HVM + Linux stubdomain + PCI passthrough: default Qubes configuration for `sys-net` and `sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:196`). Guest cannot change it.
- **Ratings:**
  - `defect: high` — Unconditionally omits `xc_deassign_device(domid)` before `xc_domain_destroy(domid)` on every stubdom-backed HVM with PCI passthrough.
  - `trigger under Qubes defaults: high` — Hit on every normal shutdown/destroy of `sys-net` and `sys-usb` under Qubes OS defaults (note the resulting DMA UAF impact also depends on Xen `domain_kill()` + whether `stubdom`'s FLR halted DMA).

## LEAD X43-0080-05 | tools/libs/light/libxl_pci.c:2685 | Qubes patch 1017 `libxl__grant_igd_opregion_permission()` has dead `fread < 0` check and grants 3 host MMIO pages from unvalidated PCI config `0xfc`

- **Path:** HVM domain startup with `gfx_passthru` enabled and Intel IGD `0000:00:02.0` assigned: `domcreate_launch_dm()` (`libxl_create.c:1907`) -> `libxl__grant_vga_iomem_permission()` (`libxl_pci.c:2742`) -> `libxl__grant_igd_opregion_permission()` (`2665-2711`).
- **Attacker control and defect:** Line `2685` reads 4 bytes from `/sys/bus/pci/devices/0000:00:02.0/config` at offset `0xfc` (`ASLS`, a writable Intel IGD PCI config register) into uninitialized `uint32_t igd_host_opregion`. Because `fread()` returns unsigned `size_t` (`0` or `1`), `if (ret < 0)` at `2686` never catches short reads. Furthermore, `igd_host_opregion` is never validated (e.g., non-zero, within firmware-reserved region) and `stubdom_domid` is not checked for `0` before granting 3 pages via `xc_domain_iomem_permission()`:
  ```c
  // tools/libs/light/libxl_pci.c:2685-2700
      ret = fread((void*)&igd_host_opregion, 4, 1, f);
      if (ret < 0) {
          LOGED(ERROR, domid, "Unable to read opregion register");
          goto out;
      }

      ret = xc_domain_iomem_permission(CTX->xch, stubdom_domid,
                                       (unsigned long)(igd_host_opregion >> XC_PAGE_SHIFT), 0x3, 1);
      ...
      ret = xc_domain_iomem_permission(CTX->xch, domid,
                                       (unsigned long)(igd_host_opregion >> XC_PAGE_SHIFT), 0x3, 1);
  ```
  - **Consequences:**
    - `shown`: Short/failed `fread()` leaves `igd_host_opregion` uninitialized and proceeds to `xc_domain_iomem_permission()`; `igd_host_opregion == 0` grants MFN `0..2`; `stubdom_domid == 0` targets dom0.
    - `inferred`: If IGD `0000:00:02.0` was previously passed through with `permissive=1` (allowing a compromised guest/stubdom to overwrite host PCI config `0xfc`) and that register survives reset (`no-strict-reset` or sticky register), the next `gfx_passthru` guest and its stubdomain are granted Xen IOMEM permission to 3 attacker-chosen host MMIO pages.
- **Preconditions under Qubes defaults:** Requires explicit `gfx_passthru` configuration for Intel IGD `0000:00:02.0` (not enabled by default in Qubes OS); cross-domain arbitrary MMIO additionally requires a prior permissive passthrough owner able to modify host config `0xfc` across reset. XSM is off.
- **Decisive lab observation:** Read/inspect `/sys/bus/pci/devices/0000:00:02.0/config` offset `0xfc` (or test with zeroed/short config file) during `libxl__grant_igd_opregion_permission()`; observe `fread()` returning `0` not triggering the `ret < 0` error path and `xc_domain_iomem_permission()` being called with uninitialized/zero/modified `igd_host_opregion >> 12`.
- **Duplicate search:**
  - Newest upstream (`dev-qubes`): unchanged (`aa8e4d17ad`, Qubes patch `1017`).
  - `xsa-history.tsv`: Qubes-only patch, no XSA.
  - Tracker grep: known in `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md` (item 6), `LHF-SWEEP-C-20261217/triage.tsv:450`, and `XF44-0241-04`.
- **Comparison with `r44`:** Same code in `r44` (`tools/libs/light/libxl_pci.c:2508-2554`).
- **Variants (`xenidx.py`):** Checked `similar` hit `libxl__grant_legacy_vga_permissions` (`2601-2663`: same missing `stubdom_domid != 0` guard at `2612,2633,2641`, no `fread`), `libxl__grant_vga_iomem_permission` (`2713-2745`: omits `pci->domain == 0` check at `2733`), and `query` hits in `xen/drivers/vpci/`.
- **Optional features/modes:**
  - `gfx_passthru`: defaults to `false` in `libxl` (`libxl_create.c:486-487`) unless explicitly enabled in domain config; guest cannot change it.
  - `permissive=1` / `no-strict-reset`: opt-in dom0 PCI options; guest cannot change them.
- **Ratings:**
  - `defect: high` — Dead error check (`size_t < 0`), uninitialized variable use, unvalidated hardware register passed to IOMEM grant, and missing `stubdom_domid != 0` guard.
  - `trigger under Qubes defaults: low` — Requires non-default Intel IGD `gfx_passthru` (and prior permissive config write for attacker control).
