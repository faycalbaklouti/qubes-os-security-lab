# Bug-Class Pass: X43-0063 (`tools/libs/light/libxl_create.c:1-1488`, tree `r43`)

Scope note check against `scope.tsv`: `scope.tsv` classifies `tools/libs/light/libxl_create.c` as class `G` with note "libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies". Against the actual code in chunk X43-0063 (`1-1488`), this note is inaccurate: lines 1-1488 contain no QMP calls, no xenstore watches (`libxl__xswait_start` is at line 2076 outside this chunk and watches dom0-owned `ro_front` `/local/domain/<domid>/console/tty`), and no direct or transitive reads of any guest-, stubdom-, or driver-domain-writable xenstore node. The only xenstore reads reached from 1-1488 are dom0-owned `roperm` or `noperm` paths (`/local/domain/<id>/name` via `libxl__resolve_domid` at 466 and `libxl__domain_rename` at 904; `/local/domain/<domid>/image/device-model-domid` via `libxl__domain_rename`; `/libxl/<domid>/type` via disk defaulting at 1428). The chunk's security role under the Qubes threat model is instead dom0 policy defaulting (`libxl__domain_create_info_setdefault`, `libxl__domain_build_info_setdefault`, `libxl__domain_config_setdefault`) and domain/xenstore ACL creation (`libxl__domain_make`).

## a. Sizes, counts, and indices from a guest
- Checked all 18 functions in `libxl_create.c:1-1488` for numeric inputs, sizes, counts, shifts, and array indices.
- Checked `domcreate_vgt_instance` (34-57): `vgt_low_gm_sz`, `vgt_high_gm_sz`, `vgt_fence_sz` come from dom0 `b_info`; `XENGT` is unused under Qubes defaults. Noted signed `int` printed with `%u` at 48-52 (dom0-only).
- Checked `libxl__domain_build_info_setdefault` (120-558): `max_vcpus` (256-281), `avail_vcpus.size` (258-267; compares byte size against bit count `HVM_MAX_VCPUS`, dom0-only), `num_iomem` (308-310), `video_memkb` (350-410), `max_grant_version` (532-544; returns `-ERROR_INVAL` = `+6` at 543, dom0-only). All originate from dom0 `b_info`.
- Checked `libxl__domain_build` (572-675): `vments` and `localents` allocations vs max written slots — HVM `vments` 7 slots for 6 + NULL (594-600), HVM `localents` 13 slots for <=12 + NULL (602-625), PV `vments` 11 slots for <=10 + NULL (632-647), PVH `vments` 3 slots for 2 + NULL (661-665). Checked `mmio_hole_memkb << 10` (614, 620) and `vmtrace_buf_kb << 10` (711; 32-bit shift before widening, dom0-only).
- Checked `libxl__get_required_paging_memory` (1123-1144) and `libxl__get_required_iommu_memory` (1146-1159): unsigned dom0 config arithmetic (`max_memkb`, `max_vcpus`), fixed 4-level `DIV_ROUNDUP` loop on `maxmem_kb / 4` cannot overflow `unsigned long`.
- Checked `libxl__domain_config_setdefault` (1161-1387) and `initiate_domain_create` (1389-1472): `num_virtios` (1375), `num_disks` (1427), `num_nics` (1447) all come from dom0 `d_config`.
- Leads: none.

## b. Guest-controlled array indices without speculation barriers (`array_index_nospec` / `evaluate_nospec`)
- Checked all array indexing in `libxl_create.c:1-1488`: `vcpu_hard_affinity[i]` (274-278), `iomem[i]` (309-310), `vments[i]`/`localents[i]` (595-663), `roperm`/`rwperm`/`noperm` (878-887), `virtios[i]` (1377), `disks[i]` (1428, 1438).
- Userspace dom0 library (`libxl`), not hypervisor code; none of the indices are guest-, stubdom-, or driver-domain-controlled.
- Leads: none.

## c. Guest memory read twice (double fetch) / unchecked guest copy / guest-writable xenstore reads
- Userspace dom0 library (`libxl`); no `copy_from_guest`, `copy_to_guest`, or `guest_handle_okay` calls.
- Audited the dom0-to-guest IPC equivalent (all xenstore and QMP accesses) across lines 1-1488 and direct callees:
  - `libxl__domain_build_info_setdefault:466` (`libxl__resolve_domid` -> `libxl_name_to_domid` -> `libxl_domid_to_name`): reads `/local/domain/<id>/name` (dom0-owned `roperm`).
  - `libxl__domain_make:859-1019`: creates/writes `/local/domain/<domid>`, `/vm/<uuid>`, `/libxl/<domid>` inside transaction `t`; `libxl__domain_rename` (904) reads dom0-owned `/local/domain/<id>/name` and `/local/domain/<domid>/image/device-model-domid` (`roperm`).
  - `store_libxl_entry:1028-1031`: writes `/libxl/<domid>/dm-version` (`noperm`).
  - `initiate_domain_create:1428, 1447`: disk and nic defaulting read dom0-owned `/local/domain/<id>/name` (`roperm`) and `/libxl/<domid>/type` (`noperm`).
  - `domcreate_console_available:1482-1488`: invoked from `console_xswait_callback` (2103) when dom0 `xenconsoled` writes `ro_front` `/local/domain/<domid>/console/tty`; does not receive or parse the xenstore string.
- No guest-writable xenstore node or QMP reply is read in lines 1-1488.
- Leads: none.

## d. Locking, teardown races, and use-after-free
- Checked libxl AO/CTX lifecycle and concurrent teardown races across lines 1-1488:
  - Normal creation runs before the domain is built or unpaused; `soft_reset` runs `libxl__domain_make` only after `devices_destroy_cb` (`libxl_domain.c:1591-1645`) has already removed `vm_path`, `dom_path`, `libxl_path`, torn down the stubdom and devices, and soft-reset the guest.
  - Checked `libxl__domain_make` `retry_transaction` loop (889-1015): no untrusted domain holds write permissions on `dom_path`, `vm_path`, or `libxl_path` during creation or post-destroy `soft_reset`, so a guest cannot force `EAGAIN` retries or livelock dom0.
  - Checked `gc` vs `NOGC` pointer lifetimes: in `libxl__domain_build_info_setdefault`, lines 271 (`b_info->vcpu_hard_affinity = libxl__calloc(gc, ...)`) and 555 (`b_info->bootloader_user = libxl__strdup(gc, ...)`) allocate into `gc` rather than `NOGC`, which would cause UAF/double-free when `b_info` outlives `gc` if dom0 uses deprecated `cpumap` or sets `LIBXL_BOOTLOADER_USER`; both are dom0-only and unused under Qubes defaults.
  - Checked `libxl__domain_build_state_init` (1034-1037) and `libxl__domain_build_state_dispose` (1039-1047): `initiate_domain_create` initializes `dbs` at line 1401 before any error path, and `dispose` resets `dm_monitor_fd = -1` after `close` (1043-1046). Boundary note outside this chunk: `do_domain_soft_reset` / `domain_soft_reset_cb` (2249-2388) can jump to `domcreate_complete` -> `libxl__domain_build_state_dispose` before `initiate_domain_create` runs, leaving `dm_monitor_fd == 0` and closing fd 0.
- Leads: none.

## e. Reference counts and resource lifecycles on error paths
- Userspace dom0 library (`libxl`); no hypervisor `get_page`/`put_page`, `get_domain`/`put_domain`, RCU, or grant map refcounts.
- Checked userspace descriptors, transactions, mmaps, and Xen domain handles across lines 1-1488:
  - `domcreate_vgt_instance` (43-55): `fclose(vgt_file)` called on all paths after `fopen` (return value unchecked; unreachable under Qubes defaults).
  - `libxl__domain_make` (689, 793-844, 890, 1008-1020): `xs_transaction_t t` is zeroed after commit (1015) and aborted at `out:` if non-zero (1019); recent domids are explicitly destroyed via `xc_domain_destroy` (836); any error after `*domid = local_domid` (809) returns `*domid` to `initiate_domain_create` (1410), which records `dcs->guest_domid = domid` so `domcreate_complete` destroys the domain.
  - `libxl__domain_build_state_dispose` (1039-1047): unmaps `pv_kernel` and `pv_ramdisk` and closes `dm_monitor_fd`.
  - Minor dom0-only error-path leak: partial `vcpu_hard_affinity[i]` bitmaps on OOM in `libxl__domain_build_info_setdefault` (273-277, deprecated dom0 `cpumap` path).
- Leads: none.

## f. Error paths leaving state half-updated
- Checked every error return and `goto` in lines 1-1488:
  - `libxl__domain_make:780-782`: on `RANDOM_DOMID`, failure of `libxl__random_bytes` executes `break` without setting `rc` or jumping to `out`, leaving `*domid == INVALID_DOMID` and tripping `assert(libxl_domid_valid_guest(*domid))` at 857 (dom0-only; Qubes does not use `RANDOM_DOMID`).
  - `libxl__domain_make:890-1014`: `xs_transaction_start` returning `0` (`XBT_NULL`) is unchecked, and individual `xs_rm`/`libxl__xs_mknod`/`xs_write`/`libxl__xs_writev` return values inside the transaction are unchecked until `xs_transaction_end` fails at 1008 (dom0-only; dom0 is exempt from guest xenstore transaction quotas).
  - `initiate_domain_create:1404-1471`: checks `config_setdefault`, `domain_make` (preserving `dcs->guest_domid` for teardown), disk `set_default`, and nic `set_devids`; `store_libxl_entry` return at 1425 is unchecked (dom0-only `/libxl/<domid>/dm-version`).
  - `libxl__domain_config_setdefault:1279-1343`: reads `b_info.max_memkb`, `target_memkb`, and `max_vcpus` before `libxl__domain_build_info_setdefault` defaults them at 1343 (dom0-only; libvirt sets them explicitly).
  - `libxl__domain_build:582-674`: every build helper return code propagates cleanly to `out`.
- Leads: none.

## g. Hypercall continuations, preemption, and unbounded loops
- Userspace dom0 library (`libxl`); no hypercall continuations.
- Checked all loops in lines 1-1488:
  - `libxl__domain_build_info_setdefault`: `max_vcpus` (273), `num_iomem` (308) — bounded by dom0 config.
  - `libxl__domain_make`: domid allocation loop (773-844) and `retry_transaction` (889-1010) — cannot be forced into unbounded iteration by an untrusted guest under Qubes defaults.
  - `libxl__get_required_iommu_memory`: fixed 4 iterations (1152).
  - `libxl__domain_config_setdefault`: `num_virtios` (1375) — bounded by dom0 config.
  - `initiate_domain_create`: `num_disks` (1427) — bounded by dom0 config.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` / `abort()`
- Checked all `assert()` and `abort()` calls in lines 1-1488:
  - `libxl_create.c:209, 237, 251`: `default: abort();` in `device_model_version` switches (dom0 config only; validated at 185-193).
  - `libxl_create.c:695`: `assert(soft_reset || *domid == INVALID_DOMID);` (dom0 internal caller invariant).
  - `libxl_create.c:731`: `assert(info->passthrough != LIBXL_PASSTHROUGH_DEFAULT);` (enforced in `libxl__domain_config_setdefault` at 1250-1273).
  - `libxl_create.c:857`: `assert(libxl_domid_valid_guest(*domid));` (reachable only via line 781 `RANDOM_DOMID` + `/dev/urandom` failure; dom0-only).
  - `libxl_create.c:1273-1274`: `assert(c_info->passthrough != LIBXL_PASSTHROUGH_DEFAULT)` and `!= LIBXL_PASSTHROUGH_ENABLED` (enforced by 1250-1269).
  - `libxl_create.c:1470`: `assert(ret);` at `error_out` (all jumps check `if (ret)`).
- No guest, stub domain, or driver domain can reach any `assert()` or `abort()` in this chunk.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked all data exposed to guests in lines 1-1488:
  - `libxl__domain_build` (594-666): `vments` and `localents` are zeroed via `libxl__calloc` and populated only with constant strings, formatted timestamps/integers, or dom0 config strings.
  - `libxl__domain_build:652-655`: for PVH with `pvshim=false`, `info->u.pvh.pvshim_cmdline` is `NULL` when passed to `GCSPRINTF("%s...", ...)`, yielding `"(null)"` in `state->shim_cmdline`, which is never written to xenstore or passed to the guest when `pvshim=false` (dom0-only C UB, no guest leak).
  - `libxl__domain_make` (704-713): `struct xen_domctl_createdomain create` is zero-initialized via designated initializer and passed only to Xen, not to guests.
  - `libxl__domain_make` (892-1006): xenstore nodes are initialized with empty strings (`libxl__xs_mknod`) or explicit dom0 strings (`uuid_string`, `info->name`, `dom_type`, `"1"`, `xsdata`, `platformdata`).
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Userspace x86_64 dom0 library (`libxl`); no 32-bit hypercall compat translation and no running vCPUs during create/build.
- Checked PV / HVM / PVH branches and all 7 Qubes patches touching lines 1-1488:
  - Patch `0600` (964-966): creates guest-writable `%s/error` with `rwperm`, duplicating upstream lines 976-978; scoped strictly to `*domid`.
  - Patch `0604` (102-117, 486-487, 1334-1341): restricts automatic IGD `gfx_passthru` detection to HVM domains assigned an Intel VGA PCI function 0 in dom0 sysfs.
  - Patch `1007` (215-216): allows HVM `cmdline` without `kernel` only when `device_model_stubdomain` is enabled (to pass kernel cmdline to the Linux stubdom).
  - Patch `1010` (424): defaults `u.hvm.vkb_device` to `false` (reduces attack surface).
  - Patch `1012` (461-472): defaults `u.hvm.qubes_gui.enable` to `false` and resolves `qubes_gui.domname` via dom0-owned xenstore names.
  - Patch `1014` (1243-1249, 1254): permits no-IOMMU PCI passthrough only for `LIBXL_DOMAIN_TYPE_PV` and only when dom0 `/proc/cmdline` explicitly contains `qubes.enable_insecure_pv_passthrough` (off under Qubes defaults; HVM/PVH still require IOMMU).
  - Patch `1202` (28-57, 367): Intel GVT-g (`XENGT`) helper and video RAM fallback; `XENGT` is unused under Qubes defaults.
  - Verified default security posture for HVM/PVH: `pirq=false` (426), `nested_hvm=false` (529), `vpmu=false` (141), `altp2m` disabled by default and rejected with `nested_hvm` or `PoD` (1349-1367), `PoD` rejected with IOMMU (1287-1294).
- Leads: none.

## k. XSM checks and privilege boundaries for stub domains and driver domains
- Dom0-only toolstack library; stub domains and driver domains cannot invoke dom0's `libxl` directly.
- Checked default security labels and xenstore isolation enforced by lines 1-1488:
  - `libxl__domain_create_info_setdefault:84-87`: `driver_domain` defaults `false`, `ssidref` defaults `SECINITSID_DOMU`.
  - `libxl__domain_build_info_setdefault:143-145`: `device_model_ssidref` defaults `SECINITSID_DOMDM` when stubdomain is enabled.
  - `libxl__domain_config_setdefault:1174-1215`: resolves Flask labels and rejects invalid labels whenever XSM is active (`errno != ENOSYS`).
  - `libxl__domain_make:878-993`: sets `noperm` (`{0, NONE}`) on `/libxl/<domid>` and `/libxl/<domid>/device`, `roperm` (`{0, NONE}, {*domid, READ}`) on `/local/domain/<domid>`, `/vm/<uuid>`, `/cpu`, `/memory`, `/device` (when `xend_suspend_evtchn_compat=false`, default at 89), `/control`, `/hvmloader`, and `rwperm` (`{*domid, NONE}`) strictly on `*domid`'s own guest-writable nodes (`device/suspend/event-channel`, `control/{shutdown,feature-*,sysrq}`, `data`, `error`, `drivers`, `feature`, `attr`, plus `libxl` and `device-model` under `dom_path` only when `driver_domain=true`). Neither stub domains nor driver domains gain write access to dom0-private paths or other domains' trees.
- Leads: none.

## l. Chunk XSA history (`XSA-46`, `XSA-160`, `XSA-175`, `XSA-368`, `XSA-409`, `XSA-443`)
- Checked every XSA from `xsa-history.tsv` against lines 1-1488 and the newest upstream `dev-qubes` history:
  - `XSA-46` (`545607eb3cfe`): guest IRQ permission mapping in `domcreate_launch_dm` (outside 1-1488). Checked 1-1488 for IRQ/IOMEM permission grants: none present.
  - `XSA-160` (`40412e3c9972`): `pv_kernel`/`pv_ramdisk` mmap leak on PV build error paths. Verified `libxl__domain_build_state_dispose` (1039-1047) unmaps both references and closes `dm_monitor_fd` on `domcreate_complete`; no new mapped resources added to `libxl__domain_build_state` are missed in 1-1488.
  - `XSA-175` (`811b188addb9`): guest-writable `/local/domain/<domid>/device` allowing frontend/backend spoofing. Verified `/libxl/<domid>/device` is created with `noperm` (899-901) and `/local/domain/<domid>/device` is created with `roperm` by default (89, 915-922); checked all `rwperm` nodes in `libxl__domain_make` (920-993, including patch 0600's duplicate `error` node) and found no regression.
  - `XSA-368` (`dae3c3e8b2` / stable `b0d7739f10dc`): uninitialized `dsps` state in `do_domain_soft_reset` (outside 1-1488). Checked `initiate_domain_create` (1389-1472) and `libxl__domain_make` (677-1021) for similar uninitialized-state error paths: `initiate_domain_create` initializes `dbs` at line 1401 before any error path. (Outside this chunk, `do_domain_soft_reset` / `domain_soft_reset_cb` at 2249-2388 still omits `libxl__domain_build_state_init` before jumping to `domcreate_complete` on error.)
  - `XSA-409` (`156a239ea288`): extra default paging memory for Arm extended regions. Verified `EXTRA_DEFAULT_PAGING_MEM_MB` in `libxl__get_required_paging_memory` (1140-1143; 0 on x86) and both paging and IOMMU memory reservations in `libxl__domain_config_setdefault` (1315-1333).
  - `XSA-443` (`1f762642d2ca`): restricted bootloader mode in `libxl__domain_build_info_setdefault` (546-555). Checked the fixed site: line 555 allocates `b_info->bootloader_user` from `gc` instead of `NOGC` when `LIBXL_BOOTLOADER_USER` is set in dom0 (dom0-only lifetime bug; dom0 bootloaders and `LIBXL_BOOTLOADER_USER` are unused under Qubes defaults).
- Also diffed `r43` against `r44` for lines 1-1488: differences are `qemu-xen-traditional` removal, `altp2m_count`, `xen_platform_pci_bar_uc`, `trap_unmapped_accesses`, `DOMID_ANY`, and LLC cache coloring, with no security fixes missing from `r43`.
- Leads: none.
