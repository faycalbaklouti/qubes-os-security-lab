# Findings — X43-0069 (`tools/libs/light/libxl_dm.c:1-1167`, tree `r43`)

No leads.

## Why the bug-class pass found nothing

Every one of the 22 functions in `tools/libs/light/libxl_dm.c:1-1167` is a dom0-only helper invoked by the trusted toolstack (`libxl`) during domain creation, device-model argument/environment construction, or local device-model teardown. None of these 22 functions reads xenstore nodes, QMP replies, shared rings, or any other data controlled by an HVM/PVH qube, a stub domain, or a driver domain:

- Path, logfile, and environment helpers (`libxl_tapif_script`, `libxl__device_model_savefile`, `qemu_xen_path`, `libxl__create_qemu_logfile`, `libxl__domain_device_model`, `libxl__set_qemu_env_for_xsa_180`) consume only compile-time constants, dom0 environment variables, or dom0-owned domain names and IDs.
- UID lookup helpers (`userlookup_helper_getpwnam`, `userlookup_helper_getpwuid`, `libxl__domain_get_device_model_uid`, `libxl__get_reaper_uid`) query dom0's `/etc/passwd` for dom0-configured usernames or `LIBXL_QEMU_USER_*` constants, with proper `ERANGE` buffer growth, UID-clash checks, and root-UID (`0`) rejection.
- RDM construction helpers (`libxl__xc_device_get_rdm`, `overlaps_rdm`, `add_rdm_entry`, `libxl__domain_device_construct_rdm`) operate solely on dom0 `libxl_domain_config` / `xc_dom_image` memory bounds and host firmware ACPI/IOMMU RDM tables returned by Xen via `xc_reserved_device_memory_map`.
- Display, disk-drive, and legacy argument helpers (`libxl__dm_vnc`, `dm_sdl`, `dm_keymap`, `libxl__build_device_model_args_old`, `dm_spice_options`, `qemu_disk_scsi_drive_string`, `qemu_disk_ide_drive_string`) read only dom0 `guest_config` fields, preserve the historical XSA-119/XSA-142/XSA-258/XSA-266 invariants (`readonly=on` on read-only SCSI disks, explicit `format=`/`driver=` strings, `assert(disk->readwrite)` on IDE), and two of them (`libxl__build_device_model_args_old` for `qemu-xen-traditional`, `dm_spice_options` for SPICE) are not reached under Qubes OS 4.3 defaults.
- `libxl__pre_open_qmp_socket` creates `/var/run/xen/qmp-libxl-<domid>` inside dom0's root-owned runtime directory only when spawning a local deprivileged `qemu-xen` process (`dm_restrict=true`, whereas Qubes HVM defaults use a Linux stubdomain with vchan QMP proxy), validates `sun_path` length via `libxl__prepare_sockaddr_un`, and closes `fd` on every error path.

## Reachability note check (`scope.tsv`)

`scope.tsv` classifies `tools/libs/light/libxl_dm.c` as class `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*. That note applies to the remainder of `libxl_dm.c` (lines 1168-3883, which contain the `libxl__xs_read*` calls at lines 2174, 3016, 3568, 3844, 3850 and QMP/xenstore spawn and teardown paths), **not** to chunk `X43-0069` (`libxl_dm.c:1-1167`), which contains zero xenstore reads, zero QMP reads, and zero untrusted inputs.

## Comparison with `r44` (Xen 4.22.0)

Between `r43` and `r44`, lines 1-1167 differ only in three dom0-only changes: `r44` removes `libxl__build_device_model_args_old` (qemu-xen-traditional support dropped), removes `libxl__set_qemu_env_for_xsa_180` (commit `15bbbecad5`, since QEMU 4.18+ dropped the bodge), and adds `PATH` lookup in `libxl__domain_device_model` for non-absolute `QEMU_XEN_PATH`. None of those differences introduces a defect in `r43`.
