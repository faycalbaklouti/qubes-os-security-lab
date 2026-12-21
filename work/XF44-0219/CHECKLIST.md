# Bug-Class Audit Checklist — X44-0219 (`tools/libs/light/libxl_disk.c:1-1442`, tree r44)

Scope note check against `scope.tsv`:
`scope.tsv` classifies `tools/libs/light/libxl_disk.c` as class `G` with reachability note:
"libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies".
Checking this note against `libxl_disk.c:1-1442`:
- Confirmed for guest/stubdom frontend xenstore reads in `libxl_evenable_disk_eject` (lines 103-117), `disk_eject_xswatch_callback` (lines 30-58), and `libxl_device_disk_getinfo` (lines 815-820), and for stubdom QMP JSON replies in `query_fdsets_find_fdset` (lines 842-902), `cdrom_insert_qmp_connected` (lines 1080-1111), `cdrom_insert_stubdom_query_fdset_rm` (lines 1113-1134), `cdrom_insert_stubdom_parse_fdset_rm` (lines 1136-1178), `cdrom_insert_stubdom_ejected` (lines 1181-1207), `cdrom_insert_stubdom_parse_fdset` (lines 1278-1315), and `cdrom_insert_ejected` (lines 1317-1442).
- Under Qubes OS defaults (`virtxend` / `libvirt_driver_libxl.so` and `qubesd`), `libxl_evenable_disk_eject` is not imported or called by `libvirt_driver_libxl.so` or `qubesd` (only `xl` calls it), whereas `libxl_cdrom_insert` IS imported by `libvirt_driver_libxl.so` (via `virDomainUpdateDeviceFlags`), though `qubes-core-admin` uses `attachDevice` rather than `updateDeviceFlags`.
- `libxl__disk_from_xenstore`, `libxl__device_disk_get_path`, `libxl_vdev_to_device_disk`, `libxl__device_disk_setdefault`, `libxl__device_from_disk`, `device_disk_add`, and `libxl__device_disk_add` read only dom0-only `/libxl/<domid>/...` (`noperm` dom0-only) or dom0-owned `roperm` nodes (`/local/domain/<domid>/target`, `image/device-model-domid`), not guest-writable nodes.

## (a) Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked `disk_eject_xswatch_callback` (lines 27, 55-68): stack buffer `backend_type[BACKEND_STRING_SIZE+1]` (`BACKEND_STRING_SIZE == 5`) filled via `sscanf(backend, "/local/domain/%d/backend/%" STR(BACKEND_STRING_SIZE) "[a-z]/%*d/%*d", &disk->backend_domid, backend_type)`. The `%5[a-z]` width prevents buffer overflow on `backend_type`, but (1) `sscanf` return value is unchecked so `backend_type` remains uninitialized on mismatch, causing out-of-bounds read/UB in `strcmp` (lines 59-64) and leaving `disk->backend_domid` uninitialized/0; (2) `[a-z]` rejects digits, so `"vbd3"` is truncated to `"vbd"` and misclassified as `LIBXL_DISK_BACKEND_PHY` instead of `LIBXL_DISK_BACKEND_TAP`; (3) `%d` into `libxl_domid` (`uint32_t`) accepts negative or overflowing decimal values from guest-controlled `backend` string.
- Checked `libxl_evenable_disk_eject` (line 101): `int devid = libxl__device_disk_dev_number(vdev, NULL, NULL)` is not checked for `devid < 0` before formatting into xenstore paths.
- Checked `libxl_device_disk_getinfo` (lines 815-820): `strtoul(val, NULL, 10)` on guest-writable `state`, `event-channel`, `ring-ref` nodes assigned to `int` fields (`diskinfo->state`, `evtch`, `rref`). These fields are informational display values only (printed by `xl block-list`) and not used as sizes, indices, or xenstore paths.
- Checked `query_fdsets_find_fdset` (lines 861-897): `i` and `j` loop over `libxl__json_array_get`, which checks `i >= array->count` safely. On line 894, `libxl__json_object_get_integer(fdset_id)` returns `long long` truncated to `int` without verifying `0 <= val <= INT_MAX`; a negative value is treated by callers as a libxl error code (and `-17 == ERROR_NOTFOUND` skips `remove-fd` or triggers retry), while a positive truncated value is echoed only back to the stubdom's own QMP socket (`remove-fd` or `/dev/fdset/%d`).
- Checked `device_disk_add` (lines 295-536) and `libxl__disk_from_xenstore` (lines 545-722): no guest-controlled sizes, counts, or indices.
- Leads produced: **X44-0219-01**, **X44-0219-02**.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `libxl_disk.c:1-1442`:
  - `disks[i]` in `libxl_cdrom_insert` (lines 1012-1019): `i` bounded by `num` from dom0-only `/libxl` xenstore list.
  - `flexarray` iteration inside `query_fdsets_find_fdset` (lines 861, 877): sequential loop indices `0..count-1`, not guest-chosen indices.
  - Userspace dom0 toolstack (`libxl`) does not use Xen hypervisor `array_index_nospec()` macros; no guest-chosen index into a dom0 array exists in this chunk.
- Leads produced: none.

## (c) Guest memory read twice (double fetch) / unchecked handles
- Userspace `libxl` does not access guest RAM via `copy_from_guest`/`copy_to_guest`; its cross-boundary data arrives over XenStore reads and QMP JSON messages.
- Checked XenStore TOCTOU / double-read patterns across `libxl_disk.c:1-1442`:
  - `disk_eject_xswatch_callback` (lines 30-58) reads `wpath` (`eject`) and `evg->be_ptr_path` (`backend`) outside any transaction, and `libxl_evenable_disk_eject` (lines 108-117) reads `dev` and sets `evg->be_ptr_path` under the guest-writable frontend directory (`libxl__domain_device_frontend_path`) instead of the dom0-only `/libxl` directory (`libxl__domain_device_libxl_path`). Because the frontend directory is writable by the guest (or stubdom), both `dev` (raced after `libxl_domain_unpause` in `xl`) and `backend` (rewritten at any time before writing `eject`) are attacker-controlled.
  - `libxl_cdrom_insert` (line 1003), `cdrom_insert_qmp_connected` (line 1101), and `cdrom_insert_ejected` (lines 1397, 1432) re-read `libxl_get_stubdom_id(CTX, cis->domid)`, which reads `/local/domain/<domid>/image/device-model-domid`. Verified in `libxl_create.c:871` and `libxl_dm.c:2173` that `/local/domain/<domid>` has `roperm` (`0:NONE, domid:READ`), so the guest cannot modify `image/device-model-domid`.
- Leads produced: **X44-0219-01**.

## (d) Locking, RCU, races with domain teardown, and use-after-free
- Checked `CTX_LOCK`/`CTX_UNLOCK` in `libxl_evenable_disk_eject` (lines 85, 124, 131), `libxl__evdisable_disk_eject` (lines 137, 148), and `libxl__lock_domain_userdata` in `device_disk_add` (lines 332, 530) and `cdrom_insert_ejected` (lines 1346, 1427): all lock/unlock pairs are balanced across all return paths (`ctx->lock` is recursive, initialized at `libxl.c:78`).
- Checked async state machine lifetimes and teardown races in `libxl_cdrom_insert` (`libxl__cdrom_insert_state *cis`, lines 904-1442, with `cdrom_insert_timout`/`cdrom_insert_done` at lines 1601-1624):
  - `cdrom_insert_lock_acquired` (lines 1054-1056) arms `cis->time` for `LIBXL_HOTPLUG_TIMEOUT` (40 s), firing `cdrom_insert_timout` -> `cdrom_insert_done`.
  - For stubdom guests, `cdrom_insert_stubdom_ejected` (lines 1197-1202) starts async `libxl__initiate_device_generic_remove(egc, &cis->aodev)` and `cdrom_insert_stubdom_disk_remove_cb` (lines 1223-1226) starts async `libxl__device_disk_add(egc, stubdomid, cis->disk, &cis->aodev)` — both embed active `libxl__ev_devstate` (`backend_ds`, containing `xswait` watch + timeout), `aodev->xswait`, `aodev->timeout`, and `aodev->aes` (hotplug script child + timeout) inside `cis->aodev`, which lives in `cis` (allocated on `ao->gc`).
  - `cdrom_insert_done` (lines 1611-1624) deregisters `cis->time`, `cis->retry_timer`, `cis->qmp`, and `cis->qmp_lock`, and immediately calls `libxl__ao_complete(egc, cis->ao, rc)` — which destroys `ao` and runs `libxl__free_all(&ao->gc)`, freeing `cis` — **without canceling or waiting for an in-flight `cis->aodev`**.
  - A compromised stubdom can delay initial QMP replies (`query-version`, `eject`, `query-fdsets`, `remove-fd`) to ~38-39 s and then complete them so `cis->time` expires while `cis->aodev` is waiting in `libxl__initiate_device_generic_remove` (10 s `LIBXL_DESTROY_TIMEOUT`) or `libxl__device_disk_add` (10 s `LIBXL_INIT_TIMEOUT` / 40 s hotplug script). When `cis->time` fires, `cis` and `ao` are freed while `cis->aodev.backend_ds.w.time_ev` (still linked on `CTX->etimes`) and `cis->aodev.backend_ds.w.watch_ev` (still referenced in `CTX->watch_slots[]`), plus `aodev->aes`/`aodev->xswait`, remain live. Subsequent watch events, timer ticks, or `libxl__ao_inprogress` / `libxl_ctx_free` access freed `cis`/`ao` memory (use-after-free and double `libxl__ao_complete` / assertion crash in dom0 libxl/virtxend).
- Checked `libxl_evenable_disk_eject` error-path watch slot corruption (lines 90-133): `evg` is zero-initialized (`memset(evg, 0, sizeof(*evg))`) without calling `libxl__ev_xswatch_init(&evg->watch)`, leaving `evg->watch.slotnum == 0` (`>= 0`, which `libxl__ev_xswatch_isregistered` treats as registered). If `libxl_evenable_disk_eject` jumps to `out:` before `libxl__ev_xswatch_register` succeeds (e.g., line 115 or line 121), `libxl__evdisable_disk_eject` calls `libxl__ev_xswatch_deregister(gc, &evg->watch)`, which passes `w->path == NULL` to `xs_unwatch` (`strlen(NULL)` segfault) and frees `CTX->watch_slots[0]` belonging to an unrelated active watch (such as `ctx->death_watch`).
- Leads produced: **X44-0219-03**, **X44-0219-04**.

## (e) Reference counts / resource leaks on error paths
- Checked `disk_eject_xswatch_callback` (lines 41-53): `ev = NEW_EVENT(egc, DISK_EJECT, ...)` allocates `ev` with `NOGC` (`libxl__zalloc(NOGC, sizeof(*ev))`), then lines 45-53 return early without calling `libxl_event_free(CTX, ev)` when `libxl__xs_read_checked` fails or `backend == NULL`. A guest owning `device/vbd/<devid>/` can delete `backend` and repeatedly write `"eject"` to `eject` to leak one `libxl_event` per write in dom0's monitor process.
- Checked `libxl__disk_from_xenstore` (line 593-599): `tmp = xs_read(..., "colo-port", &len)` is not `free()`d after `atoi(tmp)` (dom0-only path, COLO only; noted as minor non-security bug).
- Checked `libxl_vdev_to_device_disk` (lines 768-775): missing `GC_FREE` on early `return ERROR_INVAL` and `return rc` (dom0-only error paths).
- Checked `libxl_device_disk_getinfo` (lines 828-830): `out:` frees `diskinfo->backend` without setting it to `NULL` and omits `GC_FREE` (only reachable if dom0-only `/libxl` backend path fails `libxl__backendpath_parse_domid`).
- Checked `cdrom_insert_ejected` (lines 1402-1420): `qmp->payload_fd` is closed in `cdrom_insert_done` (line 1620) if `libxl__ev_qmp_send` fails, and closed in `cdrom_insert_addfd_cb` (line 1461) on normal callback.
- Leads produced: **X44-0219-02** (includes the `NEW_EVENT` leak in `disk_eject_xswatch_callback`).

## (f) Error paths that leave state half-updated
- Checked `libxl_evenable_disk_eject` (lines 90-133): `evg` is inserted into `CTX->disk_eject_evgens` at line 94 with `evg->watch.slotnum == 0` (missing `libxl__ev_xswatch_init`); any error before watch registration leaves `out:` calling `libxl__evdisable_disk_eject` -> `libxl__ev_xswatch_deregister` on slot 0 with `path == NULL`. Covered under **X44-0219-04**.
- Checked `device_disk_add` (lines 507-520): `libxl__set_domain_configuration` is called inside the xenstore transaction retry loop before `libxl__device_generic_add` (whose return value is unchecked at line 512) and `libxl__xs_transaction_commit`. If commit fails, userdata JSON may hold the added disk; dom0-only inputs only.
- Checked `cdrom_insert_ejected` (lines 1372-1420): xenstore backend/`/libxl` nodes are updated before `libxl__ev_qmp_send("add-fd")`, and if `add-fd` fails, xenstore remains updated (expected rollback omission for dom0 CD-ROM insert failure, not a cross-boundary security break).
- Checked `cdrom_insert_stubdom_ejected` / `cdrom_insert_stubdom_disk_remove_cb`: timeout during `aodev` leaves `cis->aodev` active after `ao` completion. Covered under **X44-0219-03**.
- Leads produced: **X44-0219-03**, **X44-0219-04**.

## (g) Hypercall continuations and preemption / unbounded work
- Userspace `libxl` has no hypercall continuations.
- Checked loops for unbounded work driven by untrusted inputs:
  - `query_fdsets_find_fdset` (lines 861-897): loops over JSON arrays parsed from a single stubdom QMP reply, bounded by the JSON message size in `libxl_qmp.c`.
  - `cdrom_insert_stubdom_parse_fdset` (lines 1295-1301): 200 ms retry loop on `ERROR_NOTFOUND` is bounded by the 40 s `cis->time` timer.
  - `device_disk_add` (lines 348-520) and `cdrom_insert_ejected` (lines 1357-1381): XenStore transaction retry loops touch only dom0-owned `/libxl` and backend paths (`backend_domid` is dom0 unless a storage driver domain is configured; driver domain contesting its own backend path is standard xenstore transaction retry).
- Leads produced: none.

## (h) Checks that exist only as `ASSERT()` / `BUG()` / `assert()` paths a guest can reach
- Checked every `assert()` in `libxl_disk.c:1-1442`:
  - `device_disk_add` lines 353, 395, 403, 415, 434: invariants derived solely from trusted dom0 `disk->backend` and `libxl__device_from_disk`.
  - `cdrom_insert_stubdom_query_fdset_rm` (line 1123), `cdrom_insert_stubdom_parse_fdset_rm` (line 1149), `cdrom_insert_stubdom_query_fdset` (line 1265), `cdrom_insert_stubdom_parse_fdset` (line 1291): `assert(cis->dm_ver == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN)` — guaranteed because `cdrom_insert_lock_acquired` line 1063 only enters the QMP chain when `cis->dm_ver == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`.
  - `cdrom_insert_ejected` line 1401: `assert(qmp->payload_fd == -1)` — initialized to `-1` at line 983 and only set once per `cdrom_insert_ejected` call.
  - Indirect `assert()` via **X44-0219-03**: when `cis->time` fires while `cis->aodev` is active, `libxl__ao_complete` sets `ao->magic = LIBXL__AO_MAGIC_DESTROYED` and frees `ao`/`cis`; any later `aodev` callback hits `assert(ao->magic == LIBXL__AO_MAGIC)` or `assert(!ao->complete)` (or crashes on freed memory) in `libxl_event.c:2059, 2068-2069` even in release builds (libxl uses standard `<assert.h>` without `-DNDEBUG`).
- Leads produced: **X44-0219-03** (secondary consequence).

## (i) Data copied to a guest that wasn't fully initialised
- Checked all XenStore writes to guest-readable paths (`device_disk_add` lines 479-515, `cdrom_insert_ejected` lines 1352-1376): all written values are formatted strings from initialized config fields or string literals.
- Checked `disk_eject_xswatch_callback` (lines 27, 41-78): `ev` is zero-allocated via `NEW_EVENT` (`libxl__zalloc`), `backend_type` is an uninitialized stack array read locally in dom0 (not copied to guest, but causes UB/OOB read in dom0 `strcmp`, see **X44-0219-02**).
- Leads produced: **X44-0219-02**.

## (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Not applicable to userspace 64-bit dom0 `libxl_disk.c` for hypercall compat; checked PV vs HVM vs PVH vs stubdom differences:
  - `libxl_evenable_disk_eject` (lines 96-99): switches `domid` to stubdom id when present, meaning for stubdom HVM guests the attacker owning the frontend path is the stub domain rather than the HVM guest; for non-stubdom HVM guests it is the HVM guest itself.
  - `libxl_cdrom_insert` (lines 990, 1003-1009): HVM-only (`LIBXL_DOMAIN_TYPE_HVM`), and the `cis->aodev` remove/add path (**X44-0219-03**) is specific to HVM guests with a Linux QEMU stub domain (`libxl_get_stubdom_id != 0` and `dm_ver == QEMU_XEN`), which is the exact configuration Qubes OS uses for HVM qubes.
- Leads produced: **X44-0219-01**, **X44-0219-03**.

## (k) XSM checks
- `libxl` runs in dom0 as the privileged toolstack and does not execute hypervisor `xsm_*` checks; privilege isolation here is enforced by XenStore node permissions (`noperm` `/libxl` vs `frontend_perms` `/local/domain/<id>/device/vbd/<devid>`). The violation of that XenStore trust boundary in `libxl_evenable_disk_eject` is recorded as **X44-0219-01**.
- Leads produced: **X44-0219-01**.

## (l) Chunk's own XSA history
- `xsa-history.tsv` lists **XSA-403** (`54d8f27d0477`, "tools/libxl: report trusted backend status to frontends"), which added `libxl_defbool_setdefault(&disk->trusted, true)` (`libxl_disk.c:165`) and wrote `"trusted"` to the frontend (`libxl_disk.c:487-488`). Checked `device_disk_add`: `"trusted"` is written accurately from `disk->trusted` (`"1"`/`"0"`); Qubes also patches libvirt (`0014-libxl-set-net-disk-trusted-parameter-based-on-backen.patch`) to set `trusted=false` for non-dom0 backends. The XSA-403 fix in `libxl_disk.c` is intact.
- Historically, **XSA-175** (`e4dccc73a36f`) and **XSA-178** (`c69871a2fb26`, `62b4d4769ca3`) also patched `tools/libxl/libxl.c` before disk code was split into `libxl_disk.c`, moving `be_ptr_path` and `dev` reads in `libxl_evenable_disk_eject` to `/libxl`; commit `43a858403e9d` regressed both fixes back to `libxl__domain_device_frontend_path`. That regression is still unfixed in both `r44` and newest upstream Xen `119f9b8f47`, and is recorded as **X44-0219-01** (duplicate of prior lab finding `EXP-U29-01` / `XEN-KITS-libxl-eject`).
- Leads produced: **X44-0219-01**.
