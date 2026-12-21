# Bug-Class Checklist — X43-0066 (`tools/libs/light/libxl_device.c:1491-2217`)

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds):**
  Checked `libxl__wait_for_backend` (`watchdog = 100`, 1495-1499), `libxl__device_nextid` (`nb - 1` guarded by `l == NULL || nb == 0`, `strtoul` on dom0-only `/libxl` entries, 1555-1558), `libxl_device_events_handler` (`nkinds`/`ndomains`/`ndevs` loops on dom0/driver-domain `backend/`, 1903-1928), `device_add_domain_config` (`dt->dev_elem_size * (*num_dev + 1)` on dom0 `d_config`, 1954-1955), `libxl__device_list` (`dt->dev_elem_size * ndevs` and `*num < ndevs` on dom0-only `/libxl` or dom0 PCI backend, 2158-2185), `libxl__device_list_free` (`0..num-1`, 2205-2206), and `ddomain->ao->nested_progeny` unbounded increment via `backend_watch_callback` (`1786`).
  Leads: `X43-0066-01`, `X43-0066-04`.

- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`):**
  Checked all array indexing across lines 1491-2217 (`l[nb - 1]` in `libxl__device_nextid:1558`, `kinds[i]`/`domains[j]`/`devs[k]` in `libxl_device_events_handler:1905-1917`, `d_config` indexing in `device_add_domain_config:1947-1956`, `list` stride in `libxl__device_list:2181` and `libxl__device_list_free:2206`). This chunk is userspace `libxl` (not hypervisor) and indexes only dom0/driver-domain-owned arrays.
  Leads: none.

- **c. Double fetch / guest memory copies (`copy_from_guest`, `copy_to_guest`, `guest_handle_okay`):**
  Checked all XenStore reads in lines 1491-2217: `libxl__wait_for_backend` (1500), `libxl__device_nextid` (1552), `backend_watch_callback` (1807, 1813 — reads `state` and `online` separately without a transaction, racing with backend removal before `libxl__initiate_device_generic_remove:1101`), `libxl_device_events_handler` (1903-1918), and `libxl__device_list` (2155-2177). No hypervisor guest-memory copy macros exist in userspace `libxl`.
  Leads: `X43-0066-02`.

- **d. Locking, ordering, RCU, teardown races, and use-after-free:**
  Checked `libxl__ddomain` stack lifetime vs `AO_INPROGRESS` (`libxl_device_events_handler:1876,1899,1930`), `nested_ao->gc` lifetime across synchronous `libxl__initiate_device_generic_remove` -> `device_hotplug_done` -> `device_complete` -> `libxl__nested_ao_free` (`remove_device:1758,1771-1772`, `backend_watch_callback:1852,1855`), `skip:` free-before-use order (`backend_watch_callback:1864-1865`), `ddev` cloning before free (`add_device:1715-1716`, `remove_device:1754-1755,1770-1775`), `dguest` list removal (`check_and_maybe_remove_guest:1656-1663`), and `libxl__lock_domain_userdata` acquire/release (`libxl__device_add_async:2005,2073`).
  Leads: `X43-0066-02`, `X43-0066-05`.

- **e. Reference counts (leaks and underflows on every path):**
  Checked `nested_ao` (`root->nested_progeny`) allocation/free balance across all branches of `backend_watch_callback` (1786, 1841-1864), `add_device` (1695-1723), `remove_device` (1735-1778), `device_complete` (1572), and `qemu_xenpv_spawn_outcome` (1583), plus `dguest->pvqemu_refcnt` increment/decrement paths (`add_device:1698-1706`, `remove_device:1738-1742`).
  Leads: `X43-0066-01`, `X43-0066-03`, `X43-0066-04`.

- **f. Error paths leaving state half-updated:**
  Checked error paths in `libxl__wait_for_backend` (1501-1515), `add_device` (1698-1707), `remove_device` (1738-1742 — `destroy_qemu_xenpv_backend` failure leaves `pvqemu_refcnt` decremented and `ddev` listed), `backend_watch_callback` (1848-1866 — `rc < 0` from `remove_device` skips `free_ao = true`), `libxl__device_add_async` (2035 unchecked `set_xenstore_config`, 2055 unchecked `libxl__device_generic_add` before commit at 2060, `out:` cleanup 2071-2078), `libxl__device_add` (2117 unchecked `set_xenstore_config`), and `libxl__device_list` (2178-2195 cleanup via `libxl__device_list_free`).
  Leads: `X43-0066-01`, `X43-0066-03`, `X43-0066-04`, `X43-0066-06`.

- **g. Hypercall continuations, preemption, and unbounded work:**
  Checked polling and retry loops in this userspace chunk: `libxl__wait_for_backend` bounded to 100 iterations (1495-1512); `libxl__device_add_async` `for (;;)` XenStore transaction loop (2037-2063, subject to xenstored conflict rate-limiting under XSA-322); `backend_watch_callback` event-driven work and unbounded `nested_ao` accumulation across repeated frontend-triggered watch events (1786, 1841-1859). No hypercall continuations exist in userspace `libxl`.
  Leads: `X43-0066-01`.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` / `assert()` / abort paths:**
  Checked `assert(ddomain)` in `check_and_maybe_remove_guest:1654` (always non-NULL from `CONTAINER_OF` in `backend_watch_callback:1785`), `libxl__zalloc`/`libxl__malloc`/`libxl__realloc` abort-on-OOM paths (`1688,1689,1834,1954,1982,2166`), and `assert(root->nested_progeny < INT_MAX)` inside `libxl__nested_ao_create` (`libxl_event.c:2441`) reachable via leaked `nested_ao` in `backend_watch_callback:1786`.
  Leads: `X43-0066-01`.

- **i. Uninitialised data copied to a guest:**
  Checked all XenStore writes and struct initialisations in lines 1491-2217: `libxl__device_add_async` (2020-2035) and `libxl__device_add` (2103-2117) write explicit formatted strings (`frontend-id`, `backend-id`, `online`, `state`) and zeroed/initialized `type` fields; `libxl__device_list` calls `dt->init(item)` (2170). No raw binary structs are copied to guest memory.
  Leads: none.

- **j. 32-bit compat translation; PV / HVM / PVH differences; other vCPU state:**
  Checked domain-type handling in callers (`libxl__wait_for_backend` PV PCI callers) and `libxl_device.c:1491-2217`. All 17 functions are 64-bit userspace `libxl` code with no 32-bit compat layer or vCPU state access; PVH AppVMs and HVM/PV stubdoms alike attach PV `vif`/`vbd` backends to driver domains running `xl devd`.
  Leads: none.

- **k. XSM checks:**
  Checked whether any function in lines 1491-2217 executes privileged hypercalls without XSM or relaxes XenStore permissions. XenStore ACL boundaries were verified in `libxl_create.c:878-925` (`/libxl/<domid>` dom0-only `noperm`, `/local/domain/<domid>/device` `roperm`) and `libxl_device.c:188-196` (`backend_perms` read-only for frontend). In `libxl__device_add_async:2055`, ignoring a failed `libxl__device_generic_add` could commit partial permissions on xenstored failure.
  Leads: `X43-0066-06`.

- **l. Chunk XSA history (`XSA-57`, `XSA-175`, `XSA-178`, `XSA-258`):**
  Inspected fix commits on `tools/libs/light/libxl_device.c` (`28d386fc4341` XSA-57 console perms, `e3d851340c55` XSA-175 stop trusting frontend in `libxl__devices_destroy`, `deffd3cc8add` XSA-178 copy backend to `/libxl` in `libxl__device_generic_add`, `d8f65e68a7c1` XSA-258 cdrom format) plus follow-up `531d3bea5e` (error handling in `libxl__device_generic_add`). Checked lines 1491-2217 for regressions of these classes: `/libxl` is properly used in `libxl__device_nextid:1549` and `libxl__device_list:2150`, whereas `libxl__device_add_async:2055` still discards `libxl__device_generic_add()`'s error code left behind after `531d3bea5e`.
  Leads: `X43-0066-06`.
