# Findings — Chunk X44-0241

Chunk: `X44-0241` | tree `r44` (`tools/libs/light/libxl_pci.c:1466-2612`) | 35 functions reviewed | 9 distinct leads (covering 10 `lead` rows in `LEDGER.tsv`; `pci_remove_stubdom_done` and `pci_remove_done` share one coupled defect chain in `LEAD X44-0241-02`).

Note on reachability in Qubes OS defaults: `libxl` runs in trusted `dom0`. Under Qubes defaults, the only attacker-controlled inputs entering lines `1466-2612` are (a) QMP JSON responses from a compromised HVM stubdomain (`sys-net-dm`, `sys-usb-dm`), (b) `pcifront`/`pciback` xenbus teardown stalls or failures caused by a compromised PV stubdomain or PV driver domain, and (c) IGD PCI config space register `0xfc` when opt-in IGD `gfx_passthru` is enabled. Leads `X44-0241-01` through `X44-0241-04` involve untrusted domain inputs or cross-domain isolation boundaries; leads `X44-0241-05` through `X44-0241-09` are clear dom0-only toolstack bugs noted per the review instructions ("a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug").

---

## LEAD X44-0241-01 | tools/libs/light/libxl_pci.c:2003 | Non-array QMP `query-pci` reply bypasses PCI detach check and triggers premature host teardown with `rc=0`

- **Path from attacker to line:**
  1. Compromised QEMU inside an HVM stubdomain (or device model) receives QMP `device_del` from `pci_remove_qmp_device_del()` (`tools/libs/light/libxl_pci.c:1912-1936`), called from `do_pci_remove()` (`libxl_pci.c:1900`) <- `device_pci_remove_common_next()` (`libxl_pci.c:2295`) <- `libxl__device_pci_remove_common()` (`libxl_pci.c:2268`) <- `libxl_device_pci_remove()` (`libxl_pci.c:2327`) / `libxl_device_pci_destroy()` (`libxl_pci.c:2343`) / `libxl__device_pci_destroy_all()` (`libxl_pci.c:2437`).
  2. Compromised QEMU answers `device_del` with `{"return": {}}`, causing `pci_remove_qmp_device_del_cb()` (`libxl_pci.c:1938-1955`) to call `pci_remove_qmp_retry_timer_cb()` (`libxl_pci.c:1961-1975`), which sends QMP `query-pci` with callback `pci_remove_qmp_query_cb`.
  3. Compromised QEMU answers `query-pci` with a valid QMP return whose `"return"` field is a non-array JSON value (for example `{"return": {}}`, `{"return": null}`, or `{"return": "x"}`).
  4. `qmp_ev_handle_message()` (`tools/libs/light/libxl_qmp.c:1820-1829`) extracts `"return"` with `JSON_ANY` and invokes `pci_remove_qmp_query_cb(egc, qmp, response, 0)`.
  5. At `libxl_pci.c:2003`, `libxl__json_array_get(response, 0)` calls `libxl__json_object_get_array(response)` (`libxl_json.c:833`), which returns `NULL` for any non-array object. The `for` loop executes 0 iterations and falls through to `out:` with `rc == 0`, invoking `pci_remove_detached(egc, prs, 0)`.

- **What the attacker controls and what goes wrong:**
  The stubdomain controls the JSON value returned for `"return"` in QMP `query-pci`.
  ```c
  // tools/libs/light/libxl_pci.c:1992-2035
  if (rc) goto out;

  libxl__ev_qmp_dispose(gc, qmp);
  ...
  for (i = 0; (bus = libxl__json_array_get(response, i)); i++) {
      ...
      devices = libxl__json_map_get("devices", bus, JSON_ARRAY);
      if (!devices) {
          rc = ERROR_QEMU_API;
          goto out;
      }
      ...
  }

  out:
      pci_remove_detached(egc, prs, rc); /* must be last */
  ```
  Consequences:
  - `[shown]` `pci_remove_qmp_query_cb()` fails to check `libxl__json_object_is_array(response)` before the loop. Unlike malformed elements inside an array (which fail with `ERROR_QEMU_API` and block `pci_remove_detached()` when `force == false`), a non-array reply silently succeeds with `rc == 0`.
  - `[shown]` `pci_remove_detached(egc, prs, 0)` proceeds with `force == false` to revoke IOMEM/IOPORT/IRQ permissions, issue FLR, call `xc_deassign_device()`, and remove xenstore state even though QEMU never detached the device or unbound its MSI-X PIRQs.
  - `[inferred]` Note that a compromised QEMU can already return an empty array `[]` (which passes an `is_array` check too) to lie about device removal; thus `is_array` fixes protocol validation consistency, whereas preventing premature `xc_deassign_device` while MSI-X vectors remain bound requires hypervisor/toolstack enforcement (compare `EXP-U55/finding-09` / advisory `86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md`).

- **Preconditions under Qubes defaults:**
  - Attacker must control the QEMU device model (compromised stubdomain) of an HVM domain undergoing PCI hot-unplug (`libxl_device_pci_remove` with `force=false`).
  - **Critical Qubes default blocker:** Under Qubes OS defaults, HVM qubes with a stubdomain do **not** have a `/local/domain/0/backend/pci/<hvm-domid>/0` xenstore entry because `pci_add_dm_done()` (`libxl_pci.c:1457`, upstream commit `83aa53f11094`) skips `libxl__device_pci_add_xenstore()` when `libxl_get_stubdom_id() != 0`. Consequently, `do_pci_remove()` (`libxl_pci.c:1881-1885`) gets `pcis == NULL` and fails before calling `pci_remove_qmp_device_del()` (confirmed in earlier lane `EXP-U18` item `U18-04`). Therefore, under stock Qubes OS defaults with a stubdomain, `pci_remove_qmp_query_cb()` is currently unreachable for HVM+stubdom qubes; it is reachable only for HVM qubes running a dom0 QEMU (no stubdom, not Qubes default) or if upstream fixes `U18-04` so HVM+stubdom live detach reaches QMP.

- **Decisive observation for a lab test:**
  During an HVM `libxl_device_pci_remove()` (non-force) where the QMP responder replies `{"return": {}}` to `query-pci`, observe whether `libxl` logs `ERROR_QEMU_API` and aborts before `pci_remove_detached()` (expected) or exits the loop with `rc=0` and immediately invokes `xc_domain_iomem_permission(..., 0)` and `xc_deassign_device()`.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, branch `dev-qubes` HEAD `119f9b8f47`): `tools/libs/light/libxl_pci.c` is byte-identical to `r44` (`2612` lines); `git log -L 1977,2035:tools/libs/light/libxl_pci.c` shows no recent fix (last touched in `ac6a0af387` / `7499b22ba1`).
  - `xsa-history.tsv`: none of XSA-57, XSA-61, XSA-302, XSA-476 cover QMP `query-pci` non-array responses.
  - Tracker grep (`/srv/qubes-lab/tracker`): `third-pass/h09-stubdom-vchan-qdb-result.json` checked `libxl__json_map_get` type guards in `libxl_pci.c:1340-1543` (`pci_add_qmp_query_pci_cb`), not `pci_remove_qmp_query_cb` returning `rc=0` on non-array `response`.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2144-2202` (`for (i = 0; (bus = libxl__json_array_get(response, i)); i++)` at line 2170).

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:pci_remove_qmp_query_cb`: top hit `pci_add_qmp_query_pci_cb` (`libxl_pci.c:1201-1290`) — checked: fails safe with `rc = ERROR_FAIL` ("wasn't found") when loop does 0 iterations.
  - `xenidx.py query --tree r44 "QMP callback iterates JSON array without checking if response is an array and returns success"` plus grep of all `libxl__json_array_get(response, ...)` callers in `tools/libs/light/`:
    - `libxl_domain.c:1823` (`qmp_parse_query_cpus_fast`) and `libxl_domain.c:1852` (`qmp_parse_query_cpus`): **same pattern** — return `0` with an empty CPU bitmap if `response` is not a `JSON_ARRAY` (missing `libxl__json_object_is_array(response)` check).
    - `libxl_dm.c:2824` (`query-command-line-options`) and `libxl_dm.c:3206` (`query-chardev`): iterate `response` without `is_array`, treating non-array as empty option/chardev list (lower impact: options stay false / no serial ptys registered).
    - `libxl_disk.c:861` (`query-fdsets`): fails safe with `ERROR_NOTFOUND` when loop exits without match.

- **Optional features / Qubes defaults:**
  - `device_model_stubdomain`: enabled by default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196-199`, `type="stubdom-linux"`), cannot be changed by guest; ironically prevents reaching QMP in `do_pci_remove` today due to `83aa53f11094` (`U18-04`).
  - Live PCI hot-unplug on HVM: dom0-initiated only (`xl pci-detach` / `virDomainDetachDevice`), cannot be triggered directly by guest.

- **Ratings:**
  - `defect: medium` — clear missing JSON type check (`!libxl__json_object_is_array(response)`) causing a protocol violation to return `rc=0` instead of `ERROR_QEMU_API`.
  - `trigger under Qubes defaults: low` — compromised stubdomain can supply any QMP response, and returning `[]` has the same semantic effect anyway; moreover under Qubes defaults `do_pci_remove()` currently fails at line 1882 before reaching QMP on HVM+stubdom qubes.

---

## LEAD X44-0241-02 | tools/libs/light/libxl_pci.c:2205 | `pci_remove_stubdom_done()` and `pci_remove_done()` silently swallow stubdom and xenstore detach failures and still clear `/libxl/pci/<bdf>/domid`

- **Path from attacker to line:**
  1. Dom0 detaches a PCI device from a PV driver domain or from a PV stubdomain (via `libxl_device_pci_remove` / `libxl_device_pci_destroy` -> `libxl__device_pci_remove_common` -> `device_pci_remove_common_next` -> `do_pci_remove` -> `pci_remove_detached`, OR for HVM-with-stubdom via `pci_remove_detached` lines `2177-2191` spawning `libxl__device_pci_remove_common(stubdomid, ...)` with callback `pci_remove_stubdom_done`).
  2. Inside `pci_remove_done()` (`libxl_pci.c:2208-2219`), line 2216 calls `libxl__device_pci_remove_xenstore(gc, prs->domid, &prs->pci)` and **discards its return value**.
  3. Inside `libxl__device_pci_remove_xenstore()` (`libxl_pci.c:250-286`), when `domtype == LIBXL_DOMAIN_TYPE_PV` (which includes every Qubes Linux stubdomain `sys-net-dm`/`sys-usb-dm` and any PV driver domain), `libxl` writes `XenbusStateClosing`/`XenbusStateReconfiguring` and waits in `libxl__wait_for_backend(gc, be_path, "4")` for `xen-pciback` to reach `XenbusStateConnected` (which requires the untrusted PV guest/stubdom `xen-pcifront` to cooperate and release the device).
  4. If the compromised PV stubdomain or PV driver domain refuses to transition `pcifront` (or holds the backend out of `XenbusStateConnected`), `libxl__wait_for_backend()` times out and `libxl__device_pci_remove_xenstore()` returns `ERROR_FAIL` at line `253` or `284`, leaving `/local/domain/0/backend/pci/<domid>/0` intact and the device still exposed to `xen-pciback` for that domain.
  5. `pci_remove_done()` discards that `ERROR_FAIL` and invokes `device_pci_remove_common_next(egc, prs, 0)`.
  6. Independently, when detaching from an HVM domain with a stubdomain, `pci_remove_stubdom_done()` (`libxl_pci.c:2200-2206`) discards `aodev->rc` from the nested stubdom removal and unconditionally calls `pci_remove_done(egc, prs, 0)`.
  7. `device_pci_remove_common_next()` (`libxl_pci.c:2307`) sees `!rc`, executes `pci_info_xs_remove(gc, pci, "domid")`, and completes the outer `aodev` with `rc = 0`.

- **What the attacker controls and what goes wrong:**
  A compromised PV stubdomain or PV driver domain controls its `xen-pcifront` xenbus state (`/local/domain/<domid>/device/pci/0/state`), preventing dom0 `xen-pciback` from completing the reconfiguration handshake so `libxl__wait_for_backend()` times out and `libxl__device_pci_remove_xenstore()` returns `ERROR_FAIL`.
  ```c
  // tools/libs/light/libxl_pci.c:2200-2219
  static void pci_remove_stubdom_done(libxl__egc *egc,
                                      libxl__ao_device *aodev)
  {
      pci_remove_state *prs = CONTAINER_OF(aodev, *prs, stubdom_aodev);

      pci_remove_done(egc, prs, 0);
  }

  static void pci_remove_done(libxl__egc *egc,
                              pci_remove_state *prs,
                              int rc)
  {
      EGC_GC;

      if (rc) goto out;

      libxl__device_pci_remove_xenstore(gc, prs->domid, &prs->pci);
  out:
      device_pci_remove_common_next(egc, prs, rc);
  }
  ```
  And in `device_pci_remove_common_next()`:
  ```c
  // tools/libs/light/libxl_pci.c:2307
      if (!rc) pci_info_xs_remove(gc, pci, "domid");
  ```
  Consequences:
  - `[shown]` Both `pci_remove_stubdom_done()` (line 2205, dropping `aodev->rc`) and `pci_remove_done()` (line 2216, dropping `libxl__device_pci_remove_xenstore()`'s return value) convert a real PCI detachment failure into `rc = 0`.
  - `[shown]` Because `rc == 0`, `device_pci_remove_common_next()` deletes `/libxl/pci/<bdf>/domid` (line 2307) and returns success to `xl` / `libvirtd`, causing `libxl_device_pci_assignable_list()` (`libxl_pci.c:475`) to report the PCI device as free and assignable.
  - `[shown]` Meanwhile, `libxl__device_pci_remove_xenstore()` exited early at line `253` or `284` before removing the device from `/local/domain/0/backend/pci/<domid>/0` (lines `288-351`), leaving the device still listed and bound in `xen-pciback` for the refusing PV domain / stubdom.
  - `[inferred]` If dom0 subsequently attaches that "assignable" PCI device to a second qube while the first PV domain/stubdom is still alive (not destroyed), `xen-pciback` in dom0 still holds the device attached to the first domain's `pciback` instance (allowing the first domain to retain PCI config-space access via its existing `pciback` shared page/channel, or causing `pciback` double-export / attach failure). Note that Xen IOMMU `xc_deassign_device()` already ran in `pci_remove_detached` (for non-stubdoms), so DMA isolation relies on `xc_deassign_device`, whereas PCI config space access through `xen-pciback` remains tied to the xenstore backend teardown that failed.

- **Preconditions under Qubes defaults:**
  - Dom0 performs live PCI detach (`libxl_device_pci_remove` / `libxl_device_pci_destroy`) on a running PV stubdomain or PV driver domain (rather than full domain destruction, which destroys the domain and closes its `pciback` frontend).
  - Under Qubes OS defaults, `sys-net` and `sys-usb` are HVM with PV Linux stubdomains (`sys-net-dm`, `sys-usb-dm`); `qvm-pci detach` on running HVM qubes is currently broken/refused due to `U18-01`/`U18-04`, whereas PV qubes with PCI passthrough or direct `xl pci-detach` against a stubdomain or PV driver domain hit `pci_remove_done()` directly. On domain destroy (`libxl__destroy_domid` -> `libxl__device_pci_destroy_all`), `libxl__domain_destroy` destroys the stubdom anyway (after `destroy_domid_pci_done`), limiting impact on full shutdown.

- **Decisive observation for a lab test:**
  In a live PV guest or PV stubdomain with a passed-through PCI device, block `xen-pcifront` from responding to xenbus `XenbusStateReconfiguring` (or set frontend state != Connected), invoke `xl pci-detach` (or `libxl_device_pci_remove`), and observe that `libxl__device_pci_remove_xenstore` logs `"pci backend at ... is not ready"` and returns `ERROR_FAIL`, yet `xl pci-detach` exits `0`, `/libxl/pci/<bdf>/domid` is deleted (`xl pci-assignable-list` shows the device as free), and `/local/domain/0/backend/pci/<domid>/0/dev-0` still contains the device while `xen-pciback` keeps the device exported to the refusing domain.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code in `pci_remove_stubdom_done` and `pci_remove_done` (`git log -L 2200,2219:tools/libs/light/libxl_pci.c`).
  - `xsa-history.tsv`: none of XSA-57, XSA-61, XSA-302, XSA-476 fix error propagation in `pci_remove_stubdom_done` or `pci_remove_done`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U67/finding-02` reported `pci_remove_detached` swallowing `xc_deassign_device` errors (`rc = 0` at `libxl_pci.c:2195`), and `EXP-U18` reported `U18-04` (missing HVM backend), but neither reported `pci_remove_stubdom_done()` dropping `aodev->rc` or `pci_remove_done()` dropping `libxl__device_pci_remove_xenstore()`'s return code and clearing `/libxl/pci/<bdf>/domid`.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2357-2376`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:pci_remove_done` and `query "PCI or device remove callback ignores error return code and removes xenstore tracking entry"`:
    - `pci_remove_stubdom_done` (`libxl_pci.c:2200-2206`) — same bug pattern (covered in this lead).
    - `pci_remove_detached` (`libxl_pci.c:2172-2195`) — also drops `xc_deassign_device` / `xc_domain_*_permission` errors (covered in `LEAD X44-0241-03` and `EXP-U67/finding-02`).
    - `device_pci_add_done` (`libxl_pci.c:1778`) — opposite bug: removes `/libxl/pci/<bdf>/domid` even on early error (covered in `LEAD X44-0241-09`).

- **Optional features / Qubes defaults:**
  - Live PCI detach from a running PV driver domain or PV stubdomain: opt-in admin operation (`qvm-pci detach` / `xl pci-detach`), not triggered by the guest itself; PV Linux stubdomains are enabled by default for all HVM qubes in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196`).

- **Ratings:**
  - `defect: high` — clear ignored error returns in both `pci_remove_stubdom_done()` and `pci_remove_done()`, breaking `/libxl/pci/<bdf>/domid` ownership tracking and leaving `xen-pciback` attached to a refusing domain while marking the device assignable.
  - `trigger under Qubes defaults: medium` — a compromised PV stubdomain or PV driver domain directly controls whether `pciback` reaches `XenbusStateConnected` during live PCI detach, though live PCI detach from a running domain requires dom0 admin action and on HVM+stubdom is currently gated by `U18-04`.

---

## LEAD X44-0241-03 | tools/libs/light/libxl_pci.c:2167 | `pci_remove_detached()` resets/deassigns PCI device before detaching it from the stubdomain, swallows `xc_deassign_device()` errors, and leaks `pci_s->name`

- **Path from attacker to line:**
  1. Dom0 detaches or destroys a PCI device belonging to an HVM domain with a stubdomain (`stubdomid != 0`): `libxl_device_pci_remove()` / `libxl_device_pci_destroy()` / `libxl__device_pci_destroy_all()` -> `libxl__device_pci_remove_common()` -> `do_pci_remove()` -> `pci_remove_detached()` (`tools/libs/light/libxl_pci.c:2056-2198`).
  2. When `force == true` (e.g., `libxl_device_pci_destroy` or `libxl__device_pci_destroy_all`) or after `pci_remove_qmp_query_cb` returns `0`, execution passes line `2079` and reaches lines `2164-2196`.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_pci.c:2164-2196
      isstubdom = libxl_is_stubdom(CTX, domid, &domainid);

      /* don't do multiple resets while some functions are still passed through */
      if ((pci->vdevfn & 0x7) == 0) {
          libxl__device_pci_reset(gc, pci->domain, pci->bus, pci->dev, pci->func);
      }

      if (!isstubdom) {
          rc = xc_deassign_device(CTX->xch, domid, pci_encode_bdf(pci));
          if (rc < 0 && (prs->hvm || errno != ENOSYS))
              LOGED(ERROR, domainid, "xc_deassign_device failed");
      }

      stubdomid = libxl_get_stubdom_id(CTX, domid);
      if (stubdomid != 0) {
          libxl_device_pci *pci_s;
          libxl__ao_device *const stubdom_aodev = &prs->stubdom_aodev;

          GCNEW(pci_s);
          libxl_device_pci_init(pci_s);
          libxl_device_pci_copy(CTX, pci_s, pci);
          ...
          libxl__device_pci_remove_common(egc, stubdomid, pci_s,
                                          prs->force, stubdom_aodev);
          return;
      }

      rc = 0;
  ```
  Consequences:
  - `[shown]` **Ordering inversion vs stubdomain:** When `stubdomid != 0`, `libxl__device_pci_reset()` (FLR) and `xc_deassign_device()` execute at lines `2168-2172` *before* `libxl__device_pci_remove_common(stubdomid, ...)` detaches `xen-pciback` and revokes the stubdomain's BAR/IRQ permissions at line `2190`. While `libxl__device_pci_remove_common(stubdomid, ...)` is still pending (or if it fails), the compromised stubdomain still has `pciback` config-space access (including `allow_interrupt_control` from Qubes patch `0617`) and BAR MMIO/IOPORT permissions to the already-reset/quarantined device.
  - `[shown]` **Swallowed `xc_deassign_device()` error (known, `EXP-U67/finding-02`):** Line `2172-2174` logs `xc_deassign_device failed` and line `2195` unconditionally resets `rc = 0`, allowing `libxl__destroy_domid()` to proceed into `xc_domain_destroy()` with the device still assigned.
  - `[shown]` **Heap memory leak of `pci_s->name`:** `libxl_device_pci_copy(CTX, pci_s, pci)` at line `2184` allocates a heap copy of `pci->name` via `strdup()`, while `libxl__device_pci_remove_common()` immediately copies `pci_s` into `prs->pci` (line `2235`). `pci_s` is allocated via `GCNEW(pci_s)` (GC-freed shallow struct), so `libxl_device_pci_dispose(pci_s)` is never called and `pci_s->name` leaks.

- **Preconditions under Qubes defaults:**
  - Reaching the `stubdomid != 0` branch inside `pci_remove_detached()` requires `do_pci_remove()` to succeed on the HVM `domid`, which under stock Qubes OS defaults currently fails earlier at line `1882` because HVM+stubdom qubes have no `/local/domain/0/backend/pci/<hvm-domid>/0` (`U18-04`).
  - For PV driver domains or HVM without stubdomain, `xc_deassign_device()` error swallowing at lines `2172-2195` is reached on every detach/destroy if `xc_deassign_device()` fails (already studied in `EXP-U67/finding-02`).

- **Decisive observation for a lab test:**
  Trace call order during HVM+stubdom PCI removal (or `pci_remove_detached` with `stubdomid != 0`) and observe `do_flr` and `XEN_DOMCTL_deassign_device` executing before `stubdomid` BAR/IRQ revocation and `pciback` removal, and observe under ASan/LSan that `pci_s->name` is leaked when `pci->name != NULL`.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code at lines `2164-2196`.
  - `xsa-history.tsv`: XSA-302 (`319f9a0ba94c`) added quarantine; XSA-476 (`421432b82218`) fixed 64-bit BAR truncation in `pci_remove_detached()` lines `2062`/`2093`. Neither changed lines `2164-2196`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `xc_deassign_device()` error swallowing at line `2172-2195` is **partially duplicate** of `EXP-U67/finding-02/report.md:10,74` (r43 line `2328-2352`); the stubdom FLR/deassign ordering inversion and `pci_s->name` leak are new.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2321-2354`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:pci_remove_detached`: checked `pci_add_dm_done` (`libxl_pci.c:1310-1465`) — on attach, `libxl__device_pci_add` attaches to stubdom first (line `1655`, `do_pci_add(stubdomid)`) and only attaches to guest after `device_pci_add_stubdom_ready`, which is the right order on add, whereas `pci_remove_detached` fails to invert that order on remove.
  - `xenidx.py query --tree r44 "PCI or device remove callback ignores error return code and removes xenstore tracking entry"`: also surfaced `pci_remove_done` and `pci_remove_stubdom_done` (covered in `LEAD X44-0241-02`).

- **Optional features / Qubes defaults:**
  - `device_model_stubdomain`: enabled by default in Qubes OS (`xen.xml:196-199`); currently `do_pci_remove` fails before reaching `pci_remove_detached` on HVM+stubdom due to `U18-04`, while `libxl__domain_destroy` destroys the stubdom and HVM domain in parallel (`libxl_domain.c:1144-1158`), causing a similar stubdom/guest race during shutdown.

- **Ratings:**
  - `defect: medium` — clear teardown ordering inversion against stubdom, swallowed `xc_deassign_device` error (already noted in `EXP-U67`), and definite heap leak of `pci_s->name`.
  - `trigger under Qubes defaults: low` — `stubdomid != 0` branch inside `pci_remove_detached` is currently masked by `U18-04` on stock Qubes HVM+stubdom qubes, and `xc_deassign_device` failure requires an error condition.

---

## LEAD X44-0241-04 | tools/libs/light/libxl_pci.c:2528 | Qubes patch 1017 `libxl__grant_igd_opregion_permission()` checks unsigned `fread()` for `< 0`, passing uninitialized stack data or unvalidated ASLS `0xfc` to `xc_domain_iomem_permission()`

- **Path from attacker to line:**
  1. Dom0 creates an HVM domain with Intel IGD (`0000:00:02.0`) passed through: `domcreate_launch_dm()` (`tools/libs/light/libxl_create.c:1885`) -> `libxl__grant_vga_iomem_permission()` (`libxl_pci.c:2556-2588`) -> `libxl__grant_igd_opregion_permission()` (`libxl_pci.c:2508-2554`).
  2. Note that Qubes patch `0603-libxl-automatically-enable-gfx_passthru-if-IGD-is-as.patch` automatically enables `gfx_passthru` whenever an Intel IGD (`0x8086`, VGA/Display class, `func == 0`) is assigned to a qube.
  3. At line `2515-2528`, `libxl__grant_igd_opregion_permission()` opens `/sys/bus/pci/devices/0000:00:02.0/config`, seeks to offset `0xfc` (Intel ASLS / OpRegion base address register), and calls `ret = fread((void*)&igd_host_opregion, 4, 1, f);`.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_pci.c:2511-2548 (Qubes patch 1017)
      uint32_t igd_host_opregion;
      int ret = 0;
      uint32_t stubdom_domid = libxl_get_stubdom_id(CTX, domid);
      ...
      ret = fseek(f, 0xfc, SEEK_SET);
      if (ret < 0) {
          LOGED(ERROR, domid, "Unable to lseek in PCI config space");
          goto out;
      }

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
  Consequences:
  - `[shown]` **Dead error check + uninitialized stack MFN:** `fread()` returns `size_t` (`0` on short read/EOF/error, `1` on success), never a negative value. Checking `if (ret < 0)` at line `2529` is dead code: on a short read or read error (e.g., device in D3cold or truncated sysfs config space), `igd_host_opregion` remains uninitialized stack memory and `(igd_host_opregion >> XC_PAGE_SHIFT)` is granted as a 3-page IOMEM range to both `stubdom_domid` and `domid`.
  - `[shown]` **Unvalidated `0xfc` register value (ASLS):** Even when `fread()` succeeds, `igd_host_opregion` is never validated against `0` (grants MFNs `0..2`, low physical address space / IVT / BIOS data area), `~0U` (device powered down / inaccessible), or host memory bounds. Furthermore, if the IGD was previously passed through to an untrusted domain with `permissive=1` (or if a guest/stubdom was able to write PCI config register `0xfc` and FLR did not restore ASLS), the previous domain could steer `igd_host_opregion` to arbitrary non-RAM physical MMIO MFNs (e.g., other host MMIO registers) that dom0 has in its `iomem_caps`, granting the next guest and stubdomain `iomem_permit_access` to those 3 pages. (Note: Xen's `XEN_DOMCTL_iomem_permission` at `xen/common/domctl.c:415` requires `iomem_access_permitted(dom0, ...)`, which excludes host RAM MFNs on x86, but includes host MMIO / ACPI / reserved regions that dom0 is permitted to access.)
  - `[shown]` **Unchecked `stubdom_domid == 0`:** Line `2534` calls `xc_domain_iomem_permission(CTX->xch, stubdom_domid, ...)` without checking `if (stubdom_domid)` (same bug as `libxl__grant_legacy_vga_permissions`, `LEAD X44-0241-07`).

- **Preconditions under Qubes defaults:**
  - Opt-in configuration: Intel IGD (`0000:00:02.0`) passthrough to an HVM qube (not enabled by default on Qubes OS, where dom0 owns the GPU). Once IGD is assigned to a qube, Qubes patch `0603` automatically enables `gfx_passthru`, reaching this function on every start of that qube.
  - Attacker control over `0xfc` requires a prior untrusted IGD-owning domain with write access to config register `0xfc` (e.g. `permissive=1`) whose write persists across FLR to a subsequent domain start, OR a failing/D3cold sysfs config read triggering the uninitialized-stack path.

- **Decisive observation for a lab test:**
  On a system (or harness) where `/sys/bus/pci/devices/0000:00:02.0/config` is shorter than `0x100` bytes (so `fread` returns `0`), or where register `0xfc` contains `0x00000000` or a non-OpRegion MMIO address, observe `libxl__grant_igd_opregion_permission()` returning `0` and issuing `xc_domain_iomem_permission()` with the uninitialized stack value or PFN `0` / chosen MMIO PFN instead of failing.

- **Duplicate search:**
  - **KNOWN DUPLICATE in tracker:** Already recorded in `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:135`, `/srv/qubes-lab/tracker/patches/qubes-vmm-xen-r4.3.patch:1745` (`A01.6`), and `verification/adversarial-review/second-pass/k7-gemini.md:78` / `k9-fable.md:30,106`.
  - **Still unfixed in `r44` and newest upstream `dev-qubes`:** `/srv/qubes-lab/repos/xen` (`dev-qubes` commit `aa8e4d17ad`) and `/srv/qubes-lab/repos/qubes-vmm-xen/1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` still contain the exact unfixed `ret = fread(...); if (ret < 0)` code.
  - `xsa-history.tsv`: not covered by any XSA (Qubes-specific patch `1017`).

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2665-2711`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:libxl__grant_igd_opregion_permission`:
    - `libxl__grant_legacy_vga_permissions` (`libxl_pci.c:2444-2506`): shares the missing `stubdom_domid != 0` check (covered in `LEAD X44-0241-07`).
    - `libxl__grant_vga_iomem_permission` (`libxl_pci.c:2556-2588`): checks `pci->bus == 0 && pci->dev == 2 && pci->func == 0` without checking `pci->domain == 0`, while `libxl__grant_igd_opregion_permission` hardcodes domain `0` (`0000:00:02.0`).
  - `xenidx.py query --tree r44 "fread return value checked for negative instead of expected count leaving variable uninitialized"`: checked top hits in `libxl_utils.c` (`libxl_read_exactly`, `libxl_read_file_contents`) and `tools/xenstored/posix.c` (`readfd`) — all use POSIX `read()` (signed `ssize_t`) or proper `fread()` checks; no other `fread() < 0` in `libxl_pci.c`.

- **Optional features / Qubes defaults:**
  - Intel IGD passthrough (`0000:00:02.0`): opt-in (dom0 owns GPU by default in Qubes OS); `gfx_passthru` is auto-enabled by Qubes patch `0603` when IGD is assigned; guest cannot enable IGD passthrough itself.

- **Ratings:**
  - `defect: high` — textbook `fread()` unsigned-vs-signed bug leaving an uninitialized stack value passed to a privileged hypercall, plus missing `0` / `~0U` / `stubdom_domid` validation (already confirmed in tracker `A01.6`).
  - `trigger under Qubes defaults: low` — requires non-default Intel IGD passthrough plus either a failing sysfs config read or prior permissive write to config register `0xfc`.

---

## LEAD X44-0241-05 | tools/libs/light/libxl_pci.c:2240 | Dom0-only crash: early `name2bdf()` failure in `libxl__device_pci_remove_common()` disposes uninitialized `prs->qmp` and `prs->xswait`

- **Path from attacker to line:**
  1. Dom0 toolstack calls `libxl_device_pci_remove()` (`libxl_pci.c:2314`) or `libxl_device_pci_destroy()` (`libxl_pci.c:2331`) with a `libxl_device_pci` whose `pci->name` is set to a name not found under `/libxl/pci/*/name` (e.g., `xl pci-detach <dom> <unknown-name>`).
  2. `libxl__device_pci_remove_common()` (`libxl_pci.c:2221-2269`) allocates zeroed `prs` via `GCNEW(prs)` (line `2231`), calls `name2bdf(gc, pci)` (line `2240`), gets `rc = ERROR_NOTFOUND`, and jumps to `out:` (line `2241`) **before** `libxl__xswait_init(&prs->xswait)` (line `2245`) and `libxl__ev_qmp_init(&prs->qmp)` (line `2246`).
  3. `out:` invokes `device_pci_remove_common_next(egc, prs, rc)` (`libxl_pci.c:2268`), which jumps to `out:` (line `2283`) and executes `libxl__ev_qmp_dispose(gc, &prs->qmp)` (line `2302`) and `libxl__xswait_stop(gc, &prs->xswait)` (line `2303`).

- **What the attacker controls and what goes wrong:**
  Dom0-only input (untrusted guests cannot supply `pci->name`).
  ```c
  // tools/libs/light/libxl_pci.c:2231-2252
      GCNEW(prs);
      prs->aodev = aodev;
      prs->domid = domid;

      libxl_device_pci_copy(CTX, &prs->pci, pci);
      pci = &prs->pci;

      /* If the device is named then we need to look up the BDF */
      if (pci->name) {
          rc = name2bdf(gc, pci);
          if (rc) goto out;
      }

      prs->force = force;
      libxl__xswait_init(&prs->xswait);
      libxl__ev_qmp_init(&prs->qmp);
  ```
  Consequences:
  - `[shown]` Because `GCNEW(prs)` zero-initializes `prs`, `prs->qmp.efd.fd == 0` (not `-1`), `prs->qmp.lock.ao == NULL`, `prs->qmp.lock.child.pid == 0`, and `prs->xswait.watch_ev.slotnum == 0` (not `-1`).
  - `[shown]` `libxl__ev_qmp_dispose()` calls `libxl__ev_fd_deregister(&prs->qmp.efd)` where `libxl__ev_fd_isregistered` checks `efd->fd >= 0` (`libxl_internal.h:1172`), which is TRUE for `0`, causing `XEN_LIST_REMOVE(ev, entry)` (`libxl_event.c:412`) on a NULL `le_prev` pointer (immediate NULL pointer dereference crash) and dereferencing `ev->nexus == NULL` at line `411`.
  - `[shown]` Even if `efd` were skipped, `libxl__ev_slowlock_dispose()` calls `libxl__ev_child_kill_deregister(lock->ao, ...)` with `lock->ao == NULL` and `libxl__xswait_stop()` calls `libxl__ev_xswatch_deregister()` where `w->slotnum == 0 >= 0` (`libxl_event.c:846`), calling `xs_unwatch(..., w->path=NULL, ...)` and corrupting `CTX->watch_slots[0]`.

- **Preconditions under Qubes defaults:**
  - Dom0-only: requires dom0 toolstack caller (`xl` or `libvirtd`) to pass a `libxl_device_pci` with a non-existent `pci->name`. Not triggerable by an untrusted guest, stubdom, or driver domain.

- **Decisive observation for a lab test:**
  Run `xl pci-detach <domid> nonexistent_pci_name` (or call `libxl_device_pci_remove` with `pci.name = "nonexistent"`) and observe a `SIGSEGV` in `libxl__ev_fd_deregister` called via `libxl__ev_qmp_dispose` <- `device_pci_remove_common_next`.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code; introduced by `9cd5bbf536` ("libxl / libxlu: support 'xl pci-attach/detach' by name").
  - `xsa-history.tsv`: not covered by any XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `libxl__device_pci_remove_common` + `name2bdf`.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2396-2409`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:libxl__device_pci_remove_common` and `query "error path jumps to cleanup disposing uninitialized ev_qmp or xswait state"`:
    - Checked `libxl__device_pci_add` (`libxl_pci.c:1604-1607`): calls `device_pci_add_done`, which does not dispose `qmp` or `xswait` (`do_pci_add` initializes them before any `goto out`), so it does not have this crash.
    - Checked `do_pci_add` (`libxl_pci.c:1072-1079`): initializes `xswait`, `qmp`, `timeout`, `timeout_retries` at function entry before any `goto out`.

- **Optional features / Qubes defaults:**
  - Named PCI devices (`xl pci-assignable-add ... <name>` / `pci->name`): not used by Qubes OS defaults (`qubes-core-admin` uses BDFs).

- **Ratings:**
  - `defect: high` — guaranteed NULL pointer dereference crash on an obvious error path.
  - `trigger under Qubes defaults: low` — dom0-only bug (not in guest threat model), and Qubes does not use named PCI devices.

---

## LEAD X44-0241-06 | tools/libs/light/libxl_pci.c:1506 | Dom0-only FD leak and thread-safety bug in Qubes patch 1014 `libxl__is_insecure_pv_passthrough_enabled()`

- **Path from attacker to line:**
  1. Dom0 creates a PV domain with PCI devices on a host without an IOMMU (`!physinfo.cap_hvm_directio`): `libxl__domain_config_setdefault()` (`tools/libs/light/libxl_create.c:1224`) -> `libxl__is_insecure_pv_passthrough_enabled()` (`libxl_pci.c:1504-1537`), or `pci_add_dm_done()` (`libxl_pci.c:1450`) when `xc_assign_device()` returns `EOPNOTSUPP` on a PV domain.

- **What the attacker controls and what goes wrong:**
  Dom0-only input (`/proc/cmdline`).
  ```c
  // tools/libs/light/libxl_pci.c:1504-1537 (Qubes patch 1014)
  bool libxl__is_insecure_pv_passthrough_enabled(libxl__gc *gc)
  {
      FILE *f = fopen("/proc/cmdline", "r");
      char cmdline[4096], *tok;
      size_t read_s;
      static int is_enabled = -1;

      if (is_enabled != -1)
          return is_enabled;
  ```
  Consequences:
  - `[shown]` `fopen("/proc/cmdline", "r")` executes at line `1506` *before* the cached check `if (is_enabled != -1) return is_enabled;` at lines `1511-1512`. Every call after the first opens `/proc/cmdline` and immediately returns without calling `fclose(f)`, leaking one `FILE *` and one file descriptor per call in long-lived `libvirtd`.
  - `[shown]` `strtok(cmdline, " \n")` at lines `1527`/`1533` uses global static state and is not thread-safe inside multi-threaded `libvirtd`; `static int is_enabled` is also unsynchronized.

- **Preconditions under Qubes defaults:**
  - Dom0-only, and only reached on hosts without IOMMU (`!iommu_enabled`) when creating/attaching PCI devices to a PV domain. Not triggerable by an untrusted guest under Qubes defaults.

- **Decisive observation for a lab test:**
  Call `libxl__is_insecure_pv_passthrough_enabled()` twice in the same process (e.g., starting two PV domains with PCI passthrough on a no-IOMMU host) and observe `/proc/<pid>/fd` accumulating leaked open file descriptors to `/proc/cmdline`.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code in commit `db8ca86519` (Qubes patch `1014`).
  - `xsa-history.tsv`: not covered by any XSA (Qubes-only patch).
  - Tracker grep (`/srv/qubes-lab/tracker`): `LHF-SWEEP-C-20261217/triage.tsv:75-76` noted `strtok` at lines `1527`/`1533` as not guest-reachable, but did **not** note the `fopen()` FD leak before the cached early return at lines `1506-1512`.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:1599-1632`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:libxl__is_insecure_pv_passthrough_enabled` and `query "fopen before cached static early return leaks file descriptor"`: no other matches with the same `fopen`-before-early-return bug in `libxl_pci.c` or top hits.

- **Optional features / Qubes defaults:**
  - PV domain with PCI passthrough on hardware lacking IOMMU (`qubes.enable_insecure_pv_passthrough` kernel cmdline): non-default opt-in configuration, dom0-only.

- **Ratings:**
  - `defect: high` — unambiguous FD leak on every cached call plus non-thread-safe `strtok()` in library code (`libxenlight.so`).
  - `trigger under Qubes defaults: low` — dom0-only bug (not security-relevant under threat model) and requires PV PCI passthrough without IOMMU.

---

## LEAD X44-0241-07 | tools/libs/light/libxl_pci.c:2455 | Dom0-only bug in Qubes patch 1017 `libxl__grant_legacy_vga_permissions()`: missing `stubdom_domid != 0` guard targets domain 0 and misprints iomem log range

- **Path from attacker to line:**
  1. Dom0 creates an HVM domain with `gfx_passthru=1` and a VGA/Display PCI device, with `device_model_stubdomain=false` (so `libxl_get_stubdom_id(CTX, domid)` returns `0`), or when `libxl__spawn_stub_dm()` failed before writing `device-model-domid`: `domcreate_launch_dm()` (`libxl_create.c:1885`) -> `libxl__grant_vga_iomem_permission()` (`libxl_pci.c:2581`) -> `libxl__grant_legacy_vga_permissions()` (`libxl_pci.c:2444-2506`).

- **What the attacker controls and what goes wrong:**
  Dom0-only domain creation configuration.
  ```c
  // tools/libs/light/libxl_pci.c:2450-2486 (Qubes patch 1017)
      uint32_t stubdom_domid = libxl_get_stubdom_id(CTX, domid);
      ...
      ret = xc_domain_iomem_permission(CTX->xch, stubdom_domid,
                                       vga_iomem_start, vga_iomem_npages, 1);
      ...
      // VGA ROM
      ret = xc_domain_memory_mapping(CTX->xch, stubdom_domid, vga_vbios_start, vga_vbios_start, vga_vbios_npages, DPCI_ADD_MAPPING);
  ```
  Consequences:
  - `[shown]` When `stubdom_domid == 0`, lines `2455`, `2476`, and `2484` call `xc_domain_iomem_permission`, `xc_domain_memory_mapping`, and `xc_domain_ioport_permission` with domain ID `0` (dom0). `XEN_DOMCTL_memory_mapping` checks `!paging_mode_translate(d)` (`xen/common/domctl.c:442`), causing `xc_domain_memory_mapping(dom0)` to fail with `-EINVAL` on PV dom0 and breaking non-stubdom `gfx_passthru` domain creation (while leaving the preceding `xc_domain_iomem_permission` grants for `domid` unrolled-back).
  - `[shown]` At lines `2462` and `2471`, `vga_iomem_start` (`0xa0000 >> XC_PAGE_SHIFT` = `0xa0`, in pages) is added to `vga_iomem_npages << XC_PAGE_SHIFT` (`0x20000`, in bytes), logging a bogus address range (`a0-2009f`).

- **Preconditions under Qubes defaults:**
  - Dom0-only; requires opt-in `gfx_passthru` on an HVM domain without a stubdomain (Qubes defaults enable stubdomains for HVM and do not enable `gfx_passthru`). Not triggerable by an untrusted guest.

- **Decisive observation for a lab test:**
  Start an HVM domain with `gfx_passthru=1`, a VGA PCI device, and `device_model_stubdomain=0` and observe `"failed to map VBIOS to stubdom0"` failing domain creation.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code in commit `aa8e4d17ad` (Qubes patch `1017`).
  - `xsa-history.tsv`: not covered by any XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no previous report for `libxl__grant_legacy_vga_permissions` missing `stubdom_domid != 0` guard.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2601-2663`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:libxl__grant_igd_opregion_permission` and `query "libxl_get_stubdom_id return value zero passed to xc_domain_iomem_permission or xc_domain_memory_mapping"`:
    - `libxl__grant_igd_opregion_permission` (`libxl_pci.c:2513,2534`) has the exact same missing `if (stubdom_domid)` guard (noted under `LEAD X44-0241-04`).
    - All other callers of `libxl_get_stubdom_id()` in `libxl_pci.c` (`1167`, `1457`, `1627-1628`, `1652`, `2177-2178`) properly check `!= 0`.

- **Optional features / Qubes defaults:**
  - `gfx_passthru` + `device_model_stubdomain=false`: both non-default in Qubes OS (`xen.xml` uses stubdom by default and does not pass through VGA/IGD by default).

- **Ratings:**
  - `defect: medium` — breaks non-stubdom `gfx_passthru` by issuing domctls against `domid=0` and mixes page/byte units in error logs.
  - `trigger under Qubes defaults: low` — dom0-only and requires non-default configuration.

---

## LEAD X44-0241-08 | tools/libs/light/libxl_pci.c:2358 | Dom0-only crash: `libxl__device_pci_from_xs_be()` lacks NULL checks on `dev-%d` read and `strtok_r()` option parsing

- **Path from attacker to line:**
  1. Dom0 lists a domain's PCI devices (`libxl_device_pci_list` -> `libxl__device_list` at `libxl_device.c:2158` -> `libxl__device_pci_from_xs_be` at `libxl_pci.c:2347-2394`).
  2. Reads `/local/domain/0/backend/pci/<domid>/0/dev-%d` and `/local/domain/0/backend/pci/<domid>/0/opts-%d`.

- **What the attacker controls and what goes wrong:**
  Dom0-only xenstore nodes (`/local/domain/0/backend/pci/<domid>/0` is created with `be_perms[0] = {0, NONE}`, `be_perms[1] = {domid, READ}` at `libxl_pci.c:111-114`, so guests have read-only access and cannot write these nodes).
  ```c
  // tools/libs/light/libxl_pci.c:2357-2391
      s = libxl__xs_read(gc, XBT_NULL, GCSPRINTF("%s/dev-%d", be_path, nr));
      sscanf(s, PCI_BDF, &domain, &bus, &dev, &func);
      ...
      s = libxl__xs_read(gc, XBT_NULL, GCSPRINTF("%s/opts-%d", be_path, nr));
      if (s) {
          char *saveptr;
          char *p = strtok_r(s, ",=", &saveptr);
          do {
              while (*p == ' ')
                  p++;
              if (!strcmp(p, "msitranslate")) {
                  p = strtok_r(NULL, ",=", &saveptr);
                  pci->msitranslate = atoi(p);
              ...
              } else if (!strcmp(p, "rdm_policy")) {
                  p = strtok_r(NULL, ",=", &saveptr);
                  libxl_rdm_reserve_policy_from_string(p, &pci->rdm_policy);
              }
          } while ((p = strtok_r(NULL, ",=", &saveptr)) != NULL);
      }
  ```
  Consequences:
  - `[shown]` If `dev-%d` is missing (e.g., concurrent removal race between `libxl__device_pci_get_num()` at `libxl_device.c:2136` and `libxl__device_pci_from_xs_be()` at `libxl_device.c:2158` — since `libxl__device_list()` runs without a xenstore transaction or lock), `s` is `NULL` and `sscanf(NULL, ...)` segfaults `libxl` / `libvirtd`.
  - `[shown]` If `opts-%d` is empty (`""`) or contains only `,`/`=` delimiters, the first `strtok_r()` returns `NULL` and `while (*p == ' ')` at line `2375` segfaults immediately. If an option key (`msitranslate`, `power_mgmt`, `permissive`, `rdm_policy`) lacks a following value token, the inner `strtok_r()` returns `NULL`, crashing `atoi(NULL)` or `libxl_rdm_reserve_policy_from_string(NULL, ...)`.

- **Preconditions under Qubes defaults:**
  - Dom0-only: guests cannot write `/local/domain/0/backend/pci/<domid>/0`. Can be hit in dom0 if a concurrent PCI detach decrements `num_devs` and removes `dev-(num-1)` between `libxl__device_pci_get_num()` and `libxl__device_pci_from_xs_be()`, or if `opts-%d` is empty/malformed.

- **Decisive observation for a lab test:**
  Write `num_devs=1` with missing `dev-0` (or `opts-0=""` / `opts-0="permissive"`) in dom0 xenstore and call `xl pci-list <domid>` to observe `SIGSEGV` in `libxl__device_pci_from_xs_be`.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code at lines `2357-2391`.
  - `xsa-history.tsv`: not covered by any XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): `LHF-SWEEP-C-20261217/triage.tsv:116-118,432` triaged `atoi`/`sscanf` as not guest-reachable, without calling out the missing `NULL` checks and transactionless race with `num_devs`.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:2504-2551`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:libxl__device_pci_from_xs_be`:
    - `libxl__device_pci_remove_xenstore` (`libxl_pci.c:259-260`, outside this chunk): same unchecked `xsdev = libxl__xs_read(...); sscanf(xsdev, ...)` and unchecked `tmp` passed to `strlen(tmp)` at lines `300-309`.
  - `xenidx.py query --tree r44 "strtok_r or xs_read return value dereferenced without NULL check"`: no additional hits in chunk `X44-0241`.

- **Optional features / Qubes defaults:**
  - Standard PCI backend listing (`libxl_device_pci_list`); dom0-only race / malformed backend node.

- **Ratings:**
  - `defect: medium` — definite NULL dereference on concurrent `libxl_device_pci_list` vs detach race or empty `opts-%d`.
  - `trigger under Qubes defaults: low` — dom0-only; not attacker-triggerable from an untrusted qube or stubdomain.

---

## LEAD X44-0241-09 | tools/libs/light/libxl_pci.c:1778 | Dom0-only state corruption (incomplete XSA-61 error path): `device_pci_add_done()` deletes `/libxl/pci/<bdf>/domid` even when `libxl__device_pci_add()` failed before acquiring the device

- **Path from attacker to line:**
  1. PCI device `BDF` is currently assigned to Domain A (`/libxl/pci/<bdf>/domid` = `A`).
  2. Dom0 attempts to attach the same `BDF` to Domain B via `libxl_device_pci_add()` -> `libxl__device_pci_add()` (`libxl_pci.c:1586-1664`).
  3. At line `1613` (`xc_test_assign_device`, the XSA-61 check) or at line `1640` (`!libxl_pci_assignable(ctx, pci)`, which returned `false` precisely because `/libxl/pci/<bdf>/domid` is already set for Domain A at `libxl_pci.c:475`), `libxl__device_pci_add()` jumps to `out:` (`libxl_pci.c:1662-1663`) **before** writing `/libxl/pci/<bdf>/domid` at line `1647`.
  4. `device_pci_add_done()` (`libxl_pci.c:1755-1783`) sees `rc != 0` and unconditionally executes `pci_info_xs_remove(gc, pci, "domid")` at line `1778`.

- **What the attacker controls and what goes wrong:**
  Dom0-only trigger (requires dom0 to attempt attaching an already-assigned PCI device to a second domain).
  ```c
  // tools/libs/light/libxl_pci.c:1612-1648
      if (libxl__domain_type(gc, domid) == LIBXL_DOMAIN_TYPE_HVM) {
          rc = xc_test_assign_device(ctx->xch, domid, pci_encode_bdf(pci));
          if (rc) {
              ...
              goto out;
          }
      }
      ...
      if (!libxl_pci_assignable(ctx, pci)) {
          LOGD(ERROR, domid, "PCI device %x:%x:%x.%x is not assignable",
               pci->domain, pci->bus, pci->dev, pci->func);
          rc = ERROR_FAIL;
          goto out;
      }

      rc = pci_info_xs_write(gc, pci, "domid", GCSPRINTF("%u", domid));
  ```
  ```c
  // tools/libs/light/libxl_pci.c:1764-1779
      if (rc) {
          ...
          pci_info_xs_remove(gc, pci, "domid");
      }
  ```
  Consequences:
  - `[shown]` A failed duplicate attach attempt to Domain B deletes Domain A's `/libxl/pci/<bdf>/domid` xenstore node.
  - `[shown]` Immediately afterward, `libxl_device_pci_assignable_list()` (`libxl_pci.c:475`) reports `BDF` as assignable again!
  - `[shown]` If Domain B is a **PV domain** (for which `libxl__device_pci_add()` skips `xc_test_assign_device()` at line `1612`, and if `qubes.enable_insecure_pv_passthrough` is enabled or `xc_assign_device` returns `ENOSYS`, or for a **stubdomain** where `!isstubdom` skips `xc_assign_device` at line `1439`), a second attach attempt now passes `libxl_pci_assignable()` (line `1640`), runs `libxl__device_pci_reset()` (FLR on Domain A's live device at line `1650`), and attaches Domain A's live PCI device to Domain B's stubdomain/PV backend! Even for HVM with IOMMU (where `xc_test_assign_device` still blocks the HVM assignment), when starting an HVM qube with a stubdomain, Qubes patch `0606` (`libxl_dm.c:2251`) attaches `pcidevs` to the **PV stubdomain first** (`libxl__add_pcis(dm_domid)`), which is PV (`libxl__domain_type == PV`, skipping `xc_test_assign_device`) and `isstubdom == true` (skipping `xc_assign_device`), so a second start attempt after a failed first attempt can pass `libxl_pci_assignable()`, execute FLR on Domain A's active PCI device, and expose it to Domain B's stubdomain via `xen-pciback` before HVM `xc_test_assign_device` finally fails!

- **Preconditions under Qubes defaults:**
  - Dom0 must attempt to attach or start a domain with a PCI device that is already assigned to another running domain (normally prevented by `qubesd`/libvirt hostdev tracking, so dom0-only unless `xl` is used directly or libvirt tracking is bypassed).
  - Not triggerable directly by an untrusted guest without dom0 attempting a duplicate attach.

- **Decisive observation for a lab test:**
  With PCI device `BDF` assigned to running Domain A (so `/libxl/pci/<bdf>/domid` is set to `A` and `xl pci-assignable-list` omits `BDF`), run `xl pci-attach <Domain B> <BDF>` (which fails with "already assigned" / "not assignable"), then check `xenstore-read /libxl/pci/<bdf>/domid` and `xl pci-assignable-list`: the `domid` node has been deleted and `BDF` is now erroneously listed as assignable.

- **Duplicate search:**
  - Newest upstream tree (`dev-qubes` HEAD `119f9b8f47`): identical code at lines `1613`, `1640`, `1778`.
  - `xsa-history.tsv`: XSA-61 (`826eb17271d3`) added `xc_test_assign_device()` at line `1613`, and the later refactor introducing `device_pci_add_done()` unconditionally removes `"domid"` on any `rc != 0`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no previous report for `device_pci_add_done` clearing another domain's `/libxl/pci/<bdf>/domid`.

- **Comparison with `r43`:**
  Identical code exists in `r43` at `tools/libs/light/libxl_pci.c:1707`, `1735`, `1873`.

- **Variants (`xenidx.py similar` and `query`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:device_pci_add_done`: checked `add_pcis_done` (no xenstore remove), `pci_remove_done` (covered in `LEAD X44-0241-02`).
  - `xenidx.py query --tree r44 "error handler removes xenstore ownership node even when caller did not write it"`: no other `pci_info_xs_remove` calls on error paths in `libxl_pci.c`.

- **Optional features / Qubes defaults:**
  - Qubes patch `0606` (`libxl_dm.c:2251`, enabled by default in Qubes OS) amplifies the impact of a cleared `/libxl/pci/<bdf>/domid` because stubdomain PCI attachment happens before HVM `xc_test_assign_device`, allowing FLR and stubdom `pciback` binding of an already-assigned device on a second start attempt. However, triggering the first failed `libxl` attach requires bypassing `qubesd`/libvirt hostdev exclusivity checks in dom0.

- **Ratings:**
  - `defect: high` — clear ownership-tracking corruption on every failed duplicate `libxl__device_pci_add()`, directly undermining the `/libxl/pci/<bdf>/domid` exclusion check and enabling FLR + stubdom `pciback` hijack of an active device on retry.
  - `trigger under Qubes defaults: low` — dom0 toolstack only; guests cannot trigger a duplicate PCI attach, and Qubes `libvirtd`/`qubesd` normally tracks PCI ownership above `libxl`.
