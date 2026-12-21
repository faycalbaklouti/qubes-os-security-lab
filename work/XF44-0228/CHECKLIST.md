# Bug-Class Checklist: X44-0228 (`tools/libs/light/libxl_domain.c:1462-2704`)

Chunk scope: 30 functions in `tools/libs/light/libxl_domain.c:1462-2704` (tree `r44`, Xen 4.22.0 + Qubes patch queue; only patch `1202` touches this chunk at line 1612 `destroy_vgt_instance(domid)`).

Note on `scope.tsv` reachability for this chunk: `scope.tsv` marks `libxl_domain.c` as class G because libxl reads xenstore nodes a guest, stub domain, or driver-domain backend can write, or QMP replies. Within lines 1462-2704 specifically, **no** function reads guest-writable xenstore paths directly: `/local/domain/<domid>/vm`, `/local/domain/<domid>/name`, `/local/domain/<domid>/cpu/<id>/availability`, `/local/domain/<domid>/memory/{target,static-max}`, and `/vm/<uuid>/start_time` are all created with `roperm` (`dom0: none, guest: read`) in `libxl__domain_make` (`libxl_create.c:871-891`), and `/libxl/<domid>` uses `noperm` (`libxl_create.c:877`). The actual untrusted boundary in this chunk is the **QMP channel** to an HVM domain's Linux stubdomain QEMU (bridged via `qmp-proxy` / `vchan-socket-proxy` per `libxl_dm.c:2393-2464`), reached by `libxl_set_vcpuonline`, `libxl_send_trigger(LIBXL_TRIGGER_S3RESUME)`, and `libxl_retrieve_domain_configuration`, plus indirect device-list reads via `libxl__device_list()` (`retrieve_domain_configuration_end:2644`), which for devices whose `.from_xenstore` reads `be_path` (e.g., `libxl_usb.c`, `libxl_vkb.c`, `libxl_vtpm.c`, `libxl_virtio.c`) can read driver-domain backend xenstore nodes outside this file.

## (a) Sizes, counts, and indices from a guest
- Checked `qmp_parse_query_cpus_fast` (`1811-1838`) and `qmp_parse_query_cpus` (`1840-1867`): QMP `cpu-index` / `CPU` is parsed via `libxl__json_object_get_integer(o)` (`long long`) and narrowed to `unsigned int cpu_index`, then passed to `libxl_bitmap_set(map, cpu_index)` (takes `int bit`). Checked `libxl_bitmap_set` (`libxl_utils.c:694-699`): `if (bit >= bitmap->size * 8 || bit < 0) return;`. Both negative values (including `cpu_index >= 0x80000000` wrapping to negative `int`) and large positive values (`>= bitmap->size * 8`) are safely ignored with no out-of-bounds write. Checked `i` in `libxl__json_array_get(response, i)`: `array->count` is bounded by QMP receive buffer `QMP_MAX_SIZE_RX_BUF` (`MB(1)` in `libxl_qmp.c:93`).
- Checked `libxl_list_vcpu` (`1720-1783`): `domaininfo.max_vcpu_id` comes from trusted Xen hypervisor (`xc_domain_getinfo_single`), checked against `XEN_INVALID_MAX_VCPU_ID` (`1737`).
- Checked `libxl_set_vcpuonline` (`1897-1966`): `cpumap` comes from dom0 toolstack; `maxcpus` checked for `0` and `> info->vcpu_max_id + 1` (`1926-1938`). Loop indices in `set_vcpuonline_qmp_device_add_cpu` (`2084`) and `set_vcpuonline_qmp_add_cpu` (`2123`) are bounded by `libxl_bitmap_cpu_valid(map, ++svos->index)` on dom0's `final_map`.
- Checked `libxl__set_vcpuonline_xenstore` (`1785-1809`) and `libxl__update_avail_vcpus_xenstore` (`2294-2320`): bounded by hypervisor `info->vcpu_max_id` and dom0 `d_config->b_info.max_vcpus`.
- Checked `retrieve_domain_configuration_end` (`2473-2696`): `map` and `rdcs->qemuu_cpus` are both allocated with `d_config->b_info.max_vcpus` (`2410-2411`, `2525`) before `libxl_bitmap_copy` (`2534`). Device merge loop (`2630-2686`) uses `num` from `libxl__device_list` and `*num_dev` from dom0 userdata JSON; array compaction at `2669-2679` properly decrements `*num_dev` and `i` and reallocs `*devs`.
- Checked `libxl__get_domid` (`1707`, `atoi`), `libxl_vm_get_start_time` (`2288`, `strtoul`), `libxl__mark_domid_recent` (`1463-1533`), `libxl__is_domid_recent` (`1535-1566`): all operate on dom0-owned xenstore or dom0 `/run/xen/domid-history` files only.
- Leads produced: none.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Not applicable to userspace `libxl` (dom0 toolstack C library; `array_index_nospec` / `evaluate_nospec` are hypervisor Spectre v1 barriers). Even conceptually, no untrusted index is used to index a secret array in this chunk: `cpu_index` from QMP only indexes the domain's own `current_map` / `qemuu_cpus` bitmap after bounds check in `libxl_bitmap_set`, and `device_type_tbl[idx]` / `d_config` device indices are dom0-controlled.
- Leads produced: none.

## (c) Guest memory read twice (double fetch) / unchecked guest handles
- Not applicable in hypervisor `copy_from_guest` form; checked equivalent TOCTOU/double-read patterns over xenstore and QMP in userspace `libxl`:
  - QMP JSON responses in `qmp_parse_query_cpus_fast` (`1811-1838`), `qmp_parse_query_cpus` (`1840-1867`), `set_vcpuonline_qmp_query_hotpluggable_cpus` (`2034-2070`), `retrieve_domain_configuration_cpu_fast_queried` (`2424-2446`), and `retrieve_domain_configuration_cpu_queried` (`2448-2462`) are parsed once into a private `gc`-allocated `libxl__json_object` tree in `qmp_ev_get_next_msg` (`libxl_qmp.c:1678`) before invoking the callback; `svos->cpu_driver` (`2062`) points into that AO-lifetime `gc` string and is valid until `libxl__ao_complete`.
  - Xenstore reads in `devices_destroy_cb` (`1593`), `libxl__get_domid` (`1699`), `libxl_vm_get_start_time` (`2280-2283`), `libxl__update_avail_vcpus_xenstore` (`2311`) all read dom0-owned `roperm`/`noperm` paths into fresh `gc`-allocated copies.
- Leads produced: none.

## (d) Locking, lock order, races with teardown, use-after-free
- Checked `libxl__mark_domid_recent` (`1463-1533`): acquires `libxl__lock_domid_history(gc)` (`1471`). On `rename()` failure at `1522-1525`, returns `ERROR_FAIL` directly instead of `goto out`, leaking the file lock and unlinking nothing (dom0-only error path, not guest-triggerable; noted in `LEDGER.tsv`).
- Checked `devices_destroy_cb` (`1568-1667`): acquires `libxl__lock_domain_userdata(gc, domid)` at `1605` and unlocks at `1614` with no early exit between them.
- Checked `retrieve_domain_configuration_lock_acquired` (`2366-2422`) and `retrieve_domain_configuration_end` (`2473-2696`):
  - Acquires `rdcs->devlock` asynchronously in `libxl_retrieve_domain_configuration` (`2362`), holds it across QMP (bounded by `LIBXL_QMP_CMD_TIMEOUT`), and releases it in `retrieve_domain_configuration_end` (`2690`).
  - Acquires `libxl__lock_domain_userdata` at `2381`, releases at `2394` (and `out:` `2419` if `get_domain_configuration` fails) before starting async QMP, so no blocking flock is held across QMP; re-acquires in `retrieve_domain_configuration_end` (`2485`) and releases at `out:` (`2691`).
  - Checked `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`): calls `libxl__ev_slowlock_dispose` (releasing `qmp-socket-lock`) and `libxl__ev_qmp_init` (which preserves `ev->ao` and `ev->domid`), so `domain_s3_resume_done` (`2219-2220`) calling `libxl__ao_complete(egc, qmp->ao, rc)` after `libxl__ev_qmp_dispose` is not a UAF or NULL deref.
- Checked `domain_s3_resume` (`2175-2207`): calls `libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL)` without registering any `libxl__ev_time` timeout (`qmp_ev_connect` acquires the per-domain `qmp-socket-lock` slowlock via `libxl__ev_slowlock_lock`, and `libxl__ev_qmp` has no internal timeout). If a compromised stubdomain withholds a QMP reply (or greeting/capabilities reply), `domain_s3_resume` never completes, hanging the caller and holding `qmp-socket-lock` indefinitely (blocking any subsequent QMP operation for that domain).
- Leads produced: `X44-0228-01`.

## (e) Reference counts / resource leaks / underflows on error paths
- Checked every allocation, file descriptor, lock, timer, and QMP event handle across all 30 functions:
  - `libxl__mark_domid_recent` (`1463-1533`): dom0-only error-path bugs at `1524` (skips `libxl__domid_history_dispose` and `libxl__unlock_file` on `rename()` failure) and `1483/1499/1506/1513` (`rc` remains `0` on `goto out` after `fopen`/`fprintf`/`fclose` failure). Not guest-triggerable.
  - `libxl_list_vcpu` (`1720-1783`): error label `err:` (`1777-1782`) disposes only `ptr->cpumap` and `ptr->cpumap_soft` for the failing iteration `nr_vcpus`, leaking bitmaps allocated for `0 .. nr_vcpus - 1`. Only reachable if `xc_vcpu_getinfo`/`xc_vcpu_getaffinity` or allocation fails (e.g., concurrent dom0 destroy race); minor dom0-only leak, no security impact.
  - `set_vcpuonline_*` (`1897-2169`): `current_map` disposed in `set_vcpuonline_qmp_query_cpus_parse:2029`; `svos->final_map`, `svos->info`, `svos->timeout`, `svos->qmp` all disposed in `set_vcpuonline_done:2164-2167` before `libxl__ao_complete`.
  - `retrieve_domain_configuration_*` (`2343-2696`): `rdcs->devlock`, `lock`, `rdcs->qemuu_cpus`, `rdcs->qmp`, `rdcs->timeout` all cleaned up in `retrieve_domain_configuration_end:2690-2694`; `p` device list elements disposed and freed (`2683-2685`).
  - `domain_s3_resume` / `domain_s3_resume_done` (`2175-2221`): on error or reply, `libxl__ev_qmp_dispose` frees QMP resources; if QMP hangs indefinitely due to missing timeout, the AO, socket carefd, and `qmp-socket-lock` remain leaked until process termination (`X44-0228-01`).
- Leads produced: `X44-0228-01`.

## (f) Error paths leaving state half-updated
- Checked `libxl__mark_domid_recent` (`1482-1525`): opens `.new` with `"a"` (appending to any stale leftover `.new` file from an earlier failed write), and `fopen`/`fprintf`/`fclose` failure jumps to `out:` with `rc == 0` (success returned to `devices_destroy_cb:1637` while leaving stale `.new` and un-updated `domid-history`). Dom0-only; no attacker input.
- Checked `devices_destroy_cb` (`1568-1667`): on `libxl__devices_destroy` error (`rc < 0` at `1586`), logs and intentionally continues tearing down xenstore, userdata, vgt, and domain; if `libxl__lock_domain_userdata` fails (`1606`) or `libxl__remove_file` fails (`1624,1628`), exits without destroying the domain and passes error `rc` to `dis->callback`.
- Checked `set_vcpuonline_*` (`1897-2169`): if `device_add` or `cpu-add` fails mid-loop (`2098`, `2128`), `set_vcpuonline_done` skips xenstore update (`if (!rc)` at `2160`) and returns the error cleanly; QEMU may have added some vCPUs prior to failure, which is expected for sequential hotplug.
- Checked `retrieve_domain_configuration_end` (`2495-2498`): if `libxl_domid_to_name(CTX, domid)` returns `NULL`, logs error and `goto out;` **without setting `rc = ERROR_FAIL`**, so `libxl__ao_complete` completes with `rc == 0` and a partially refreshed `d_config` (UUID, VCPUs, memory, scheduler, devices skipped). However `/local/domain/<domid>/name` is `roperm` (`libxl_create.c:871,882`), so an untrusted domain cannot remove or alter it (only concurrent dom0 domain destruction could make `xs_read` return `NULL`). Noted as a clear dom0-only bug.
- Checked `libxl_send_trigger` (`2223-2271`): on error returns `AO_CREATE_FAIL(rc)` before completing AO; on success completes AO with `0`.
- Leads produced: none (dom0-only error bugs noted above and in `LEDGER.tsv`).

## (g) Hypercall continuations, preemption, and unbounded work
- Userspace `libxl` has no hypercall continuations; checked equivalent unbounded waits and loops against untrusted stubdomain/guest responses:
  - `libxl_set_vcpuonline` (`1944-1946`) registers `LIBXL_QMP_CMD_TIMEOUT * 1000` (10 s) timeout via `libxl__ev_time_register_rel` covering the entire QMP command sequence (`query-cpus-fast` -> `query-cpus` -> `query-hotpluggable-cpus` -> `device_add`/`cpu-add` loop).
  - `retrieve_domain_configuration_lock_acquired` (`2406-2408`) registers `LIBXL_QMP_CMD_TIMEOUT * 1000` (10 s) timeout covering `query-cpus-fast` / `query-cpus`.
  - **`domain_s3_resume` (`2175-2207`) registers NO `libxl__ev_time` timeout** before calling `libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL)` (`2192`). Verified `libxl__ev_qmp` (`libxl_qmp.c:1324-1980`) implements no internal timeout at all (unlike the legacy synchronous `qmp_synchronous_send` which used `select()` with `qmp->timeout = 5`). Thus a compromised stubdomain QEMU can hang `libxl_send_trigger(LIBXL_TRIGGER_S3RESUME)` indefinitely (unbounded wait).
  - Checked loops in `qmp_parse_query_cpus_fast` (`1823`) and `qmp_parse_query_cpus` (`1852`): bounded by the number of elements in a single JSON message capped at `QMP_MAX_SIZE_RX_BUF = 1 MiB` (`libxl_qmp.c:93`).
  - Checked xenstore transaction retry loop in `libxl__set_vcpuonline_xenstore` (`1796-1805`): writes to dom0-owned `roperm` `/local/domain/<domid>/cpu/<id>/availability`; a guest cannot write that subtree to force `EAGAIN` livelock.
- Leads produced: `X44-0228-01`.

## (h) Checks that exist only as `ASSERT()`, and `BUG()`/`abort()` paths a guest can reach
- Searched entire chunk (`1462-2704`) for `assert`, `ASSERT`, `abort`, `_exit`:
  - `retrieve_domain_configuration_end:2531`: `assert(version != LIBXL_DEVICE_MODEL_VERSION_UNKNOWN);` and `2537`: `default: abort();`. `version` is read from `/libxl/<domid>/dm-version` (`libxl_internal.c:387-396`), which is `noperm` (`dom0`-only per `libxl_create.c:877`) and was already checked in `retrieve_domain_configuration_lock_acquired:2400`. An untrusted domain cannot modify `/libxl/<domid>/dm-version`.
  - `retrieve_domain_configuration_end:2546`: `default: abort();` on `d_config->b_info.type`, loaded from dom0 userdata JSON (`libxl__get_domain_configuration`). Not guest-controlled.
  - `devices_destroy_cb:1648,1652,1657`: `_exit()` in forked child helper only.
  - `libxl_bitmap_copy` (`libxl_utils.c:634`) called at `retrieve_domain_configuration_end:2534`: `assert(dptr->size == sptr->size)`. Both `map` (`2525`) and `rdcs->qemuu_cpus` (`2410-2411`) are allocated with `d_config->b_info.max_vcpus` (for `HVM` + `QEMU_XEN`), so sizes always match.
- Leads produced: none.

## (i) Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked all data written outward to guests or stubdomains:
  - `libxl__set_vcpuonline_xenstore` (`1799-1801`): writes literal `"online"` or `"offline"` strings to xenstore.
  - `set_vcpuonline_qmp_device_add_cpu` (`2087-2097`), `set_vcpuonline_qmp_add_cpu` (`2126-2127`), `domain_s3_resume` (`2192`), `libxl_set_vcpuonline` (`1949`), `set_vcpuonline_qmp_cpus_fast_queried` (`1977`), `set_vcpuonline_qmp_query_cpus_parse` (`2026`), `retrieve_domain_configuration_lock_acquired` (`2413`), `retrieve_domain_configuration_cpu_fast_queried` (`2435`): serialize only explicit JSON keys/values (`id`, `driver`, `socket-id`, `core-id`, `thread-id`, or `NULL` args) via `libxl__json_object` -> JSON string. No raw C struct bytes or stack padding are transmitted.
- Leads produced: none.

## (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Not applicable for hypervisor 32-bit compat; checked PV / HVM / PVH branch handling in this chunk:
  - `libxl_set_vcpuonline` (`1940-1961`): HVM with `QEMU_XEN` goes through QMP hotplug + xenstore; PVH and PV fall through directly to `set_vcpuonline_done` -> `libxl__set_vcpuonline_xenstore`. Consistent.
  - `domain_s3_resume` (`2188-2203`): returns `ERROR_INVAL` for PV/PVH and non-`QEMU_XEN` HVM; sends QMP `system_wakeup` for HVM + `QEMU_XEN` (missing timeout, `X44-0228-01`).
  - `retrieve_domain_configuration_lock_acquired` (`2399-2416`) and `retrieve_domain_configuration_end` (`2528-2547`): HVM + `QEMU_XEN` queries QMP for `qemuu_cpus` and copies it; PVH/PV reads xenstore cpu availability. Consistent (note: if an HVM domain had a non-`QEMU_XEN` dm-version, `lock_acquired` would skip QMP and `end` would hit `abort()` at `2537`, but `r44` dropped `QEMU_XEN_TRADITIONAL` and dom0 controls `/libxl/<domid>/dm-version`).
- Leads produced: `X44-0228-01` (HVM-specific path).

## (k) XSM checks
- Userspace `libxl` runs in dom0 as the trusted toolstack; XSM checks live in Xen hypercall handlers, not `libxl`. All hypercalls issued from this chunk (`xc_domain_destroy`, `xc_domain_pause`, `xc_domain_soft_reset`, `xc_domain_unpause`, `xc_domain_getinfo_single`, `xc_vcpu_getinfo`, `xc_vcpu_getaffinity`, `xc_domain_send_trigger`) are dom0-initiated domctls.
- Leads produced: none.

## (l) Chunk's own XSA history
- `xsa-history.tsv` lists no XSAs (`-`) for `tools/libs/light/libxl_domain.c`.
- Checked sibling `libxl` XSA classes in `xsa-history.tsv` relevant to QMP and untrusted device/stubdom interaction (`libxl_qmp.c`: XSA-131 permissive PCI config via QMP, XSA-258 CD-ROM format via QMP; `libxl_dm.c` / `libxl_create.c` / `libxl_device.c` / `libxl_xshelp.c`: XSA-57, XSA-175, XSA-178, XSA-368, XSA-409, XSA-443):
  - Verified whether this chunk trusts guest-writable xenstore paths (XSA-57 / XSA-175 / XSA-409 class): confirmed all xenstore nodes read directly in lines 1462-2704 are dom0-owned `roperm`/`noperm` paths.
  - Verified whether this chunk trusts untrusted QMP replies or stalls (XSA-131/XSA-258 / `libxl_qmp.c` "WARNING - Do not trust QEMU" boundary): confirmed `qmp_parse_query_cpus[_fast]` and `set_vcpuonline_qmp_query_hotpluggable_cpus` safely handle malformed JSON and out-of-range integers, while `domain_s3_resume` omits a QMP timeout (`X44-0228-01`).
- Leads produced: `X44-0228-01`.
