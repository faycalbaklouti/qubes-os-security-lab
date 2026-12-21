# Bug-Class Checklist — X43-0069 (`tools/libs/light/libxl_dm.c:1-1167`, tree `r43`)

Scope reviewed: `tools/libs/light/libxl_dm.c` lines 1-1167 (22 functions, all `built=yes` in `r43`).

## a. Sizes, counts, and indices from a guest
- Checked all 22 functions in `tools/libs/light/libxl_dm.c:1-1167` for any guest-, stubdom-, or driver-domain-controlled size, count, or index. No external untrusted input reaches any function in this range; all callers pass dom0 toolstack structures or host firmware data.
- Checked internal arithmetic and bounds handling anyway:
  - `DEFINE_USERLOOKUP_HELPER` (`libxl_dm.c:93-107`, instantiated at `117-118`): `buf_size` starts from `sysconf(_SC_GETPW_R_SIZE_MAX)` (fallback `2048` if `< 0`), increments by `128` on `ERANGE`, and reallocates with `libxl__realloc`.
  - `libxl__domain_get_device_model_uid` (`libxl_dm.c:201,220-221,271`): adds dom0 `guest_domid` (`< DOMID_FIRST_RESERVED`) to dom0 `user_base->pw_uid`, checks `getpwuid` clash (`202-217`) and `intended_uid == 0` (`261`).
  - `libxl__xc_device_get_rdm` (`libxl_dm.c:361-375`): allocates `*xrdm` with overflow-checked `GCNEW_ARRAY(*xrdm, *nr_entries)` using host firmware count from `xc_reserved_device_memory_map`.
  - `overlaps_rdm` (`libxl_dm.c:392-396`), `add_rdm_entry` (`libxl_dm.c:402-408`), and `libxl__domain_device_construct_rdm` (`libxl_dm.c:476-615`): checked `rdm_start` 2 MiB alignment rounding (`582-584`) and `dom->lowmem_end - rdm_start` subtraction (`591`, guarded by `overlaps_rdm(0, dom->lowmem_end, rdm_start, rdm_size)` ensuring `rdm_start < dom->lowmem_end`); checked `highmem_end - (1ULL << 32)` (`613`, guarded by `if (highmem_end)` where non-zero `highmem_end > 4G`).
  - `libxl__dm_vnc` (`660`), `dm_sdl` (`671`), `dm_keymap` (`681`): all guard `guest_config->vfbs[0]` with `guest_config->num_vfbs > 0`.
  - `libxl__build_device_model_args_old` (`libxl_dm.c:811-815,877-899`): loops over dom0 `num_nics` and converts `video_memkb` via `libxl__sizekb_to_mb`.
  - `libxl__pre_open_qmp_socket` (`libxl_dm.c:1138`): validates `sun_path` length via `libxl__prepare_sockaddr_un` (`libxl_utils.c:1253`).
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing sites (`xrdm[i]` at `479-480`, `xrdm[n]` at `526,541-542`, `d_config->pcidevs[i]` at `489-492,505,533,543`, `d_config->rdms[j]`/`[i]` at `405-407,525,532,569-570,605-606,619-625,631`, `guest_config->vfbs[0]` at `661,672,682`, `nics[i]` at `878-893`, `b_info->extra*[i]` at `929-942`).
- This chunk is dom0 userspace toolstack code (`libxl`), not hypervisor code, and no index comes from a guest, stub domain, or driver domain.
- Leads: none.

## c. Guest memory read twice (double fetch) / unchecked guest handles
- Checked lines 1-1167 for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, xenstore reads (`xs_*`/`libxl__xs_*`), or QMP reads. None exist in this line range.
- Checked the two-pass `xc_reserved_device_memory_map` call in `libxl__xc_device_get_rdm` (`362,374`): reads Xen's static boot-time ACPI/IOMMU RDM tables rather than guest memory, and checks `if (r)` on the second pass (`376`).
- Leads: none.

## d. Locking, RCU, races with vCPU or domain teardown, use after free
- Checked all 22 functions for lock usage, asynchronous callbacks, shared mutable state, and pointer/allocation lifetimes:
  - No locks or RCU primitives are used in lines 1-1167; all functions execute synchronously inside a dom0 `libxl__gc` frame.
  - `libxl__create_qemu_logfile` (`51-64`): allocates `logfile` via `libxl_create_logfile` and frees it on both error (`58`) and success (`62`).
  - `DEFINE_USERLOOKUP_HELPER` (`102`): allocates scratch `buf` on `gc`; caller's `resultbuf` stays in scope within the same `gc`.
  - `libxl__domain_get_device_model_uid` (`269-271`): verified callers (`libxl_dm.c:2042,3005`) consume `state->dm_runas` and `state->dm_kill_uid` within the same `libxl__spawn_local_dm` `gc` frame.
  - `add_rdm_entry` (`402-403`): allocates `d_config->rdms` with `NOGC` so it outlives the local `gc` until `libxl_domain_config_dispose`.
  - `libxl__pre_open_qmp_socket` (`1130-1158`): unlinks and binds `/var/run/xen/qmp-libxl-<domid>` in root-owned dom0 runtime dir (`libxl__run_dir_path()`); no untrusted processes share dom0, and Qubes HVM defaults use stubdom vchan QMP proxy instead.
- Leads: none.

## e. Reference counts and resource leaks on error paths
- Hypervisor page/domain/grant refcounts do not appear in this userspace libxl chunk.
- Checked file descriptor and memory cleanup on every error path:
  - `libxl__create_qemu_logfile` (`52,56-60`): returns immediately if `libxl_create_logfile` fails; frees `logfile` if `open` fails.
  - `libxl__build_device_model_args_old` (`872-875`): frees `s` from `libxl_bitmap_to_hex_string` immediately after copying into GC memory.
  - `libxl__pre_open_qmp_socket` (`1133-1166`): closes `fd` at `out:` whenever `rc != 0 && fd >= 0`.
- Leads: none.

## f. Error paths that leave state half-updated
- Checked output-parameter and state mutation on every error path:
  - `libxl__domain_get_device_model_uid` (`258-274`): updates `state->dm_runas` and `state->dm_kill_uid` only when `!rc && user` after the root-UID check.
  - `libxl__get_reaper_uid` (`303-316`): writes `*reaper_uid` only when `!rc` after the root-UID check.
  - `libxl__xc_device_get_rdm` (`380-384`): resets `*nr_entries = 0` and `*xrdm = NULL` on error; when the first hypercall returns 0 (`366`), `*nr_entries` is 0 and callers initialize `xrdm = NULL` and guard on `if (!nr_entries)`.
  - `libxl__domain_device_construct_rdm` (`568-638`): strict RDM conflict at `619-622` returns `ERROR_FAIL` after lowmem/highmem adjustment and `d_config->rdms` append, upon which `libxl__build_hvm` aborts domain build and disposes `d_config`.
  - `libxl__pre_open_qmp_socket` (`1153-1166`): writes `*fd_r` only on `rc == 0`; if `listen()` fails after `bind()`, the empty socket node at `/var/run/xen/qmp-libxl-<domid>` remains until next remove/destroy (dom0-only).
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all hypercall invocations in lines 1-1167: only `xc_reserved_device_memory_map` in `libxl__xc_device_get_rdm` (`362,374`), invoked from dom0 on host firmware RDM tables. No guest-controlled counters or hypercall continuations exist in this chunk.
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, `assert()`, `abort()`
- Checked all assertion and abort sites in lines 1-1167:
  - `libxl_dm.c:364`: `assert(r <= 0)` on `xc_reserved_device_memory_map` return value.
  - `libxl_dm.c:474,502`: `assert(xrdm)` after `nr_entries > 0` allocation in `libxl__xc_device_get_rdm`.
  - `libxl_dm.c:705`: `assert(state->dm_monitor_fd == -1)` in `libxl__build_device_model_args_old`.
  - `libxl_dm.c:945`: `abort()` on invalid `b_info->type` in `libxl__build_device_model_args_old`.
  - `libxl_dm.c:1049,1118`: `abort()` on invalid `colo_mode` in `qemu_disk_scsi_drive_string` and `qemu_disk_ide_drive_string` (callers assign only valid `LIBXL__COLO_*` enum values at `1956-1963`).
  - `libxl_dm.c:1067`: `assert(disk->readwrite)` in `qemu_disk_ide_drive_string` (checked by caller at `1965` and `2000`).
- None is reachable with attacker-controlled inputs.
- Leads: none.

## i. Data copied to a guest without full initialisation
- Checked all output structures written in lines 1-1167 (`d_config->rdms` at `405-407`, `struct sockaddr_un` via `libxl__prepare_sockaddr_un` `memset` at `libxl_utils.c:1258`, `struct passwd` from `getpwnam_r`/`getpwuid_r`). None of these structures are copied to a guest.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- No 32-bit compat layer or vCPU state access exists in lines 1-1167.
- Checked PV/HVM/PVH branching in `libxl__dm_vnc` (`658`), `dm_sdl` (`669`), `dm_keymap` (`679`), `libxl__build_device_model_args_old` (`773,932`), and `libxl__domain_device_construct_rdm` (called only from `libxl__build_hvm`). All operate solely on dom0 configuration.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Userspace dom0 toolstack code (`libxl`); no XSM permission checks apply here and no stub domain or driver domain invokes these functions.
- Leads: none.

## l. Chunk's own XSA history (`XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, `XSA-443`)
- Checked all six historical XSAs listed in `xsa-history.tsv` for `tools/libs/light/libxl_dm.c` against lines 1-1167:
  - `XSA-119` (`91b0ae9db33f`): disabling default QEMU VNC/SDL backends when unconfigured -> checked `libxl__build_device_model_args_old` (`750-758,916-918`), passes `-nographic` when `!vnc && !sdl` (QEMU-traditional is unused in Qubes 4.3 and removed in `r44`).
  - `XSA-142` (`fa30003c1357`) and `XSA-266` (`724e5aa31b58`, `dd64d3c41a2d`): preserving `readonly=on` for SCSI disks and rejecting read-only IDE disks -> checked `qemu_disk_scsi_drive_string` (`1012-1013` sets `readonly=%s` in `common` used across `NONE`/`PRIMARY`/`SECONDARY`), `qemu_disk_ide_drive_string` (`1067` `assert(disk->readwrite)`), and caller `libxl__build_device_model_args_new` (`1965` Qubes patch 1008 routes `!readwrite` disks to SCSI; `2000` rejects `!readwrite` IDE).
  - `XSA-180` (`b0d409d9c494`): `libxl__set_qemu_env_for_xsa_180` (`648-653`) sets `XEN_QEMU_CONSOLE_LIMIT=1048576` when unset in dom0 env; checked upstream commit `15bbbecad5` (present in `r44`), which removed this helper because QEMU 4.18+ dropped the bodge. Under Qubes 4.3 defaults, QEMU runs in a stubdom (console handled by `xenconsoled`), not as a dom0 QEMU process.
  - `XSA-258` (`d8f65e68a7c1`): explicit disk format to prevent QEMU image format probing -> checked `qemu_disk_scsi_drive_string` (`1022,1030,1041,1043`) and `qemu_disk_ide_drive_string` (`1072,1089,1110,1112`), both of which emit explicit `format=` / `driver=` options (`host_device` in stubdom mode).
  - `XSA-443` (`1f762642d2ca`): exporting `userlookup_helper_getpwnam` and `userlookup_helper_getpwuid` (`82-118`) for restricted bootloader mode -> checked `ERANGE` reallocation loop and error returns; operates only on dom0 `/etc/passwd`.
- Leads: none.
