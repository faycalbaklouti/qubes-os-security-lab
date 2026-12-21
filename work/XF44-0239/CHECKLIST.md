# Bug-Class Checklist — X44-0239 (`tools/libs/light/libxl_nic.c:1-566`, tree `r44`)

## Scope and Reachability Check (`scope.tsv` vs Code)

`scope.tsv` classifies `tools/libs/light/libxl_nic.c` as class `G` with the generic libxl note:
> libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies

Checked against `r44/tools/libs/light/libxl_nic.c:1-566` and its callers/callees:
- **Guest `/local/domain/<domid>/` reads**: Only one function (`libxl_device_nic_getinfo`, lines 471-478) reads guest-writable XenStore nodes (`/local/domain/<domid>/device/vif/<devid>/{state,event-channel,tx-ring-ref,rx-ring-ref}`). Under Qubes OS defaults, `qubesd`/libvirt does not call `libxl_device_nic_getinfo`; only `xl network-list` (`tools/xl/xl_nic.c:116`) calls it.
- **Stub domain `device-model/<id>/` reads**: None in `libxl_nic.c`. However, `libxl_nic.c` interacts with HVM stubdomains by omission: `libxl_dm.c:1842-1859, 2283-2292, 2546` mirrors boot-time HVM NICs onto the stubdomain, while `libxl_nic.c:271-276, 551` never calls `libxl_get_stubdom_id()` on hot-remove or hot-add.
- **Driver-domain backend reads (`/local/domain/<backend_domid>/backend/...`)**: None in `libxl_nic.c`. Every XenStore read in `libxl__nic_from_xenstore` (lines 286-412), `libxl_device_nic_getinfo` line 461 (`backend`), `libxl_devid_to_device_nic` (line 548 -> `libxl_internal.h:3813-3819`), `libxl_device_nic_list` (line 434 -> `libxl_device.c:2130-2139`), `libxl_mac_to_device_nic` (line 32), and `libxl__device_nic_update_devid` (line 545 -> `libxl_device.c:1530-1535`) reads exclusively from `/libxl/<domid>/device/vif/...`, which is created dom0-only (`XS_PERM_NONE` for dom0, `libxl_create.c:856-857, 876-879`).
- **QMP replies**: None in `libxl_nic.c`.

Class `G` still holds because of `libxl_device_nic_getinfo` reading guest-writable frontend XenStore nodes and because HVM guest control over whether emulated NICs remain plugged interacts with `libxl_device_nic_remove` / `libxl_device_nic_destroy` / `libxl__device_nic_add`.

## Per-Bug-Class Pass

### (a) Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked every integer parse, loop bound, and size calculation across `libxl_nic.c:1-566`:
  - `libxl_mac_to_device_nic` (lines 25, 32-50): `nb` comes from `libxl__device_list` over dom0-only `/libxl/<domid>/device/vif`; `i` iterates `0..nb-1`.
  - `libxl__device_nic_setdefault` (lines 63-64): `nic->mtu` defaulted to 1500 from dom0 config.
  - `libxl__set_xenstore_nic` (lines 224-256): formats dom0-configured `rate_bytes_per_interval` (`uint64_t`), `rate_interval_usecs` (`uint32_t`), `mtu` (`int` formatted `%u`), and `devid` (`int` formatted `%d`).
  - `libxl__nic_from_xenstore` (lines 289-292, 309-319): `atoi(tmp)` for `handle` and `strtol(tmp, &endptr, 10)` for `mtu` read exclusively from dom0-only `/libxl/<domid>/device/vif/<devid>`.
  - `libxl_device_nic_getinfo` (lines 471-478): parses guest-writable strings `state`, `event-channel`, `tx-ring-ref`, `rx-ring-ref` with `val ? strtoul(val, NULL, 10) : -1` into `int` fields of `libxl_nicinfo` (truncates `unsigned long` to `int` and ignores `endptr`/`ERANGE`, but values are display-only in `xl network-list` at `tools/xl/xl_nic.c:122-124` and never used as array indices, sizes, or privilege decisions).
  - `libxl__device_nic_set_devids` (lines 519, 533-539): checked signed/unsigned comparison `size_t last_devid = -1` (`SIZE_MAX`) against signed `int d_config->nics[i].devid` at line 533; this comparison is always false for every `int` value, causing auto-assigned `devid` values (`++last_devid` starting at `0`) to collide with explicit `devid` values in dom0 domain configs (dom0-only input, not guest-controlled).
  - `libxl__device_nic_update_devid` (line 545 -> `libxl_internal.h:3772-3783` -> `libxl_device.c:1523-1542`): reads dom0-only `/libxl/<domid>/device/vif`.
  - `libxl__add_nics` (line 550 -> `libxl_internal.h:3738`): loop bounded by dom0 `d_config->num_nics`.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `libxl_nic.c` (`nics[i]` at lines 40-50; `nic->mac[0..5]` at lines 77-82; `d_config->nics[i]` at lines 526-538; `d_config->nics[i]` in `libxl_internal.h:3740`).
- This is dom0 userspace (`libxl`), not the hypervisor, and every array index is a constant or bounded by dom0-owned counts.
- Leads produced: none.

### (c) Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Checked all XenStore read sites in `libxl_nic.c` (no hypervisor guest-memory copies exist in userspace `libxl`).
- `libxl_device_nic_getinfo` (lines 471-478) reads each of the four guest-writable frontend keys (`state`, `event-channel`, `tx-ring-ref`, `rx-ring-ref`) once via `libxl__xs_read` (`xs_read` allocates a private NUL-terminated heap buffer on `gc`) and converts each once with `strtoul`. No double-fetch or TOCTOU on guest-writable keys.
- All other XenStore reads (`libxl__nic_from_xenstore`, `libxl_device_nic_getinfo` line 461, `libxl_devid_to_device_nic`) read dom0-only `/libxl/<domid>/...` paths.
- Leads produced: none.

### (d) Locking, lock ordering, RCU, races with vCPU or domain teardown, use-after-free
- Checked pointer ownership, disposal loops, and XenStore transaction usage across all 20 functions:
  - `libxl_mac_to_device_nic` (lines 39-52): matched `nics[i]` is shallow-copied into `*nic` and skipped via `i++` before the trailing dispose loop (lines 49-50) and `free(nics)` (line 52); no double-free or use-after-free.
  - `libxl__nic_from_xenstore` (lines 286-423) and `libxl_device_nic_getinfo` (lines 461-480): use `XBT_NULL` without holding a multi-key transaction; concurrent node deletion returns `NULL` (handled cleanly by `if (tmp)` / `val ? ... : -1` checks without NULL dereference or UAF).
  - `libxl_device_nic_remove` / `libxl_device_nic_destroy` (line 551) and `libxl__device_nic_add` (lines 271-276): checked HVM domain-teardown/hotplug synchronization with the stubdomain; `libxl_device_nic_remove` detaches only `guest_domid`'s vif while leaving `dm_domid`'s vif attached in XenStore and connected to the old NetVM.
- Leads produced: `X44-0239-01`.

### (e) Reference counts and resource/memory leaks on error and normal paths
- Checked `GC_INIT`/`GC_FREE`, `NOGC` allocations, `xs_read` buffers, and `libxl_device_nic_dispose` across all 20 functions:
  - `libxl_mac_to_device_nic` (lines 23, 30, 34, 53): `GC_INIT(ctx)` is never paired with `GC_FREE` on any return path, leaking the entire `gc` allocation array and temporary XenStore buffers on every call (dom0-only trigger via `libvirt` `libxlDomainDetachNetDevice` or `xl network-detach`).
  - `libxl__nic_from_xenstore` (lines 331-425): `NOGC` strings allocated for `ip`, `bridge`, `script`, `vlan`, `coloft_forwarddev`, and `colo_*` are not disposed on error return (`goto out`), and `libxl__device_list` (`libxl_device.c:2158-2175`) only disposes elements `0..*num-1` (dom0-only error path on dom0-owned `/libxl` nodes).
  - `libxl_device_nic_getinfo` (lines 461-469): `nicinfo->backend` allocated by `xs_read` is leaked if `libxl__backendpath_parse_domid` fails at line 469 (dom0-only error path on dom0-owned `/libxl` path).
  - `libxl__device_nic_setdefault` (lines 65-90): allocations remain on caller's `nic` for `libxl_device_nic_dispose`; `asprintf` failure at line 88 leaves `nic->script` unspecified per POSIX/glibc (dom0 OOM only).
  - `libxl_device_nic_list` (line 436) and `libxl_devid_to_device_nic` (line 548 -> `libxl_internal.h:3833`): properly call `GC_FREE`.
- Leads produced: none (all leaks are strictly dom0-only).

### (f) Error paths that leave state half-updated
- Checked partial state updates on every function:
  - `libxl_device_nic_remove` / `libxl_device_nic_destroy` (line 551) and `libxl__device_nic_add` (lines 271-276): even on success, removing or re-adding an HVM guest's NIC leaves the HVM stubdomain's mirrored vif (`libxl_dm.c:1846-1858, 2546`) attached to the old NetVM, splitting guest/stubdomain network state.
  - `libxl_mac_to_device_nic` (lines 28-36): error returns at lines 30 and 34 occur before `memset(nic, 0, ...)`; callers only dispose `*nic` on success.
  - `libxl_device_nic_getinfo` (lines 455-469): populates `nicinfo->devid` and `nicinfo->backend` before returning error at line 469 without initializing `nicinfo->frontend`.
  - `libxl__device_nic_set_devids` (lines 521-539): partial defaulting of NICs `0..i-1` if NIC `i` fails `libxl__device_nic_setdefault` (caller disposes `d_config`).
- Leads produced: `X44-0239-01`.

### (g) Hypercall continuations, preemption, and unbounded work
- Checked all loops and asynchronous operations in `libxl_nic.c`:
  - Userspace `libxl`; no hypercall continuations.
  - Loops in `libxl_mac_to_device_nic` (lines 39, 49), `libxl__device_nic_set_devids` (lines 521, 536), and `libxl__add_nics` (line 550 -> `libxl_internal.h:3738`) are bounded by dom0-configured NIC counts (`nb` from `/libxl/<domid>/device/vif` or `d_config->num_nics`), not guest-controlled counts.
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, `abort()` paths reachable by a guest
- Checked every abort/assert site in `libxl_nic.c`:
  - `libxl__device_nic_setdefault` line 116 (`default: abort();`): switches on `libxl__domain_type(gc, domid)` (`libxl_dom.c:29-66`), which reads hypervisor `xc_domain_getinfo_single` and dom0-only `/libxl/<domid>/type` and only returns `HVM`, `PVH`, `PV`, or `INVALID` — all handled explicitly above line 115.
  - `libxl__device_nic_devname` line 499 (`default: abort();`): switches on `libxl_nic_type`; verified all callers (`libxl_dm.c:1309`, `libxl_linux.c:79,90`, `libxl_colo_nic.c:68`, `libxl_netbuffer.c:135`) pass literal `LIBXL_NIC_TYPE_VIF`/`VIF_IOEMU` constants or values from dom0 config / dom0-only `/libxl/<domid>/device/vif/<devid>/type`.
  - No `assert()` calls in `libxl_nic.c`.
- Leads produced: none.

### (i) Data copied to a guest that was not fully initialized (padding, partial structures)
- Checked all data exported from dom0 to XenStore in `libxl__set_xenstore_nic` (lines 132-269) and MAC generation in `libxl__device_nic_setdefault` (lines 69-83):
  - All XenStore values are formatted ASCII strings from dom0 `libxl_device_nic` fields; no raw struct bytes or padding are copied to guest-readable XenStore or guest memory.
  - Random MAC bytes (`lines 73-82`) come from `libxl_uuid_generate(&uuid)`.
- Leads produced: none.

### (j) 32-bit compat translation; PV, HVM, and PVH path differences; state of other vCPUs
- Checked domain-type branches in `libxl__device_nic_setdefault` (lines 95-117) and device lifecycle paths across PV, PVH, and HVM:
  - No 32-bit compat translation in dom0 x86_64 `libxl_nic.c`.
  - PV and PVH reject `LIBXL_NIC_TYPE_VIF_IOEMU` (lines 104-112) and have only a single PV vif on `guest_domid`.
  - HVM defaults to `LIBXL_NIC_TYPE_VIF_IOEMU` at boot (`hotplug == false`, lines 96-102), which causes `libxl_dm.c:1842-1859, 2283-2292, 2546` to attach a second mirrored PV vif to the stubdomain (`dm_domid`), whereas hotplug (`hotplug == true`, lines 98-99) forces `LIBXL_NIC_TYPE_VIF` and both `libxl__device_nic_add` (lines 271-276) and `libxl_device_nic_remove`/`destroy` (line 551) ignore `dm_domid`.
- Leads produced: `X44-0239-01`.

### (k) XSM / privilege checks (stub domain or driver domain reaching privileged operations)
- Checked XenStore permission boundaries set via `libxl__set_xenstore_nic` (lines 132-269) and `libxl__device_generic_add` (`libxl_device.c:188-196, 222-297`):
  - `back` entries (`script`, `vifname`, `mac`, `ip`, `gatewaydev`, `rate`, `mtu`, `vlan`, `bridge`, `handle`, `type`, `hotplug-status`, COLO keys) are written under `backend_perms` (`backend_domid` RW, `domid` RO) and duplicated to dom0-only `/libxl/<domid>/device/vif/<devid>`.
  - `front` entries (`handle`, `mac`, `trusted`, plus generic `backend-id`, `state`) are written under `frontend_perms` (`domid` RW, `backend_domid` RO), preventing an untrusted driver-domain backend from modifying `trusted` or other frontend keys.
  - `ro_front` (`mtu`, lines 255-256) is written under `ro_frontend_perms` (`backend_domid` RW, `domid` RO), so the frontend cannot tamper with its advertised MTU while the backend (already on the vif data plane) owns it.
  - No hypercall XSM surface exists in userspace `libxl_nic.c`.
- Leads produced: none.

### (l) Chunk XSA history (`XSA-403`: commit `54d8f27d0477`)
- Audited the XSA-403 changes in `libxl_nic.c` (`libxl__device_nic_setdefault` line 119; `libxl__set_xenstore_nic` lines 265-266) and their interaction with `libxl_dm.c`, `libxl__nic_from_xenstore`, `libxl_domain.c:2630-2686`, and `qubes-core-libvirt`:
  - `libxl__device_nic_setdefault` line 119 defaults `nic->trusted` to `true` even when `backend_domid != LIBXL_TOOLSTACK_DOMID`, matching upstream Xen's documented default. Under Qubes OS defaults, `qubes-core-libvirt` patch `0014-libxl-set-net-disk-trusted-parameter-based-on-backen.patch` explicitly sets `libxl_defbool_set(&x_nic->trusted, l_nic->domain_name == NULL)` in `libxlMakeNic()` for both boot-time and hotplugged NICs, so every NetVM-backed NIC gets `trusted = false` (`"0"`).
  - `libxl__dm_vifs_from_hvm_guest_config` (`libxl_dm.c:1851`) struct-copies `guest_config->nics[i]` (including `trusted = false`) to `dm_config->nics[i]`, so stubdomain vifs also receive `trusted = "0"`.
  - `libxl__set_xenstore_nic` lines 265-266 write `trusted` to `front` (`frontend_perms`: `domid` RW, `backend_domid` RO), so a compromised NetVM backend cannot flip `trusted` from `"0"` to `"1"` to disable frontend XSA-403 hardening.
  - `libxl__nic_from_xenstore` (lines 278-426) does not read `trusted` (it is not written to `back`/`libxl_path`), but checked all callers: `libxl__nic_devtype.merge` is `NULL`, so `libxl_retrieve_domain_configuration` (`libxl_domain.c:2661-2662`) does not overwrite `trusted` in the JSON domain config, and other callers only list/detach NICs.
- Leads produced: none.
