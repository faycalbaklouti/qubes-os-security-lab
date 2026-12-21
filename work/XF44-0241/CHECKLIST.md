# Bug-Class Checklist — Chunk X44-0241

Chunk: `X44-0241` | tree `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue) | class `G` | `tools/libs/light/libxl_pci.c:1466-2612` (35 functions, 1,147 lines).

## Scope / Reachability Verification (`scope.tsv`)

`scope.tsv` describes `tools/libs/light/libxl_pci.c` as:
> libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies.

Checking every external input across lines 1466-2612 shows that in this half of `libxl_pci.c`:
1. **QMP JSON replies from a stub domain QEMU** (`pci_remove_qmp_device_del_cb`, `pci_remove_qmp_query_cb`) are directly attacker-controlled by a compromised stub domain (e.g., `sys-net-dm` or `sys-usb-dm`). Note that because Qubes attaches PCI devices to the stubdom's xenstore backend rather than the target HVM domain (`libxl_pci.c:1457`, upstream commit `83aa53f11094`), `do_pci_remove()` currently fails before QMP on standard HVM-with-stubdom qubes unless `backend/pci/<hvm-domid>/0` exists (which occurs for HVM without stubdom or if `83aa53f11094` / U18-04 is resolved).
2. **Stubdomain and PV driver-domain `pcifront` xenbus state transitions** indirectly influence dom0 `pciback` state watched in `device_pci_add_stubdom_wait()` (bounded by `LIBXL_DEVICE_MODEL_START_TIMEOUT`) and in `libxl__device_pci_remove_xenstore()` called from `pci_remove_done()` (where the return value is discarded).
3. **Xenstore paths read directly in lines 1466-2612** are ALL dom0-owned:
   - `/local/domain/0/backend/pci/<domid>/0/{num_devs,dev-*,vdevfn-*,name-*,opts-*}` (permissions set at `libxl_pci.c:111-114`: dom0 RW, guest `XS_PERM_READ` only);
   - `/local/domain/<domid>/image/device-model-domid` (under dom0-owned `/local/domain/<domid>` where guest has `XS_PERM_READ`, `libxl_create.c:859-871`);
   - `/libxl/pci/<bdf>/{domid,name}` (under dom0-only `/libxl`, `noperm` at `libxl_create.c:856-879`).
   - Unlike the first half of `libxl_pci.c` or other device types, this chunk does **not** directly read any guest-writable `/local/domain/<id>/` xenstore nodes or `device-model/<id>/` xenstore nodes (`device-model/<id>/state` qemu-trad paths were removed in r44; `prs->xswait` is now unused dead state).
4. **PCI device config space read in dom0** (`libxl__grant_igd_opregion_permission()` reading `/sys/bus/pci/devices/0000:00:02.0/config` offset `0xfc`) is only reached when `gfx_passthru` is enabled with an IGD device (`00:02.0`), which Qubes patch `0603` auto-enables if IGD is assigned to a qube (non-default configuration, opt-in GPU passthrough).

---

## Per-Class Review

### (a) Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked all integer arithmetic, format strings, bit shifts, and loop bounds across lines 1466-2612:
  - `libxl__device_pci_reset` (1467-1502): `unsigned int domain, bus, dev, func` from dom0 struct formatted with `PCI_BDF`.
  - `libxl__is_insecure_pv_passthrough_enabled` (1504-1537): `fread(cmdline, 1, sizeof(cmdline) - 1, f)` bounds `cmdline[read_s] = 0` properly (reads dom0 `/proc/cmdline`).
  - `device_pci_add_stubdom_done` (1730-1734) and `libxl__device_pci_remove_common` (2262) / `device_pci_remove_common_next` (2285-2288): `1 << pci->func` uses dom0 `uint8_t func` (hardware PCI functions 0..7); `i` loops 7..0.
  - `pci_remove_qmp_query_cb` (1977-2035): `libxl__json_array_get` checks `i >= array->count` (`libxl_json.c:837`), and QMP receive buffer is capped at `QMP_MAX_SIZE_RX_BUF` in `libxl_qmp.c:1612`. No integer overflow on `i`/`j` inside the QMP response cap. However, non-array `response` causes `libxl__json_array_get(response, 0)` to return `NULL` and exit the loop with `rc = 0`.
  - `pci_remove_detached` (2062-2157): XSA-476 fix is present (`uint64_t start, end, flags, size`, `SCNx64`), `(size + (XC_PAGE_SIZE - 1)) >> XC_PAGE_SHIFT` operates on 64-bit dom0 sysfs BAR values, and IRQ check `irq > 0 && irq < PCI_IRQ_LINE_LIMIT` is present.
  - `libxl__device_pci_get_num` (2396-2409): `atoi(num_devs)` assigned to `unsigned int *num` from dom0-owned backend xenstore node (`XS_PERM_READ` for guest).
  - `libxl__grant_legacy_vga_permissions` (2444-2506): fixed constants; log format mixes page-shifted `vga_iomem_start` with byte-shifted `vga_iomem_npages << XC_PAGE_SHIFT` at lines 2462 and 2471 (logging bug only).
  - `libxl__grant_igd_opregion_permission` (2508-2554): **`fread()` returns `size_t` (unsigned), assigned to `int ret` and checked with `if (ret < 0)` at line 2529**, so short read / EOF (`ret == 0`) is never caught and uninitialized stack variable `igd_host_opregion` is shifted and passed to `xc_domain_iomem_permission()`.
- Leads produced: `X44-0241-01`, `X44-0241-04`.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in lines 1466-2612: `d_config->pcidevs[i]` (1814, 2566), `pcis + i` (2437), `vga_ioport_start[i]` / `vga_ioport_size[i]` (2485-2500), `cmdline[read_s]` (1524).
- All arrays are dom0 userspace toolstack arrays indexed by dom0 config counts or fixed constants (`i < 2`); `libxl` runs in dom0 userspace, not in the Xen hypervisor, and none of the indices are guest-controlled.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles / untrusted input parsing
- Userspace `libxl` does not use hypervisor `copy_from_guest` / `guest_handle_okay`, so this class was checked for untrusted IPC (QMP JSON) and xenstore / sysfs input parsing:
  - `pci_remove_qmp_device_del_cb` (1938-1959): checks `rc`, ignores `response`.
  - `pci_remove_qmp_query_cb` (1977-2035): checks `libxl__json_map_get` types for `"devices"` (`JSON_ARRAY`) and `"qdev_id"` (`JSON_STRING`), and checks `id != NULL` before `strcmp()`. **Missing type check on top-level `response`**: if stubdom QEMU returns any non-array JSON (e.g. `{}`, `null`, `"ok"`, `0`), `libxl__json_array_get(response, 0)` returns `NULL`, skipping the loop and falling through with `rc = 0` ("device removed").
  - `libxl__device_pci_from_xs_be` (2347-2394): reads dom0-owned backend xenstore; does not check `s != NULL` before `sscanf(s, ...)` at line 2358 and does not check `strtok_r()` return values for `NULL` at lines 2373-2390 before `*p`, `atoi(p)`, or `libxl_rdm_reserve_policy_from_string(p, ...)`.
  - `libxl__grant_igd_opregion_permission` (2508-2554): reads 4 bytes from sysfs PCI config space `0xfc` without validating `fread() == 1`, `igd_host_opregion != 0`, `igd_host_opregion != ~0U`, or page alignment / host memory range.
- Leads produced: `X44-0241-01`, `X44-0241-04`, `X44-0241-08`.

### (d) Locking, concurrency, races with teardown, use-after-free
- Checked `libxl` async-operation (`ao`/`egc`) state machines, timers, QMP handles, and static globals:
  - `libxl__is_insecure_pv_passthrough_enabled` (1504-1537): uses unsynchronized `static int is_enabled` and non-thread-safe `strtok()` (can race in multi-threaded `libvirtd` in dom0).
  - `pci_remove_detached` (2075-2077) and `device_pci_remove_common_next` (2302-2305): properly dispose `qmp` and deregister `timeout`/`retry_timer` before advancing or completing `aodev`.
  - `pci_remove_qmp_query_cb` (1994, 2025): `prs->qmp` is disposed before arming `retry_timer`, and `retry_timer` is only re-armed after firing (or in `pci_remove_qmp_device_del_cb` before any prior registration), so no double timer registration or QMP UAF.
  - `libxl__device_pci_remove_common` (2239-2268): **error-path uninitialized-state deregistration**: if `name2bdf()` fails at line 2240, `goto out` jumps to `device_pci_remove_common_next()` before `libxl__xswait_init(&prs->xswait)` and `libxl__ev_qmp_init(&prs->qmp)` execute. Because `GCNEW(prs)` zero-initializes `prs`, `prs->qmp.efd.fd == 0` (treated as registered `>= 0`), `prs->qmp.lock.ao == NULL`, `prs->qmp.lock.child.pid == 0`, and `prs->xswait.watch_ev.slotnum == 0` (treated as registered `>= 0`, accessing `CTX->watch_slots[0]` / `w->path == NULL`).
  - `pci_remove_detached` (2164-2193): **ordering / teardown race with stubdomain**: for an HVM domain with a stubdomain (`stubdomid != 0`), `libxl__device_pci_reset()` and `xc_deassign_device()` run at lines 2167-2175 *before* `libxl__device_pci_remove_common(stubdomid, ...)` detaches `pciback` from the stubdomain at lines 2177-2192, and in `libxl__domain_destroy()` (`libxl_domain.c:1144-1158`) stubdom and guest `libxl__destroy_domid()` run concurrently.
  - `libxl__grant_vga_iomem_permission` (2556-2588): called from `domcreate_launch_dm()` (`libxl_create.c:1885`) right after `libxl__spawn_stub_dm()`; checked that `device-model-domid` is written synchronously inside `libxl__spawn_stub_dm()` (`libxl_dm.c:2173`) before returning, unless `libxl__spawn_stub_dm()` failed early before line 2173 (in which case `stubdom_domid` is 0).
- Leads produced: `X44-0241-03`, `X44-0241-05`, `X44-0241-06`, `X44-0241-07`.

### (e) Reference counts, file descriptors, heap memory leaks
- Checked every `open`, `fopen`, `malloc`/`strdup`/`libxl_device_pci_copy`, and list allocation in lines 1466-2612:
  - `libxl__device_pci_reset` (1474-1493): `fd` closed on both `do_flr` and `reset` paths.
  - `libxl__is_insecure_pv_passthrough_enabled` (1506-1512): **`FILE *f = fopen("/proc/cmdline", "r");` runs before `if (is_enabled != -1) return is_enabled;`**, leaking an open `FILE *` and kernel file descriptor on every call after the first in a long-lived process like `libvirtd`.
  - `libxl_pci_assignable` (1570-1572), `do_pci_remove` (1881-1888), `libxl__device_pci_destroy_all` (2427-2441): all free `pcis` lists properly.
  - `pci_remove_detached` (2086-2160): `f` closed on both `resource` and `irq` paths; **however at line 2182-2184**, `GCNEW(pci_s); libxl_device_pci_copy(CTX, pci_s, pci);` duplicates `pci->name` with heap `strdup()` into `pci_s->name`, and `libxl__device_pci_remove_common()` makes its own deep copy (`prs->pci`) and never calls `libxl_device_pci_dispose(pci_s)`, leaking `pci_s->name`.
  - `libxl__grant_igd_opregion_permission` (2516-2553): `f` closed on all paths via `out:`.
- Leads produced: `X44-0241-03`, `X44-0241-06`.

### (f) Error paths that leave state half-updated or swallow errors
- Checked every error branch and callback transition across lines 1466-2612:
  - `libxl__device_pci_add` -> `device_pci_add_done` (1604-1663, 1764-1779): on any `rc != 0`, `device_pci_add_done` unconditionally calls `pci_info_xs_remove(gc, pci, "domid")` at line 1778, even when `libxl__device_pci_add` failed at line 1614 (`xc_test_assign_device` failed because device is already assigned to another guest) or line 1640 (`!libxl_pci_assignable` because `/libxl/pci/<bdf>/domid` is already set for another guest). That deletes the existing owner's `/libxl/pci/<bdf>/domid` marker in xenstore.
  - `pci_remove_detached` (2171-2175, 2195): ignores `xc_deassign_device()` failure and sets `rc = 0` (already partially documented in `EXP-U67/finding-02` for `libxl__destroy_domid`), and also ignores `xc_domain_ioport_permission` / `xc_domain_iomem_permission` / `xc_domain_irq_permission` revocation errors.
  - `pci_remove_stubdom_done` (2200-2206): **completely ignores `aodev->rc`** from `libxl__device_pci_remove_common(stubdomid, ...)` and unconditionally calls `pci_remove_done(egc, prs, 0)`.
  - `pci_remove_done` (2208-2219): **completely ignores the return value of `libxl__device_pci_remove_xenstore()`** (line 2216), passing `rc = 0` to `device_pci_remove_common_next()`, which then removes `/libxl/pci/<bdf>/domid` at line 2307 and reports success to the caller even when a PV driver domain or PV stubdom prevented `pciback` from completing xenbus detach (`libxl__wait_for_backend` timeout returning `ERROR_FAIL`).
  - `libxl__grant_legacy_vga_permissions` (2444-2506) and `libxl__grant_igd_opregion_permission` (2508-2554): do not check `stubdom_domid != 0`, so when `device_model_stubdomain` is disabled (`stubdom_domid == 0`), they invoke `xc_domain_iomem_permission`, `xc_domain_memory_mapping`, and `xc_domain_ioport_permission` against domain 0, and leave partial grants in place if a later call fails.
  - `device_pci_add_stubdom_done` (1733-1749): for `LIBXL_PCI_FUNC_ALL`, the loop calls `do_pci_add()` and immediately `return`s on the highest function number without tracking remaining functions (unlike `device_pci_remove_common_next()`), silently skipping lower functions (dom0-only multi-function functional bug; noted in ledger).
- Leads produced: `X44-0241-02`, `X44-0241-03`, `X44-0241-04`, `X44-0241-07`, `X44-0241-09`.

### (g) Hypercall continuations and preemption / unbounded work
- Userspace `libxl` has no hypercall continuations; checked polling loops and retry timers for unbounded waits driven by guests/stubdoms:
  - `device_pci_add_stubdom_wait` (1682-1685): bounded by `LIBXL_DEVICE_MODEL_START_TIMEOUT * 1000` ms.
  - `pci_remove_qmp_device_del` / `pci_remove_qmp_retry_timer_cb` / `pci_remove_qmp_query_cb` (1922-2035): 1000 ms retry timer is bounded by overall `prs->timeout` (`LIBXL_QMP_CMD_TIMEOUT * 1000` ms).
  - `pci_remove_done` -> `libxl__device_pci_remove_xenstore` -> `libxl__wait_for_backend`: bounded by `LIBXL_DESTROY_TIMEOUT`, though synchronous and its timeout error is discarded by `pci_remove_done`.
- Leads produced: `X44-0241-02`.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `abort()`
- No `assert()`, `ASSERT()`, `abort()`, or `BUG*()` calls exist in `libxl_pci.c:1466-2612`.
- Indirect assertion/crash risk verified in callee `libxl__ev_qmp_dispose()` / `libxl__xswait_stop()` when invoked on uninitialized `prs` from `libxl__device_pci_remove_common:2241` -> `device_pci_remove_common_next:2302-2303`.
- Leads produced: `X44-0241-05`.

### (i) Uninitialised data copied to a guest (or passed to hypercalls)
- No data is copied to a guest from lines 1466-2612; checked uninitialised stack data passed to Xen domctls:
  - `libxl__grant_igd_opregion_permission` (2511, 2528-2548): `uint32_t igd_host_opregion;` is uninitialized on the stack and, because `if (ret < 0)` never catches `fread() == 0`, stack garbage is passed to `xc_domain_iomem_permission()` as `first_mfn`.
  - Checked all other stack variables (`start`, `end`, `flags`, `size`, `irq`, `domain`, `bus`, `dev`, `func`, `vga_found`, `igd_found`, `pfunc_mask`): all initialized before use.
- Leads produced: `X44-0241-04`.

### (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked PV vs HVM vs PVH and stubdom vs non-stubdom differences in lines 1466-2612:
  - `libxl__is_insecure_pv_passthrough_enabled` (1504-1537): PV-only without IOMMU (Qubes patch 1014).
  - `libxl__device_pci_add` (1612, 1627-1632, 1652): HVM runs `xc_test_assign_device`; HVM+stubdom skips `seize`/`assignable`/FLR when `starting` (already done for stubdom by patch 606).
  - `do_pci_remove` (1896-1906): HVM uses QMP `device_del`; PV/PVH skips QMP and calls `pci_remove_detached` directly.
  - `pci_remove_detached` (2126-2160): handles PVH dom0 (`libxl__arch_local_domain_has_pirq_notion() == false`) via `libxl__arch_hvm_unmap_gsi()`, and PV dom0 via sysfs `irq` + `xc_physdev_unmap_pirq()` / `xc_domain_irq_permission()`.
  - `libxl__grant_legacy_vga_permissions` (2444-2506) and `libxl__grant_igd_opregion_permission` (2508-2554): assume HVM always has a stubdomain (`stubdom_domid != 0`) and fail/misbehave on HVM without stubdom (`stubdom_domid == 0`).
- Leads produced: `X44-0241-07`.

### (k) XSM / privilege checks
- `libxl` runs as trusted dom0 toolstack (`XSM_PRIV` / `XSM_DM_PRIV`); Xen enforces `xsm_*` checks inside domctls.
- Checked whether any stubdomain or guest can cause dom0 `libxl` to grant excessive privileges or clear ownership tracking:
  - `libxl__grant_igd_opregion_permission` (2508-2554): reads IGD PCI config register `0xfc` (ASLS) and grants 3 IOMEM pages to both stubdom and guest without checking `ASLS != 0`, `ASLS != ~0U`, or whether a previous IGD-owning domain could have written `0xfc` (or whether `fread` failed).
  - `pci_remove_stubdom_done` (2200-2206) and `pci_remove_done` (2208-2219): swallowing detachment failures clears `/libxl/pci/<bdf>/domid`, reporting a still-attached device as assignable.
  - `pci_remove_qmp_query_cb` (1977-2035): stubdom QEMU can bypass QMP detach confirmation via non-array JSON reply.
- Leads produced: `X44-0241-01`, `X44-0241-02`, `X44-0241-04`.

### (l) Chunk's own XSA history (`XSA-57`, `XSA-61`, `XSA-302`, `XSA-476`)
- **`XSA-57` (`28d386fc4341`)**: xenstore node permissions so untrusted domains cannot write sensitive toolstack nodes. Checked every xenstore path accessed in lines 1466-2612: `/local/domain/0/backend/pci/<domid>/0/*`, `/local/domain/<domid>/image/device-model-domid`, and `/libxl/pci/*` are all dom0-owned (`XS_PERM_READ` or `XS_PERM_NONE` for guests/stubdoms). No regression of XSA-57 in this chunk.
- **`XSA-61` (`826eb17271d3`)**: `xc_test_assign_device()` check at `libxl__device_pci_add:1612-1622` prevents assigning a PCI device to an HVM guest without IOMMU or when already assigned to another guest. **Incomplete error handling at that exact site**: when `xc_test_assign_device()` fails at line 1614 (`goto out`), `device_pci_add_done()` at line 1778 unconditionally calls `pci_info_xs_remove(gc, pci, "domid")`, wiping the xenstore ownership record of the *other* guest that owns the device!
- **`XSA-302` (`319f9a0ba94c`)**: PCI device quarantine via `DOMID_IO` and proper deassignment/reset ordering so devices do not DMA into dom0 or another guest. Checked `pci_remove_detached`: `xc_deassign_device()` error is swallowed (`rc = 0` at 2195, also noted by `EXP-U67/finding-02`), FLR and `xc_deassign_device()` run before stubdom `pciback` detach (`2167-2191`), and `pci_remove_stubdom_done()` / `pci_remove_done()` swallow stubdom/xenstore detach failures before removing `/libxl/pci/<bdf>/domid`.
- **`XSA-476` (`421432b82218`)**: 64-bit BAR truncation in `pci_remove_detached()` (`2062`, `2093`). Verified fix is fully applied in r44 (`uint64_t start, end, flags, size` and `SCNx64`/`PRIx64`). Checked `libxl__grant_igd_opregion_permission()` (`2511`): `uint32_t igd_host_opregion` matches the 32-bit PCI config register `0xfc` (ASLS), though `fread()` return value checking is broken.
- Leads produced: `X44-0241-02`, `X44-0241-03`, `X44-0241-04`, `X44-0241-09`.
