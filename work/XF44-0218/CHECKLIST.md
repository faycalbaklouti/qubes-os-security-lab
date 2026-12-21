# Bug-Class Checklist: X44-0218 (`tools/libs/light/libxl_device.c:1498-2198`, tree `r44`)

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `libxl__device_nextid` (`libxl_device.c:1523-1542`): checked `unsigned int nb`, `l[nb - 1]` guarded by `if (l == NULL || nb == 0)` at line 1536, and `strtoul(l[nb - 1], NULL, 10) + 1` at line 1539. Reads `/libxl/<domid>/device/<kind>` (dom0-only, `XS_PERM_NONE` per `libxl_create.c:856-879`). Noted that `strtoul` of the last directory entry without sorting or `int` overflow checking is a dom0-only reliability quirk when XenStore returns lexicographically ordered entries, not reachable by an untrusted domain.
- `add_device` (`libxl_device.c:1679,1687`) and `remove_device` (`libxl_device.c:1719`): checked signed `int pvqemu_refcnt` increment (`add_device:1687`) and pre-decrement (`remove_device:1719`). Pre-decrementing `pvqemu_refcnt` before `libxl__destroy_qemu_xenpv_backend()` succeeds allows a retry to underflow `pvqemu_refcnt` to `-1`.
- `libxl_device_events_handler` (`libxl_device.c:1863-1864,1886,1891,1896`): checked signed `int i, j, k` loop indices compared against `unsigned int nkinds, ndomains, ndevs` from `libxl__xs_directory` on `/local/domain/<driver_domid>/backend`.
- `device_add_domain_config` (`libxl_device.c:1920-1921,1927,1935-1938`): checked `unsigned int i` vs `int *num_dev` and `dt->dev_elem_size * (*num_dev + 1)`. Inputs are dom0-owned `d_config` under domain userdata lock.
- `libxl__device_list` (`libxl_device.c:2120-2121,2147,2150,2154`) and `libxl__device_list_free` (`libxl_device.c:2184-2187`): checked `dt->dev_elem_size * ndevs` (32-bit `int * unsigned int` multiplication at line 2147), `*num < ndevs` (`int` vs `unsigned int` at line 2150), `atoi(*dir)` at line 2154, and `i * dt->dev_elem_size` at line 2187. Verified all `get_path` and `get_num` callbacks (`libxl_device.c:2130`, `libxl_disk.c:732,740`, `libxl_pci.c:2396,2414`) read only dom0-owned `/libxl/<domid>/device/<kind>` or `/local/domain/0/backend/pci/<domid>/0`.
- Leads produced: `X44-0218-04`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Chunk is userspace `tools/libs/light/libxl_device.c`; `array_index_nospec()` and `evaluate_nospec()` are hypervisor primitives not used in `libxl`.
- Checked all array indexing in the chunk (`l[nb - 1]` at `1539`, `kinds[i]`/`domains[j]`/`devs[k]` at `1888,1893,1898`, element offsets in `device_add_domain_config:1928-1929,1937`, `libxl__device_list:2162`, `libxl__device_list_free:2187`); none index an array using a guest-controlled integer.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Userspace `libxl` contains no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls.
- Checked XenStore double-read / TOCTOU patterns across the chunk:
  - `backend_watch_callback` (`libxl_device.c:1788-1798`) reads `<be_path>/state` and `<be_path>/online` outside a XenStore transaction (`XBT_NULL`), then passes `ddev` to `remove_device` (`1833`) -> `libxl__initiate_device_generic_remove` (`1091-1112`), which re-reads `<be_path>/state` inside a new transaction. If the backend directory disappears between line 1788 and line 1101 (for example during dom0 forced device destruction), line 1109 triggers synchronous `device_hotplug_done` -> `device_complete` -> `libxl__nested_ao_free(nested_ao)` while `remove_device` (`1752-1753`) and `backend_watch_callback` (`1836`) still hold and dereference `gc = &nested_ao->gc`.
  - Checked private copying of `dev` in `add_device:1696-1697` and `remove_device:1735-1736` (`GCNEW(aodev->dev); *aodev->dev = *dev;`) to avoid races when `ddev->dev` is freed at `1755`.
- Leads produced: `X44-0218-02`.

## d. Locking, teardown races, and use-after-free
- Checked `libxl__ao` / `nested_ao` lifetimes across `device_complete:1544-1554`, `qemu_xenpv_spawn_outcome:1556-1565`, `check_and_maybe_remove_guest:1631-1646`, `add_device:1655-1705`, `remove_device:1707-1760`, and `backend_watch_callback:1762-1848`:
  - `remove_device:1739` invokes `libxl__initiate_device_generic_remove(egc, aodev)` whose error/`!state` path (`1109-1112,1148-1153`) calls `device_hotplug_done` -> `device_complete` -> `libxl__nested_ao_free(ao)` -> `free(ao)` synchronously; `remove_device:1752-1753` and `backend_watch_callback:1836` then dereference freed `gc` (`&nested_ao->gc`).
  - `backend_watch_callback:1845-1846` (`skip:` label) frees `nested_ao` (`1845`) before passing `gc` (`&nested_ao->gc`) to `check_and_maybe_remove_guest(gc, ddomain, dguest)` (`1846`).
  - `libxl_device_events_handler:1857,1880,1911` allocates `libxl__ddomain ddomain` on the stack and registers `&ddomain.watch` with `libxl__ev_xswatch_register` before returning `AO_INPROGRESS`; if called asynchronously (`ao_how != NULL`), the function returns immediately leaving a dangling stack watch pointer.
- Checked domain userdata file locking in `libxl__device_add_async:1985-1999,2048,2054`: `lock` (`libxl__lock_domain_userdata`) is held across `libxl__wait_device_connection(egc, aodev)` at line 2048 (which can invoke `aodev->callback` synchronously on `QEMU_BACKEND` or `libxl__ev_devstate_wait` error) and only released at line 2054.
- Leads produced: `X44-0218-02`, `X44-0218-05`, `X44-0218-06`.

## e. Reference counts (leaks and underflows on every path)
- Userspace `libxl` has no Xen hypervisor page, domain, RCU, or grant-table refcounts.
- Checked `nested_ao` / `root->nested_progeny` lifecycle (`libxl__nested_ao_create` / `libxl__nested_ao_free`) on every branch of `backend_watch_callback`, `add_device`, `remove_device`, `device_complete`, and `qemu_xenpv_spawn_outcome`:
  - `backend_watch_callback:1822-1840`: when `ddev != NULL` and `!(state == XenbusStateClosed && online == 0)` (every normal state/online transition of an existing device), no `else` branch sets `free_ao = true`, leaking `nested_ao`, its `gc` allocations, and `ddomain->ao->nested_progeny` permanently.
  - `backend_watch_callback:1833-1835`: when `remove_device` returns negative `rc < 0` (line `1721`), `if (rc > 0)` is false and `nested_ao` is leaked.
  - `add_device:1679-1688`: when `dev->backend_kind` is `QDISK` or `9PFS` and `dguest->pvqemu_refcnt > 0`, no ao is dispatched yet `rc` remains `0` instead of `> 0`, so `backend_watch_callback:1830` does not free `nested_ao`.
- Checked `dguest->pvqemu_refcnt` in `add_device:1679,1687`, `remove_device:1719-1723`, and `qemu_xenpv_spawn_outcome:1556-1565`: `remove_device:1719` decrements `pvqemu_refcnt` before `libxl__destroy_qemu_xenpv_backend()` succeeds, leaving `ddev` on `dguest->devices` with `pvqemu_refcnt == 0` on error so a retry decrements `pvqemu_refcnt` to `-1`.
- Leads produced: `X44-0218-01`, `X44-0218-03`, `X44-0218-04`.

## f. Error paths that leave state half-updated
- `device_addrm_aocomplete:1504-1519`: checked error branch; NULL-guards `aodev->dev` and calls `libxl__ao_complete`.
- `libxl__device_nextid:1530-1541`: checked `libxl_dom_path` and `l` error returns.
- `add_device:1669-1704`: inserts `ddev` before dispatching ao; misses `rc = 1` when `pvqemu_refcnt > 0`.
- `remove_device:1719-1759`: on `libxl__destroy_qemu_xenpv_backend` error (`1721`), leaves `pvqemu_refcnt` decremented to `0` while keeping `ddev` linked in `dguest->devices`.
- `backend_watch_callback:1778-1847`: checked all `goto skip` sites (`1781,1783,1791,1797,1803,1811,1827`) and fall-through path (`1837`); verified `1827` cannot occur with a newly allocated empty `dguest` because `1806` catches `dguest == NULL && state == XenbusStateClosed`, but `1845-1846` still calls `check_and_maybe_remove_guest` after `libxl__nested_ao_free`.
- `libxl_device_events_handler:1869-1914`: checked `goto out` paths (`1872,1882`); watch is only registered at `1880` and fails cleanly before `1884`.
- `libxl__device_add_async:1968-2059`:
  - Line `2016`: ignores return value of `dt->set_xenstore_config(...)` (which returns `int`, e.g., `libxl__set_xenstore_vsnd` at `libxl_vsnd.c:498-527`).
  - Line `2036-2041`: ignores return value of `libxl__device_generic_add(gc, t, ...)` inside explicit transaction `t` and proceeds directly to `libxl__xs_transaction_commit(gc, &t)`, committing a half-written XenStore state (potentially with missing `xs_set_permissions` or keys).
  - Line `2032` vs `2043`: writes JSON domain config before `libxl__xs_transaction_commit` and does not revert JSON on commit failure (standard libxl JSON-superset convention).
  - Line `2048` vs `2057`: calls `libxl__wait_device_connection(egc, aodev)` before `aodev->rc = rc` (`0`), overwriting `aodev->rc` if `libxl__wait_device_connection` failed synchronously.
- `libxl__device_add:2070-2109`: checks `libxl__device_generic_add` at line `2100-2104`, but ignores `dt->set_xenstore_config` return at line `2098`.
- `libxl__device_list:2126-2178`: if `dt->from_xenstore` fails at line `2159` after partially populating `item`, `++(*num)` at `2163` has not executed so `libxl__device_list_free(dt, list, *num)` at `2174` does not dispose the failed element (dom0-only path).
- Leads produced: `X44-0218-01`, `X44-0218-02`, `X44-0218-03`, `X44-0218-04`, `X44-0218-06`.

## g. Hypercall continuations and preemption
- Userspace `libxl` has no hypercall continuations or hypervisor preemption loops.
- Checked loops and repeated event processing in the chunk:
  - `libxl__device_add_async:2018-2044`: `for (;;)` XenStore transaction retry loop terminates on `!rc` or `rc < 0` (retries only on `EAGAIN` from `libxl__xs_transaction_commit`).
  - `libxl_device_events_handler:1886-1908`: bounded startup scan over `/local/domain/<driver_domid>/backend/<kind>/<domid>/<devid>`.
  - `backend_watch_callback:1762-1848`: unbounded repetition triggered by guest frontend state transitions driving driver-domain `xen-netback`/`xen-blkback` backend `state` updates, accumulating leaked `nested_ao` objects until memory exhaustion.
- Leads produced: `X44-0218-01`.

## h. `ASSERT()`-only checks, `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` paths
- Checked `assert()` calls in the chunk and its callees:
  - `check_and_maybe_remove_guest:1635`: `assert(ddomain)` (always non-NULL, derived via `CONTAINER_OF` in `backend_watch_callback:1766`).
  - `libxl__nested_ao_create` (`libxl_event.c:2441`): `assert(root->nested_progeny < INT_MAX)` — reachable in principle via the unbounded `nested_ao` leak in `backend_watch_callback`, though OOM abort in `libxl__zalloc` (`libxl_alloc_failed`) or Linux OOM killer hits `xl devd` much earlier.
  - `libxl__zalloc`/`libxl__malloc` abort the process on allocation failure (`libxl__alloc_failed`).
- Leads produced: `X44-0218-01`.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked all writes visible to guests in `libxl__device_add_async:2005-2039` and `libxl__device_add:2088-2103`: only formatted ASCII key-value strings written to XenStore (`frontend-id`, `online`, `state`, `backend-id`, and per-device string configs); no binary struct copies to guests.
- Checked stack initialization in `libxl_device_events_handler:1857`: `libxl__ddomain ddomain` leaves `ddomain.watch` uninitialized before `libxl__ev_xswatch_register` (`1880`), verified at `libxl_event.c:771-828` that `libxl__ev_xswatch_register` overwrites `w->counterval`, `w->slotnum`, `w->path`, and `w->callback` without reading prior fields.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH path differences, and other vCPU state
- No 32-bit hypercall compat layer or vCPU state in userspace `libxl_device.c`.
- Checked Qubes domain-type paths: both PVH AppVMs and HVM qubes (including PV64 Linux stubdoms) attach PV `vif` frontends to driver domains (`sys-firewall`, `sys-net`, `sys-whonix`) running `xendriverdomain.service` (`/usr/sbin/xl devd`), and storage/USB block attachments use PV `vbd` backends in driver domains running `xl devd`. All of those domain types reach `backend_watch_callback` and `remove_device` inside the driver domain.
- Leads produced: `X44-0218-01`, `X44-0218-02`.

## k. XSM / privilege-boundary checks
- Userspace `libxl` does not invoke hypervisor `xsm_*` hooks; checked XenStore permission boundaries instead:
  - `libxl__device_nextid:1530-1535` and `libxl__device_list:2130-2132`: read `/libxl/<domid>/device/<kind>` (`noperm`, `id=0 XS_PERM_NONE`, set in `libxl_create.c:856-879`).
  - `libxl__device_pci_get_path` (`libxl_pci.c:2414`): reads `/local/domain/0/backend/pci/<domid>/0` (owned by dom0, guest read-only).
  - `libxl__device_add_async:2036-2041`: ignores `libxl__device_generic_add` errors, which include `xs_set_permissions` failures on `frontend_path` (`ro_frontend_perms` / `frontend_perms`) and `backend_path` (`backend_perms`), and still commits transaction `t`.
- Leads produced: `X44-0218-06`.

## l. Chunk XSA history (`XSA-57`, `XSA-175`, `XSA-178`, `XSA-258`)
- `XSA-57` (`28d386fc4341`, PV console read-only frontend keys in `libxl__device_generic_add`): checked how chunk callers invoke `libxl__device_generic_add`. `libxl__device_add:2100-2104` checks its return value, whereas `libxl__device_add_async:2036-2041` ignores its return value and commits transaction `t` even when `xs_set_permissions` or `libxl__xs_writev_perms` inside `libxl__device_generic_add` fails (incomplete error-check rollout from follow-up commit `531d3bea5e`).
- `XSA-175` (`e3d851340c55`, stop trusting guest-writable frontend paths during device enumeration): verified `libxl__device_nextid:1530-1535` and `libxl__device_list:2130-2132` enumerate `/libxl/<domid>/device/<kind>`, not `/local/domain/<domid>/device/`.
- `XSA-178` (`deffd3cc8add`, mirror backend entries in `/libxl` so libxl does not trust driver-domain backend nodes): verified `libxl__device_list` and `libxl__device_exists` read `/libxl` (and dom0-owned PCI backend). In `libxl_device_events_handler` / `backend_watch_callback`, `xl devd` runs inside the driver domain itself and watches its own `/local/domain/<driver_domid>/backend/` tree, where backend `state` changes are indirectly driven by untrusted guest frontend state writes via kernel `xen-netback`/`xen-blkback`.
- `XSA-258` (`d8f65e68a7c1`, specify CDROM disk format in `libxl__qemu_disk_format_string`): outside lines 1498-2198; no disk format probing exists in this chunk.
- Leads produced: `X44-0218-01`, `X44-0218-02`, `X44-0218-06`.
