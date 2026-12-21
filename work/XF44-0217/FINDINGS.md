No leads

## Why the bug-class pass found no security leads

All 44 functions in `tools/libs/light/libxl_device.c:1-1497` (tree `r44`, Xen 4.22.0 + Qubes `main` patch queue including `0605-libxl-do-not-require-filling-backend_domid-to-remove.patch`) were audited in source order and across all 12 bug classes (`CHECKLIST.md`). Under the Qubes OS threat model (attacker in an HVM/PVH qube, Linux stubdomain, or driver domain such as `sys-net` or `sys-usb`; `dom0` and toolstack trusted), no security defect (memory corruption, info leak, cross-domain read/write, privilege escalation, or host crash/hang) was found:

1. **Trusted `/libxl` metadata isolation holds (XSA-175 / XSA-178):** `libxl__live_device_backend_path`, `libxl__device_exists`, `libxl__devices_destroy`, and `libxl__backendpath_parse_domid` read device listings and backend paths exclusively from dom0-private `/libxl/<domid>/device/...` (`noperm`: `owner = 0, XS_PERM_NONE`, set in `libxl_create.c:877-879`). No function in lines 1-1497 reads from a guest-writable frontend subtree.
2. **Hotplug script isolation holds:** `device_hotplug` (`libxl_device.c:1265`) refuses to invoke `libxl__get_hotplug_script_info` whenever `aodev->dev->backend_domid != my_domid`. Consequently, in `dom0`, `libxl__nic_type` (`142-165`), `libxl_linux.c` hotplug script/env lookups, and `device_hotplug_child_death_cb` (`1366-1408`) only ever read `/local/domain/0/backend/...` (dom0-owned).
3. **All non-dom0 backend reads are bounded and non-structural:** The only untrusted inputs read in `dom0` by lines 1-1497 are backend-domain-writable `<be_path>/state` (`libxl__wait_device_connection`, `libxl__initiate_device_generic_remove`, `device_qemu_timeout`, `libxl__wait_for_backend`) and existence of `<be_path>` (`device_destroy_be_watch_cb`). Every wait has a bounded timeout (10 s `LIBXL_INIT_TIMEOUT` / `LIBXL_DESTROY_TIMEOUT` / 100x100 ms `watchdog`), `xswait` callbacks allocate in `EGC_GC` rather than `AO_GC` (`libxl_aoutils.c:67`), and state strings are compared only against `XenbusStateInitWait` / `XenbusStateClosed` / `state`.
4. **Console/frontend ACLs hold under Qubes defaults (XSA-57):** Console 0 gets `ro_frontend_perms` on `/local/domain/<domid>/console` (`232-236`), Linux stubdomains create only `num_console = 1` (`libxl_dm.c:2312-2313`), and `/local/domain/<domid>/device` is `roperm` (`owner = 0`) under default `xend_suspend_evtchn_compat = false` (`libxl_create.c:893-896`), preventing guests from deleting and recreating `frontend_path` to spoof top-level `ro_fents`.

## Reachability check against `scope.tsv`

`scope.tsv` assigns `tools/libs/light/libxl_device.c` class `G` with reachability note:
> `libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies`

Checked against lines 1-1497:
- **Class `G` is accurate** because driver domains (`sys-net`, `sys-usb`, AppVM block backends) and stubdomains acting as device backends control `/local/domain/<backend_domid>/backend/.../state` and `<be_path>` existence read by `dom0` `libxl`.
- **The reachability note is overbroad for lines 1-1497** in three respects:
  1. No guest frontend node under `/local/domain/<guest_id>/` is read anywhere in lines 1-1497 (removed by XSA-175).
  2. No stubdomain `device-model/<id>/` node is read in lines 1-1497 (removed in `r44` with `libxl__wait_for_device_model_deprecated`).
  3. No QMP commands or replies are read in lines 1-1497 (`libxl__prepare_ao_device:752` only initializes `aodev->qmp`).

## Clear non-security / dom0-only bugs noted (not leads under threat model)

1. **`libxl__initiate_device_generic_remove` (`libxl_device.c:1039-1058, 1150`, Qubes patch `0605`):**
   - `if (rc) goto out;` at line 1055 runs before `libxl_dominfo_init(&info)` at line 1058, so `out:` (`1150`) invokes `libxl_dominfo_dispose(&info)` -> `free(info.ssid_label)` on uninitialized stack memory.
   - `be_path = libxl__live_device_backend_path(gc, aodev->dev)` (`1039`) is not checked for `NULL` before `GCSPRINTF("%s/state", be_path)` (`1040-1041`) and `libxl__backendpath_parse_domid(gc, be_path, ...)` (`1053`, `sscanf(NULL, ...)`).
   - Inside a non-dom0 driver domain (`xendriverdomain`), reading `/libxl/.../backend` fails with `EACCES`, making `libxl__live_device_backend_path` return `NULL` and breaking removal even when `backend_domid != 0`.
   - Not a security lead: in `dom0`, `/libxl` is owned solely by `dom0`, so untrusted domains cannot induce `be_path == NULL` or a parse failure. Already tracked in `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md` (item C-05; refuted as guest-triggerable in `verification/adversarial-review/second-pass/k9-fable.md`).
2. **`device_qemu_timeout` (`libxl_device.c:1171-1195`):**
   - Starts transaction `t` (`1172`) inside a `for (;;)` retry loop, but passes `XBT_NULL` instead of `t` to `libxl__xs_read_checked` (`1184`) and `libxl__xs_write_checked` (`1188`). A concurrent deletion of `be_path` by a stubdomain/driver-domain QEMU backend between lines 1184 and 1188 causes line 1188 to recreate `<be_path>/state = "6"` owned by `dom0`.
   - Not a security lead: at worst causes the same 10 s `device_destroy_be_watch_cb` wait a malicious stubdomain can already cause directly by leaving `be_path` in place, and forced teardown cleans it up in `libxl__device_destroy`.
3. **`device_backend_callback` (`1214-1221`) + `device_hotplug_done` (`1444-1449`):**
   - During `LIBXL__FORCE_AUTO` removal (`libxl_device_*_remove`), a 10 s timeout escalates `aodev->force.flag` to `LIBXL__FORCE_ON` (`1218`). If the driver domain keeps holding `state != 6` for another 10 s, `device_hotplug_done` still calls `libxl__device_destroy` (`1445-1446`, wiping `fe_path`, `be_path`, and `/libxl`) while returning `ERROR_TIMEDOUT` to the caller (`libvirt` retains the device in live XML, causing subsequent netvm changes to fail until VM shutdown).
   - Not a security lead: already live-verified in `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers/README.md` (`bug:mid`, tracker only); isolation holds (the guest loses `eth0` and shuts down cleanly).
4. **`device_virtdisk_matches` (`577-623`) + `libxl__device_disk_dev_number` (`625-672`):**
   - `memcmp(virtpath, devtype, tl)` reads past NUL on strings shorter than `devtype` (`586`); bare `"xvd"`, `"sd"`, `"hd"` leave `*index_r == -1` causing UB `(-1) << 4` (`591-612, 643, 669`); `long pl = strtoul(...)` accepts negative partitions (`617-618`); `d%ip%i` accepts negative `disk`/`partition` (`634-635`); `""` returns `0` (`649-654`).
   - Not a security lead: dom0-only disk vdev input; already tracked in `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers/README.md` (`bug:low`, tracker only).
5. **`libxl__devices_destroy` (`910-917`):**
   - Non-`ENOENT` error from `libxl__xs_directory("/libxl/<domid>/device")` jumps to `out:` (`914`) with `rc == 0`, reporting success without destroying devices (dom0-only xenstore error).
6. **`device_hotplug_child_death_cb` (`1385-1402`) + `device_hotplug` (`1296-1299, 1361`):**
   - On `REMOVE`, a hotplug script error sets `aodev->rc = rc` (`1387`) and continues to `device_hotplug` (`1401`); when `hotplug == 0` (`1296`), `out:` (`1361`) overwrites `aodev->rc = 0` (dom0-only).

## Tree comparison (`r43` vs `r44`)

`diff -u trees/r43/tools/libs/light/libxl_device.c trees/r44/tools/libs/light/libxl_device.c` shows only one difference in the entire file: `r44` removed `libxl__wait_for_device_model_deprecated` (commit `19ab8356ab`). All 44 functions in chunk `X44-0217` are identical in `r43`.
