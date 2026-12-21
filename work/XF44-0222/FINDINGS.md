# Findings — Chunk X44-0222

No leads.

## Why the bug-class pass found nothing

All 12 functions in `tools/libs/light/libxl_dm.c:917-2391` (`libxl__build_device_model_args_new`, `libxl__build_device_model_args`, `libxl__dm_vifs_from_hvm_guest_config`, `libxl__vfb_and_vkb_from_hvm_guest_config`, `libxl__write_stub_dmargs`, `libxl__store_libxl_entry`, `dmss_init`, `dmss_dispose`, `libxl__stub_dm_name`, `libxl__spawn_stub_dm`, `spawn_stub_pcis_dm`, and `spawn_stub_launch_dm`) run strictly in trusted dom0 during domain creation before either the guest domain or its stub domain is unpaused.

1. **Reachability check against `scope.tsv`**: `scope.tsv` classifies `tools/libs/light/libxl_dm.c` as class `G` because other functions later in the file read stubdom-writable XenStore state (`stubdom_xswait_cb` at line 2605) and QMP JSON replies (`device_model_qmp_cb` and `device_model_postconfig_*` at lines 3088–3353). Within chunk `X44-0222` (lines 917–2391), none of those paths execute:
   - Every XenStore node read inside this chunk (`/local/domain/<guest_domid>/vm` at line 1930, `/local/domain/<guest_domid>/name` via `libxl__domid_to_name` at line 2072 and `libxl_domid_to_name` at line 2329) is owned by dom0 with read-only permissions for the guest (`libxl_create.c:871,881-882`).
   - The `libxl__device_disk_find_local_path()` call at line 1665 (which reads `<backend>/physical-device-path` in `libxl_disk.c:1718`) is skipped whenever `device_model_stubdomain=true` (line 1646, Qubes default for HVM), and `libxl_disk.c:1669` also refuses driver-domain disks (`disk->backend_domname != NULL`).
   - The only non-dom0-influenced value entering any function in this chunk is the `ret` completion code passed to `spawn_stub_pcis_dm()` (line 2233) after `libxl__add_disks()` attaches disks to the paused stub domain (a driver-domain block backend could fail or time out attachment). That error path cleanly logs and propagates `ret` through `spawn_stubdom_pvqemu_cb()` -> `stubdom_xswait_cb()` -> `sdss->callback()`, with no corruption, panic, or privilege leak.
2. **XSA history and Qubes patches**: All six historical XSAs touching `libxl_dm.c` (XSA-119, XSA-142, XSA-180, XSA-258, XSA-266, XSA-443) were verified intact across this range, including the Qubes patches (`0603`, `0606`, `0616`, `1003`, `1006`, `1008`, `1012`, `1202`): read-only non-CDROM disks are forced onto SCSI with `readonly=on`, default VNC/SDL displays remain disabled (`-display none`, `-vnc none`), stubdom `dm-argv` and `DEVICE_MODEL_XS_PATH` permissions properly isolate dom0/stubdom/guest, and `xc_domain_set_target`/`xs_set_target` restrict stubdom privileges to `guest_domid`.
3. **Dom0-only minor bugs noted (outside threat model, not leads)**:
   - `libxl_dm.c:1544`: `*dm_state_fd = open(state->saved_state, O_RDONLY)` is not checked for `< 0` (non-stubdom save-restore only).
   - `libxl_dm.c:1678`: CDROM limit check uses `if (disk > 4)` instead of `disk >= 4`, allowing `disk == 4` to emit `bus=ide.2,unit=0` despite the log message stating only the first 4 disks are supported (dom0 config only).
   - `libxl_dm.c:2167-2219`: several XenStore write / `libxl__write_stub_dmargs` / `xs_set_target` / transaction error returns in `libxl__spawn_stub_dm()` are ignored (dom0-only setup before guest/stubdom unpause).
   - `libxl_dm.c:2329`: `libxl_domid_to_name(ctx, guest_domid)` leaks a heap-allocated string in `spawn_stub_launch_dm()` (should use GC-managed `libxl__domid_to_name(gc, guest_domid)` as at line 2072).
   - `libxl_dm.c:2367`: `need_qemu = libxl__need_xenpv_qemu(gc, &sdss->dm_config)` does not check for negative error returns before testing `if (need_qemu)` at line 2371 (Qubes patch `0616` removed `1 ||` without adding the `< 0` check present in `qmp_proxy_spawn_outcome` at line 2508).
