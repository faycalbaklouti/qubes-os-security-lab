# Bug-Class Checklist — X44-0221 (`tools/libs/light/libxl_dm.c:1-916`, tree `r44`)

Scope note verification: `scope.tsv` marks `tools/libs/light/libxl_dm.c` as class `G` because the file as a whole reads xenstore nodes writable by guests/stubdomains/driver domains and QMP replies. Within chunk `X44-0221` (lines 1-916, 20 functions), none of the 20 functions read xenstore, QMP, or any guest-controlled memory or parameters: every function in lines 1-916 is a dom0 toolstack helper operating exclusively on dom0 domain configuration (`guest_config` / `d_config`), dom0 `/etc/passwd`, dom0 environment (`PATH`), Xen-assigned `domid`, and hypervisor-reported ACPI RDM maps (`XENMEM_reserved_device_memory_map`). The xenstore/QMP-reading code of `libxl_dm.c` lives in later chunks (`X44-0222` and `X44-0223`).

### (a) Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked all 20 functions in `tools/libs/light/libxl_dm.c:1-916`:
  - `DEFINE_USERLOOKUP_HELPER` (`libxl_dm.c:82-118`): `buf_size` starts from `sysconf(_SC_GETPW_R_SIZE_MAX)` (fallback 2048) and increments by 128 on `ERANGE` using dom0 `/etc/passwd` entries only; no guest input.
  - `libxl__domain_get_device_model_uid` (`libxl_dm.c:201`): `intended_uid = user_base->pw_uid + guest_domid` uses dom0 passwd base UID and Xen-assigned `domid` (< `DOMID_FIRST_RESERVED`, 0x7ff0); rejects `intended_uid == 0` at `libxl_dm.c:261`.
  - `libxl__xc_device_get_rdm` (`libxl_dm.c:379-417`): `nr_entries` is returned by Xen via `xc_reserved_device_memory_map` (`XENMEM_reserved_device_memory_map`, platform ACPI RMRR/IVMD count) and passed to `GCNEW_ARRAY(*xrdm, *nr_entries)` (`libxl_dm.c:404`). No guest input.
  - `overlaps_rdm` (`libxl_dm.c:423-427`) and `libxl__domain_device_construct_rdm` (`libxl_dm.c:468-670`): `lowmem_end`, `highmem_end`, `rdm_mem_boundary`, and `d_config->rdms[i]` are dom0 memory layout and Xen hypervisor ACPI RDM values; `add_rdm_entry` (`libxl_dm.c:430-440`) reallocates `(d_config->num_rdms + 1) * sizeof(libxl_device_rdm)` via `libxl__realloc(NOGC, ...)`. Note: in `overlaps_rdm`, `start + memsize` and `rdm_start + rdm_size` do not guard against 64-bit wraparound, and in `libxl__domain_device_construct_rdm:613-625`, `rdm_start &= ~(MB(2) - 1)` assumes `dom->lowmem_end >= rdm_start` (which holds whenever `overlaps_rdm(0, dom->lowmem_end, rdm_start, rdm_size)` is true because `start == 0`), but all inputs are trusted dom0/Xen host physical values, not guest-controlled.
  - `libxl__dm_vnc`, `dm_sdl`, `dm_keymap` (`libxl_dm.c:672-702`): index `guest_config->vfbs[0]` only after checking `guest_config->num_vfbs > 0`.
  - `libxl__pre_open_qmp_socket` (`libxl_dm.c:873-916`): calls `libxl__prepare_sockaddr_un` (`libxl_utils.c:1253`), which enforces `strlen(path) < sizeof(un->sun_path) - 1` before `strncpy`.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array accesses in `tools/libs/light/libxl_dm.c:1-916`: `xrdm[i]` (`libxl_dm.c:510-511`), `d_config->pcidevs[i]` (`libxl_dm.c:520-523,536,564,574`), `xrdm[n]` (`libxl_dm.c:557,572-573`), `d_config->rdms[j]` / `d_config->rdms[i]` (`libxl_dm.c:436-438,556,563,600-601,636-637,650-662`), `guest_config->vfbs[0]` (`libxl_dm.c:678,689,699`), `configured_dm[0]` (`libxl_dm.c:333`), `spice->passwd[0]` (`libxl_dm.c:720`).
- All run in dom0 userspace (`libxl`) on dom0-only configuration and hypervisor-reported data; none are guest-controlled indices and speculative-bypass barriers in Xen hypervisor do not apply.
- Leads produced: none.

### (c) Guest memory read twice (double fetch), or used after a check without a private copy; `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked lines 1-916 for any guest memory access, foreign mapping, xenstore read, or QMP read: none exist in this chunk.
- `libxl__xc_device_get_rdm` (`libxl_dm.c:393-406`) calls `xc_reserved_device_memory_map` twice (sizing call with `NULL`, then data call with allocated `*xrdm`), reading host ACPI RDM tables from Xen rather than guest memory.
- Leads produced: none.

### (d) Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked lines 1-916 for shared mutable state, locks, file/socket races, and memory lifetimes:
  - `userlookup_helper_getpwnam` / `userlookup_helper_getpwuid` (`libxl_dm.c:82-118`) use thread-safe `getpwnam_r` / `getpwuid_r` with gc-managed buffers.
  - `libxl__domain_device_model` (`libxl_dm.c:349,359`) uses reentrant `strtok_r` on a gc-duplicated `PATH` copy.
  - `libxl__create_qemu_logfile` (`libxl_dm.c:46-65`) frees `logfile` on both error and success paths (`libxl_dm.c:58,62`) and operates in dom0 `XEN_LOG_DIR` (`/var/log/xen`).
  - `libxl__pre_open_qmp_socket` (`libxl_dm.c:873-916`) unlinks and binds a dom0 UNIX socket in `libxl__run_dir_path()` (`/var/run/xen/qmp-libxl-<domid>`) before launching local QEMU. Note: the directory `/var/run/xen` is dom0-owned; no unprivileged guest or stubdomain has filesystem access to dom0 `/var/run/xen`.
  - `libxl__domain_device_construct_rdm` (`libxl_dm.c:468-670`) runs synchronously during `libxl__build_hvm` before the guest executes.
- Leads produced: none.

### (e) Reference counts and resource leaks on error paths
- Checked all resource allocations (file descriptors, sockets, heap allocations, gc allocations) in `tools/libs/light/libxl_dm.c:1-916`:
  - `libxl__create_qemu_logfile` (`libxl_dm.c:46-65`): `logfile` (malloc'd by `libxl_create_logfile`) is freed before returning `ERROR_FAIL` on `open() < 0` (`libxl_dm.c:58`) and on success (`libxl_dm.c:62`).
  - `libxl__pre_open_qmp_socket` (`libxl_dm.c:873-916`): `fd` is closed in `out:` whenever `rc != 0 && fd >= 0` (`libxl_dm.c:913-914`), covering failures in `libxl__prepare_sockaddr_un`, `libxl__remove_file`, `bind`, and `listen`.
  - `add_rdm_entry` (`libxl_dm.c:430-440`): uses `libxl__realloc(NOGC, d_config->rdms, ...)` owned by `d_config` and freed by `libxl_domain_config_dispose()`.
  - All other allocations use `libxl__gc` (`GCSPRINTF`, `libxl__strdup`, `libxl__realloc(gc, ...)`, `GCNEW_ARRAY`) and are reclaimed by `GC_FREE`.
  - No hypervisor page/domain/grant refcounts exist in this userspace chunk.
- Leads produced: none.

### (f) Error paths that leave state half-updated
- Checked every error return in `tools/libs/light/libxl_dm.c:1-916`:
  - `libxl__domain_get_device_model_uid` (`libxl_dm.c:120-275`): writes `state->dm_runas` and `state->dm_kill_uid` only in `out:` when `!rc && user` (`libxl_dm.c:268-272`).
  - `libxl__get_reaper_uid` (`libxl_dm.c:281-317`): writes `*reaper_uid` only in `out:` when `!rc` and `user_base->pw_uid != 0` (`libxl_dm.c:305-314`).
  - `libxl__xc_device_get_rdm` (`libxl_dm.c:379-417`): resets `*nr_entries = 0` and `*xrdm = NULL` on any error (`libxl_dm.c:411-415`).
  - `libxl__domain_device_construct_rdm` (`libxl_dm.c:468-670`): on error in the strict-conflict loop (`libxl_dm.c:653`), `d_config->rdms` and `dom->lowmem_end`/`dom->highmem_end` have already been updated, but `libxl__build_hvm` immediately fails domain creation and destroys the domain config; not guest-triggerable.
  - `libxl__pre_open_qmp_socket` (`libxl_dm.c:873-916`): writes `*fd_r = fd` only after `listen()` succeeds (`libxl_dm.c:909`).
- Leads produced: none.

### (g) Hypercall continuations and preemption
- Checked lines 1-916: runs in dom0 userspace (`libxl`), not hypervisor context. The only hypercall wrapper invoked is `xc_reserved_device_memory_map` (`libxl_dm.c:393,405`), called during dom0 domain creation with dom0-supplied PCI BDFs. No guest-driven loop or continuation exists in this chunk.
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, `assert()`, `abort()` paths reachable by a guest
- Checked every assertion/abort in `tools/libs/light/libxl_dm.c:1-916`:
  - `assert(r <= 0)` (`libxl_dm.c:395`): return value from hypervisor `xc_reserved_device_memory_map`; dom0-only.
  - `assert(xrdm)` (`libxl_dm.c:505,533`): post-condition after `libxl__xc_device_get_rdm` succeeded with `nr_entries > 0`; dom0-only.
  - `abort()` in `qemu_disk_scsi_drive_string` (`libxl_dm.c:798`) and `qemu_disk_ide_drive_string` (`libxl_dm.c:867`): unreachable `default:` branch for enum `colo_mode` set by caller `libxl__build_device_model_args_new` (`libxl_dm.c:1709-1716`) to one of the three handled enum values.
  - `assert(disk->readwrite)` (`libxl_dm.c:816`): guarded by caller check `if (!disks[i].readwrite) return ERROR_INVAL;` at `libxl_dm.c:1753` (and Qubes patch 1008 forces read-only disks onto the SCSI branch at `libxl_dm.c:1718`).
- None are reachable by an untrusted guest, stubdomain, or driver domain.
- Leads produced: none.

### (i) Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked lines 1-916: no function copies structs or buffers to a guest or writes xenstore/ring buffers read by a guest.
- `libxl__prepare_sockaddr_un` (`libxl_utils.c:1258`) zeroes `struct sockaddr_un un` before populating it for local dom0 `bind()`.
- `xc_reserved_device_memory_map` (`xc_domain.c:781`) zero-initializes `struct xen_reserved_device_memory_map xrdmmap` before passing it to Xen from dom0.
- Leads produced: none.

### (j) 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- Checked lines 1-916: dom0 userspace helper code (`libxl`, x86_64 in Qubes OS); no 32-bit hypercall compat translation and no per-vCPU state.
- Checked domain-type branching in `libxl__dm_vnc` (`libxl_dm.c:675`), `dm_sdl` (`libxl_dm.c:686`), `dm_keymap` (`libxl_dm.c:696`): HVM reads `b_info.u.hvm.*`, non-HVM checks `num_vfbs > 0` before reading `vfbs[0].*`.
- Checked `libxl__domain_device_model` (`libxl_dm.c:324`): returns `NULL` for stubdomain (`device_model_stubdomain == true`, the Qubes HVM default).
- Leads produced: none.

### (k) XSM: privileged operations reachable by a stub domain or driver domain without the right `xsm_*` check
- Checked lines 1-916: all 20 functions execute inside `libxl` in trusted dom0 (not in Xen hypervisor and not in a stubdomain/driver domain). No hypercall entrypoints or XSM hooks are in this chunk.
- Leads produced: none.

### (l) Chunk's own XSA history (`XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, `XSA-443`)
- Checked all 6 XSAs recorded for `tools/libs/light/libxl_dm.c` in `xsa-history.tsv`:
  - `XSA-119` (`91b0ae9db33f`): disabling default QEMU VNC/SDL backends when disabled in config — in `libxl__build_device_model_args_new` (outside chunk `X44-0221`; `libxl__dm_vnc` and `dm_sdl` at `libxl_dm.c:672-692` properly return `NULL` unless `enable` defbool is true).
  - `XSA-142` (`fa30003c1357`) and `XSA-266` (`724e5aa31b58` + `dd64d3c41a2d`): passing `readonly=on` for read-only SCSI drives and rejecting read-only IDE drives. Verified at `qemu_disk_scsi_drive_string` (`libxl_dm.c:761-762`): `common` unconditionally includes `readonly=%s` (`disk->readwrite ? "off" : "on"`) and is included in all three `colo_mode` cases (`LIBXL__COLO_NONE` at line 771-772, `LIBXL__COLO_PRIMARY` at line 777-782, `LIBXL__COLO_SECONDARY` at line 787-795). Verified at `qemu_disk_ide_drive_string` (`libxl_dm.c:816`): `assert(disk->readwrite)` remains in place, backed by caller checks at `libxl_dm.c:1718` (Qubes patch 1008 forces `!disks[i].readwrite` onto SCSI) and `libxl_dm.c:1753`. Fix is complete in this chunk.
  - `XSA-180` (`b0d409d9c494`): `XEN_QEMU_CONSOLE_LIMIT` env var for qemu-xen-traditional — removed in `r44` along with qemu-traditional support (`19ab8356ab`). Not present in chunk `X44-0221`.
  - `XSA-258` (`d8f65e68a7c1`): specifying disk format on CDROM QMP insert — in `libxl__qmp_insert_cdrom` / later lines of `libxl_dm.c` (outside chunk `X44-0221`). In this chunk, `qemu_disk_scsi_drive_string` (`libxl_dm.c:771,779`) and `qemu_disk_ide_drive_string` (`libxl_dm.c:821,838`) always pass explicit `format=%s` / `driver=%s` so QEMU never probes guest disk image formats.
  - `XSA-443` (`1f762642d2ca`): exporting `userlookup_helper_getpwnam` and `userlookup_helper_getpwuid` (`libxl_dm.c:82-118`) for restricted bootloader execution (`libxl_bootloader.c`). Checked `DEFINE_USERLOOKUP_HELPER` (`libxl_dm.c:82-118`), `libxl__domain_get_device_model_uid` (`libxl_dm.c:120-275`), and `libxl__get_reaper_uid` (`libxl_dm.c:281-317`): all check for errors, NULL results, UID clashes, and reject UID 0 (`root`). Fix is complete in this chunk.
- Leads produced: none.
