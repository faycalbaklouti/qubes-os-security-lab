# Bug-Class Checklist: X43-0074 (`tools/libs/light/libxl_domain.c:1460-2706`, r43)

- **a. Sizes, counts, and guest indices:**
  - Checked `qmp_parse_query_cpus_fast` (1809-1836) and `qmp_parse_query_cpus` (1838-1865): `cpu_index` comes from stubdom QMP `JSON_INTEGER` and truncates 64-bit to `unsigned int`, then passes to `libxl_bitmap_set`, which rejects `bit < 0 || bit >= bitmap->size * 8` (`libxl_utils.c:696`). QMP message buffering is capped at `QMP_MAX_SIZE_RX_BUF` (1 MiB, `libxl_qmp.c:89,1559`).
  - Checked `libxl_list_vcpu` (1718-1781), `libxl__set_vcpuonline_xenstore` (1783-1807), `libxl_set_vcpuonline` (1895-1966), `set_vcpuonline_qmp_device_add_cpu` (2072-2105), `set_vcpuonline_qmp_add_cpu` (2110-2135), `libxl__update_avail_vcpus_xenstore` (2303-2329), and `retrieve_domain_configuration_end` (2482-2698): all loop bounds come from dom0 `max_vcpus`/`vcpu_max_id`, bitmap size checks (`libxl_bitmap_cpu_valid`), or `libxl__device_list` (`*num = 0` on NULL).
  - Leads: none.

- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`):**
  - Userspace dom0 library (`libxl`); no hypervisor speculative indexing primitives apply. Checked bitmap and device array indexing in `qmp_parse_query_cpus[_fast]`, `libxl_list_vcpu`, and `retrieve_domain_configuration_end`.
  - Leads: none.

- **c. Double fetch / guest memory copy:**
  - Userspace `libxl` does not use `copy_from_guest`/`copy_to_guest`. Checked repeated XenStore and QMP reads across `devices_destroy_cb` (1591), `libxl_vm_get_start_time` (2289-2292), `libxl__update_avail_vcpus_xenstore` (2320), `set_vcpuonline_qmp_query_hotpluggable_cpus` (2060-2062), and `retrieve_domain_configuration_end` (2503, 2539, 2584, 2646): direct XenStore paths are `roperm`/`noperm` (dom0-only writable) and QMP JSON objects are parsed once on `ao->gc`.
  - Leads: none.

- **d. Locking, races, and lifetime / UAF:**
  - Checked file locks (`libxl__lock_domid_history` in 1469-1528, `libxl__lock_domain_userdata` in 1603-1612, 2390-2404, 2494-2693), `libxl__ev_slowlock` (`rdcs->devlock` in 2371, 2692; QMP `qmp-socket-lock` acquired by `libxl__ev_qmp_send`), and GC lifetime of `svos->cpu_driver` (2062, 2088: allocated on `ao->gc` via `qmp_ev_get_next_msg` at `libxl_qmp.c:1605,1625`, valid until `libxl__ao_complete`).
  - Checked `domain_s3_resume` (2175-2216): holds `qmp-socket-lock` across `libxl__ev_qmp_send` with no `libxl__ev_time` timeout, so an unresponsive stubdom keeps the per-domain QMP lock held indefinitely.
  - Leads: `X43-0074-01`.

- **e. Reference counts and resource cleanup on error paths:**
  - Checked cleanup of `FILE*`, bitmaps, `dominfo`, `libxl__ev_time`, `libxl__ev_qmp`, and device lists in `libxl__mark_domid_recent`, `libxl__is_domid_recent`, `libxl_list_vcpu`, `set_vcpuonline_*`, `domain_s3_resume*`, and `retrieve_domain_configuration_*`.
  - Noted dom0-only leaks/error-path omissions: `libxl__mark_domid_recent` skips `out:` on `rename()` failure (1522, child exits right after) and leaves `rc == 0` on `fopen`/`fprintf`/`fclose` failures (1481-1514); `libxl_list_vcpu` `err:` (1775-1780) disposes only the current `ptr` element's bitmaps, leaking earlier `ret[0..nr_vcpus-1]` bitmaps; `retrieve_domain_configuration_end` leaves `rc == 0` when `libxl_domid_to_name` returns NULL (2504-2506). None are attacker-triggerable.
  - Leads: none.

- **f. Error paths leaving state half-updated:**
  - Checked `devices_destroy_cb` (1584-1664), `set_vcpuonline_done` (2160-2168, writes XenStore only when `!rc`), `retrieve_domain_configuration_lock_acquired` (2390-2430), and `retrieve_domain_configuration_end` (2492-2698, device deletion/realloc at 2669-2682 and cleanup at 2691-2697).
  - Leads: none.

- **g. Continuations, preemption, and unbounded waits/work:**
  - Checked all async QMP and XenStore loops: `libxl__set_vcpuonline_xenstore` (1794-1804: `cpu/` is `roperm`, so guest cannot force `EAGAIN`), `set_vcpuonline` (`LIBXL_QMP_CMD_TIMEOUT` at 1944-1946), `retrieve_domain_configuration_lock_acquired` (`LIBXL_QMP_CMD_TIMEOUT` at 2415-2417), and `domain_s3_resume` (2201: missing `libxl__ev_time` timeout on `libxl__ev_qmp_send`, enabling an indefinite hang when stubdom withholds a QMP reply).
  - Leads: `X43-0074-01`.

- **h. `ASSERT()`, `BUG()`, `abort()`, and crash paths:**
  - Checked `retrieve_domain_configuration_end` lines 2540 (`assert(version != LIBXL_DEVICE_MODEL_VERSION_UNKNOWN)`), 2550 (`abort()`), and 2559 (`abort()`): both `d_config->b_info.type` (dom0 userdata JSON) and `libxl__device_model_version_running` (`/libxl/<domid>/dm-version`, `noperm`) are dom0-only; not guest-reachable.
  - Leads: none.

- **i. Uninitialised data copied to a guest:**
  - Checked all XenStore writes and QMP requests emitted to guests/stubdoms: `libxl__set_vcpuonline_xenstore` (1797-1799 writes `"online"`/`"offline"`), `set_vcpuonline_qmp_device_add_cpu` (2087-2096), `set_vcpuonline_qmp_add_cpu` (2126), `domain_s3_resume` (2201), and `retrieve_domain_configuration_lock_acquired` (2422). All parameters are initialized strings/integers serialized via yajl.
  - Leads: none.

- **j. 32-bit compat and PV/HVM/PVH path differences:**
  - Checked PV/PVH/HVM (`QEMU_XEN` vs `QEMU_XEN_TRADITIONAL`) branches in `libxl_set_vcpuonline` (1938-1961), `domain_s3_resume` (2189-2212), and `retrieve_domain_configuration_end` (2537-2560). Only HVM with `QEMU_XEN` reaches QMP paths; PV/PVH and `QEMU_XEN_TRADITIONAL` use hypercalls or `roperm` XenStore nodes.
  - Leads: `X43-0074-01`.

- **k. XSM / privilege boundaries:**
  - Userspace `libxl` runs in dom0. Checked XenStore node permissions for every path read or removed in this chunk (`libxl_create.c:881-993`): `dom_path`, `dom_path/vm`, `vm_path`, `dom_path/cpu`, `dom_path/memory`, `dom_path/name`, and `/libxl/<domid>` are all `roperm` or `noperm` (dom0-only writable). Qubes patch 1202 (`destroy_vgt_instance` at 1610) writes only dom0's `domid` to dom0 sysfs.
  - Leads: none.

- **l. XSA history for this chunk:**
  - `xsa-history.tsv` lists no XSAs for `tools/libs/light/libxl_domain.c` (`-`). Checked Qubes patch 1202 (`devices_destroy_cb:1610`) and QMP handling patterns across the file.
  - Leads: none.
