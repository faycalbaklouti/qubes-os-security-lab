# Findings — X44-0221 (`tools/libs/light/libxl_dm.c:1-916`, tree `r44`)

No leads.

## Why the bug-class pass found nothing

Every one of the 20 functions in `tools/libs/light/libxl_dm.c:1-916` is a dom0-only `libxl` setup/configuration helper executed by the trusted dom0 toolstack (`libxl`) prior to or alongside device-model launch or cleanup:

- Path, logfile, and QMP socket helpers (`libxl_tapif_script`, `libxl__device_model_savefile`, `qemu_xen_path`, `libxl__create_qemu_logfile`, `libxl__domain_device_model`, `libxl__pre_open_qmp_socket`) operate solely on compile-time constants, dom0 `PATH`, Xen-assigned `domid`, and dom0 `guest_config` strings, with proper error handling and fd/memory cleanup.
- UID lookup helpers (`userlookup_helper_getpwnam`, `userlookup_helper_getpwuid`, `libxl__domain_get_device_model_uid`, `libxl__get_reaper_uid`) query dom0 `/etc/passwd` using reentrant `getpwnam_r`/`getpwuid_r` with dynamic `ERANGE` resizing and reject UID 0 (`root`) and UID collisions.
- RDM construction helpers (`libxl__xc_device_get_rdm`, `overlaps_rdm`, `add_rdm_entry`, `libxl__domain_device_construct_rdm`) run during `libxl__build_hvm` before guest execution using dom0 domain config and hypervisor-reported ACPI RDM entries (`XENMEM_reserved_device_memory_map`).
- Display and disk argument helpers (`libxl__dm_vnc`, `dm_sdl`, `dm_keymap`, `dm_spice_options`, `qemu_disk_scsi_drive_string`, `qemu_disk_ide_drive_string`) format QEMU arguments purely from dom0 `guest_config` and preserve the `XSA-142`/`XSA-266`/`XSA-258` invariants (`readonly=` always emitted for SCSI, `assert(disk->readwrite)` for IDE, explicit disk image format always passed).

Note on `scope.tsv`: `tools/libs/light/libxl_dm.c` is classified as `G` at the file level because later chunks (`X44-0222` and `X44-0223`, lines 917-3838) read xenstore nodes writable by guests/stubdomains/driver domains and process QMP replies. Chunk `X44-0221` (lines 1-916) contains no xenstore reads, no QMP parsing, and no untrusted inputs from an HVM/PVH qube, stub domain, or driver domain.

## Comparison with `r43`

Diffing `r43/tools/libs/light/libxl_dm.c` against `r44/tools/libs/light/libxl_dm.c` over the corresponding region shows two upstream changes in `r44`:
1. `libxl__domain_device_model` (`r44` lines 319-376) dropped `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` and added `PATH` lookup when `QEMU_XEN_PATH` is non-absolute (`f628129170` / `19ab8356ab`), using reentrant `strtok_r` on a `libxl__strdup` copy.
2. `libxl__set_qemu_env_for_xsa_180` and `libxl__build_device_model_args_old` were removed with `qemu-traditional`.

No security defect was introduced or missed in `r44` lines 1-916.
