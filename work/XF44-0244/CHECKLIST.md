# Chunk X44-0244 Bug-Class Checklist

Chunk: `X44-0244` | Tree: `r44` | File: `tools/libs/light/libxl_utils.c:1-1270` (65 functions)

## Reachability check against `scope.tsv`

`scope.tsv` classifies `tools/libs/light/libxl_utils.c` as class `G` with note: "libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies".

Code check against `r44`:
- Class `G` holds because callers pass untrusted stubdom QMP reply data into `libxl_bitmap_set` (`libxl_domain.c:1834,1863`), `libxl_bitmap_reset` (`libxl_domain.c:2022`), `libxl_bitmap_test` (`libxl_domain.c:2085,2124`), `libxl_bitmap_copy` (`libxl_domain.c:2534`), and `libxl__enum_from_string` (`libxl_qmp.c:178`), pass driver-domain backend XenStore data (`be_path/type`) into `libxl__enum_from_string` (`libxl_device.c:155`), and invoke `libxl_write_exactly` on the non-blocking QMP socket (`libxl_qmp.c:625`).
- The direct XenStore reads inside `libxl_utils.c` itself do not read attacker-writable nodes: `libxl_domid_to_name` (`libxl_utils.c:52`), `libxl_get_stubdom_id` (`libxl_utils.c:203`), and `libxl_is_stubdom` (`libxl_utils.c:221`) read `/local/domain/<id>/{name,image/device-model-domid,target}`, which all inherit dom0-only write `roperm` from `libxl_create.c:859-871`; `libxl_cpupoolid_to_name` (`libxl_utils.c:148`) reads dom0-owned `/local/pool/<id>/name` (`libxl_cpupool.c:177-183`).

## Bug classes

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `libxl_bitmap_test` (`libxl_utils.c:687-692`), `libxl_bitmap_set` (`694-699`), and `libxl_bitmap_reset` (`701-706`): QMP replies from a stubdom reach `bit` at `libxl_domain.c:1834,1863,2022`. All three check `if (bit >= bitmap->size * 8 || bit < 0)`. `bitmap->size` (`uint32_t`) is allocated from dom0/hypervisor `max_vcpus` (`libxl_domain.c:2011,2410,2525`), so `bitmap->size * 8` cannot wrap `uint32_t`, and negative or out-of-range indices return without touching `bitmap->map`.
- Checked `libxl_bitmap_alloc` (`601-612`), `libxl_bitmap_or` (`708-743`), `libxl_bitmap_and` (`745-776`), `libxl_bitmap_to_hex_string` (`788-803`), `libxl_cpu_bitmap_alloc` (`805-828`), `libxl_node_bitmap_alloc` (`830-855`), and `libxl_socket_bitmap_alloc` (`875-901`): all allocation sizes originate from Xen hypervisor `physinfo`/`dominfo` or dom0 configuration (`libxl_cpu_bitmap_alloc`, `libxl_node_bitmap_alloc`, `libxl_socket_bitmap_alloc` also reject negative counts). `libxl_bitmap_alloc:606` lacks checks for `n_bits < 0` or `n_bits > INT_MAX - 7`, and `libxl_bitmap_to_hex_string:792` does not guard `bitmap->size * 2 + 3`, but neither receives untrusted sizes.
- Checked fixed path buffers in `libxl_domid_to_name` (`48,51`, 25-byte buffer with `snprintf`, fits valid domids `0..32751`), `libxl_cpupoolid_to_name` (`144,147`, 23-byte buffer with `snprintf`), and `libxl__prepare_sockaddr_un` (`1253-1260`, rejects `strlen(path) >= sizeof(un->sun_path) - 1`).
- Checked numeric parsing in `libxl_domain_qualifier_to_domid` (`95-100`, dom0-only; empty string yields `0`), `qualifier_to_id` (`114-122`), `libxl_get_stubdom_id` (`207`), and `libxl_is_stubdom` (`225-226`).
- Checked file size checks in `libxl_read_file_contents` (`353`, `stab.st_size > INT_MAX`) and `libxl__read_sysfs_file_contents` (`427`).
- Checked `libxl__sendmsg_fds` (`1066-1067`) and `libxl__recvmsg_fds` (`1118-1119`, `1157-1171`): `nfds` is a dom0 constant (`1` in non-stubdom QMP; `2*count` in `libxl__openptys`). Observed dom0-only defects in `libxl__recvmsg_fds`: `msg.msg_controllen != cmsg->cmsg_len` (`1158`) fails on 64-bit Linux for odd `nfds` where `CMSG_SPACE != CMSG_LEN`, and the cleanup loop (`1166-1171`) tests `CMSG_SPACE(i * sizeof(fds[0]))` (always non-zero) while incrementing `i` by `1 + sizeof(fd)` and never advancing `p`.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Verified that `tools/libs/light/` is a userspace dom0 library and uses neither `array_index_nospec()` nor `evaluate_nospec()` (grep across `tools/libs/light/` returned zero hits).
- Checked all array indexing in `libxl_utils.c`: `bitmap->map[bit / 8]` (`691,698,705`), `or_map->map[i]`/`and_map->map[i]` (`735,738,771`), `bitmap->map[i]` (`672,682,797`), `dominfo[i]` (`76,80`), `poolinfo[i]` (`185,187`), `tinfo[i]` (`916-918,940,987` with `i >= nr_cpus` break at `985`), and `list[i]` (`1033,1041,1049,1057,1183,1191,1199`).
- Leads: none.

### c. Guest memory read twice (double fetch), or used after a check without a private copy; `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Userspace library with no hypervisor guest-memory copy helpers or shared guest page mappings.
- Checked all external reads in `libxl_utils.c`: `xs_read`/`libxl__xs_read` (`52,148,203,221`) allocate private copies of dom0-owned XenStore nodes; `libxl_read_file_contents` (`335-376`) and `libxl__read_sysfs_file_contents` (`409-452`) operate on dom0 local files; `libxl_read_exactly` (`482`), `libxl_write_exactly` (`482`), `libxl__sendmsg_fds` (`1091`), and `libxl__recvmsg_fds` (`1132`) operate on caller buffers without double-fetching shared memory.
- Leads: none.

### d. Locking (missing lock, wrong order, lock dropped while state reused, RCU, races with vCPU or domain teardown, use after free)
- Checked lock interactions for all 65 functions: `libxl_utils.c` acquires no libxl CTX/userdata locks directly.
- Checked `libxl_bitmap_copy` (`629-637`) called at `libxl_domain.c:2534` after userdata lock drop/re-acquire across QMP (`libxl_domain.c:2395-2485`): `d_config` is caller-owned and `d_config->b_info.max_vcpus` does not change between `rdcs->qemuu_cpus` allocation (`2410`) and `map` allocation (`2525`).
- Checked `libxl_bitmap_dispose` (`619-627`): zeroes `map->map` and `map->size` after `free(map->map)`.
- Checked `libxl__remove_file_or_directory` (`525-529`) and `libxl__remove_directory` (`541-581`) for directory-to-symlink TOCTOU (`rmdir` returning `ENOTEMPTY` followed by `opendir` without `O_NOFOLLOW`): sole caller is `libxl_bootloader.c:314` (dom0 `pygrub`), which is unused under Qubes defaults and whose deprivileged child runs in a read-only remounted private-namespace tmpfs (`tools/pygrub/src/pygrub:148-168`).
- Leads: none.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant map counts; leaks and underflows on error paths)
- No Xen hypervisor refcounts in userspace `libxl_utils.c`.
- Checked memory, `FILE *`, `DIR *`, and fd cleanup on every error path: `libxl_name_to_domid` (`71-88`), `libxl_cpupoolid_is_valid` (`157-161`), `libxl_name_to_cpupoolid` (`179-194`), `libxl_read_file_contents` (`335-396`), `libxl__read_sysfs_file_contents` (`409-470`), `libxl__remove_directory` (`541-586`), `libxl__count_physical_sockets` (`862-872`), `libxl_get_online_socketmap`/`libxl_nodemap_to_cpumap`/`libxl_node_to_cpumap`/`libxl_cpumap_to_nodemap` (`903-992`), and `libxl__random_bytes` (`1231-1246`).
- Observed dom0-only fd-cleanup bug in `libxl__recvmsg_fds:1164-1172` (only called by dom0 `libxl__openptys`).
- Leads: none.

### f. Error paths that leave state half-updated
- Checked all functions modifying caller out-parameters or filesystem state:
  - `libxl_string_to_backend` (`289-323`): dom0-only bug where `!strcmp(s, "tap")` (`304`) makes `strchr(s, ':')` (`305`) unreachable and unrecognized strings return `0` without setting `*backend`; sole caller `libxl__disk_from_xenstore` (`libxl_disk.c:624`) reads dom0-private `/libxl/` (`noperm`).
  - `libxl_read_file_contents` (`366-396`): dom0-only bug where `feof(f)` leaves `errno` unset before `goto xe`, returning stale `errno` (possibly `0` with unset `*data_r`/`*datalen_r`).
  - `libxl_create_logfile` (`258-286`): dom0-only missing NULL check on `strdup(logfile)` (`282`).
  - `libxl__random_bytes` (`1242-1246`): returns positive `errno` from `libxl_read_exactly` while `libxl_create.c:737` checks `ret < 0`; `/dev/urandom` in dom0 only.
- All guest/stubdom/driver-domain reachable paths (`libxl_bitmap_*`, `libxl__enum_from_string`, `libxl_write_exactly`, `libxl_domid_to_name`, `libxl_get_stubdom_id`, `libxl_is_stubdom`) leave caller state consistent on error.
- Leads: none.

### g. Hypercall continuations and preemption (guest-controlled counters, progress kept correctly, unbounded work without preemption)
- No hypercall continuations in userspace `libxl_utils.c`.
- Checked all loops reachable from untrusted domains:
  - `libxl_write_exactly` (`481-502`) via `qmp_send` (`libxl_qmp.c:625`): `qmp_fd` is non-blocking (`libxl_qmp.c:348`), so stubdom socket backpressure returns `EAGAIN` immediately without looping; only `EINTR` retries.
  - `libxl__sendmsg_fds` (`1090-1107`): retries only `EINTR` and returns `ERROR_NOT_READY` on `EWOULDBLOCK`; unused for stubdoms (`payload_fd == -1`).
  - `libxl__enum_from_string` (`1020-1025`): loops over small static `libxl_enum_string_table` arrays.
  - `libxl__remove_directory` (`553-581`, `68baeb5c48` added `break;` at `580`) and `libxl__recvmsg_fds` (`1166-1171`, infinite loop on error path): dom0 `pygrub` only, unused under Qubes defaults.
- Leads: none.

### h. Checks that exist only as `ASSERT()`, and `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths a guest can reach
- Checked all `assert()`/`abort()` sites in `libxl_utils.c`:
  - `libxl_read_file_contents:373` (`abort()`), `:393` (`assert(e != ENOENT)`): dom0 files only.
  - `libxl__read_sysfs_file_contents:467` (`assert(e != ENOENT)`): dom0 sysfs only, unused in Qubes.
  - `libxl_bitmap_copy:634` (`assert(dptr->size == sptr->size)`): QMP caller `libxl_domain.c:2534` allocates both bitmaps from identical dom0 `d_config->b_info.max_vcpus` (`2410,2525`).
- Checked NULL dereference crash paths:
  - `libxl__enum_from_string:1021` (`strcasecmp(t->s, s)` without `if (!s)`): all untrusted callers (`libxl_qmp.c:178` via `libxl_json.c:1183`, `libxl_device.c:155` guarded at `150`, `libxl_vsnd.c:80,170` guarded at `73,167`) guarantee non-NULL `s`. Unguarded callers (`libxl_usb.c:169,736`, `libxl_pci.c:2388`) read only dom0-private `/libxl/` (`noperm`) or dom0-owned `/local/domain/0/backend/pci/...` (`be_perms`).
  - `libxl__recvmsg_fds:1144` (`cmsg->cmsg_len` when `CMSG_FIRSTHDR` returns `NULL`): dom0-only `libxl__openptys`.
- Checked OOM `abort()` in `libxl__calloc`/`libxl__zalloc`/`libxl__strdup`: no untrusted domain controls allocation sizes in `libxl_utils.c`.
- Leads: none.

### i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- `libxl_utils.c` does not write structures to guest memory or guest-readable XenStore nodes.
- Checked `libxl__sendmsg_fds` (`1067-1088`): `msg.msg_controllen = cmsg->cmsg_len` limits sent control bytes to `CMSG_LEN(spaceneeded)` without trailing `CMSG_SPACE` padding; also unused for stubdoms.
- Checked `libxl__prepare_sockaddr_un` (`1258`): `memset(un, 0, sizeof(struct sockaddr_un))` clears the full structure before populating fields.
- Leads: none.

### j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs
- 64-bit dom0 userspace library; no 32-bit hypercall compat translation.
- Checked PV/HVM/PVH/stubdom caller differences:
  - HVM with Linux stubdom: exercises `libxl_get_stubdom_id`, `libxl_is_stubdom`, QMP `libxl_bitmap_set`/`reset`/`test`/`copy`, `libxl__enum_from_string`, and legacy sync `libxl_write_exactly`; skips `libxl__sendmsg_fds` (`libxl_disk.c:1397`, `libxl_qmp.c:1057`).
  - PVH (Qubes default AppVM): no QEMU/QMP; `libxl__update_avail_vcpus_xenstore` (`libxl_domain.c:2314`) reads dom0-owned `roperm` `/local/domain/<id>/cpu/*/availability`.
  - Driver domains (`sys-net`/`sys-firewall` running `xl devd`): `libxl_device_events_handler` (`libxl_device.c:1851`) reaches `libxl__enum_from_string` (`libxl_device.c:139,155`), `libxl_get_stubdom_id` (`libxl_linux.c:225`), and `libxl_cpu_bitmap_alloc` (`tools/xl/xl.c:231-233`) safely.
- Leads: none.

### k. XSM (privileged operation reachable by stubdom or driver domain without the right `xsm_*` check)
- Userspace library, not a Xen hypervisor XSM check site.
- Checked XenStore access control for all paths read in `libxl_utils.c` and its callers:
  - `/local/domain/<domid>/{name,image/device-model-domid,target}`: `roperm` (`dom0` write-only, `libxl_create.c:859-871`).
  - `/libxl/<domid>/*`: `noperm` (`dom0` only, `libxl_create.c:877-879`).
  - `/local/pool/<id>/name`: dom0-owned (`libxl_cpupool.c:177-183`).
  - `/local/domain/0/backend/pci/<domid>/0/*`: dom0-owned `be_perms` (`libxl_pci.c:111-119`).
  - Driver-domain-writable `<be_path>/type` (`libxl_device.c:148-155`): NULL-checked before `libxl__enum_from_string`.
- Leads: none.

### l. Chunk's own XSA history (same bug class again, completeness of prior fixes)
- `xsa-history.tsv` records `XSA-409` (`XSA-409:755a9b52844d(+3)`), corresponding to `2c99281085` (`x86+libxl: correct p2m (shadow) memory pool size calculation`). Checked `libxl_get_required_shadow_memory` (`libxl_utils.c:39-43`): now a deprecated 1-line wrapper calling `libxl__get_required_paging_memory` (`libxl_create.c:1101`) with no in-tree callers; no other paging/shadow memory sizing logic remains in `libxl_utils.c`.
- Checked historical fix `4196b1523a` (`libxl_bitmap_test`/`set`/`reset` negative-bit bounds checks at lines `689,696,703`): complete across all three single-bit bitmap helpers (`libxl_bitmap_alloc` still lacks `n_bits < 0`, dom0-only).
- Checked historical fix `68baeb5c48` (`libxl__remove_directory:580` `break;` avoiding infinite `rmdir` retry loop): complete in `libxl__remove_directory` and sibling loops `libxl__remove_file:512-519` and `libxl__remove_file_or_directory:524-533`. Found an unrelated dom0-only infinite loop on the error path of `libxl__recvmsg_fds:1166-1171` (unreachable from guests, stubdoms, or driver domains).
- Leads: none.
