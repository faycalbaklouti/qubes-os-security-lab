# Bug-Class Checklist — X44-0245 (`tools/libs/light/libxl_xshelp.c:1-334`)

## Reachability & `scope.tsv` verification
- `scope.tsv` classifies `tools/libs/light/libxl_xshelp.c` as class `G` with note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.
- Verification against the code in `r44`:
  - Class `G` is accurate. `libxl__xs_read` (`139-147`), `libxl__xs_read_checked` (`213-223`), and `libxl__xs_directory` (`161-169`) read XenStore nodes and directories writable by guests (frontend trees), stub domains (`device-model/<id>/`), and driver-domain backends (`sys-net`, `sys-usb`). `libxl__xs_vprintf` (`108-124`) and `libxl__xs_printf` (`126-137`) write QMP reply strings from stubdom QEMU (`libxl_dm.c:3235,3292,3296`).
  - Addition/refinement to the `scope.tsv` note: the file also contains write-side XenStore ACL helpers (`libxl__xs_writev_perms` at `48-75`, `libxl__xs_mknod` at `171-191`) that isolate read-only frontend keys from untrusted guests/stubdomains, plus transaction/cleanup helpers (`libxl__xs_transaction_commit` at `259-274`, `libxl__xs_path_cleanup` at `287-326`) that interact with guest- and driver-domain-writable subtrees. Conversely, `libxl__xs_writev_atonce` (`83-106`) is `_hidden` with zero callers across the `r44` tree.

## a. Sizes, counts, indices, overflow, truncation, signedness, off-by-one, upper bounds
- Checked `libxl__xs_kvs_of_flexarray` (`20-46`):
  - Line 28 assigns `unsigned int array->count` (`flexarray.h:24`) to `int length`.
  - Lines 32-43 allocate `length + 2` pointers, loop `for (i = 0; i < length; i += 2)`, and write `kvs[i] = NULL; kvs[i + 1] = NULL;`. If `length` were odd, `i` exits at `length + 1`, making `kvs[i + 1] = NULL` at line 43 a one-pointer heap out-of-bounds write past the `length + 2` allocation, while line 39 ignores the return value of `flexarray_get(array, i + 1, &ptr)`. Audited all 11 callers (`libxl_device.c:2037-2039,2101-2103`, `libxl_disk.c:513-514,1370,1579`, `libxl_console.c:355-357,423,425`, `libxl_usb.c:283-284`, `libxl_pci.c:120,135,215`) and all 8 `set_xenstore_config` callbacks (`libxl_nic.c`, `libxl_console.c`, `libxl_9pfs.c`, `libxl_vtpm.c`, `libxl_vdispl.c`, `libxl_vkb.c`, `libxl_virtio.c`, `libxl_vsnd.c`): every caller builds the flexarray with `autogrow=1` solely from dom0 device config and appends pairs only, so odd counts are unreachable from current callers and not attacker-controlled.
- Checked `libxl__xs_writev_perms` (`48-75`): line 60 iterates `i += 2` until `kvs[i] == NULL`; lines 63-65 check `size_t length > UINT_MAX` before passing `length` to `xs_write(..., unsigned int len)`.
- Checked `libxl__xs_vprintf` (`108-124`): `libxl__vsprintf` (`libxl_internal.c:150-155`) asserts `int ret >= 0`, so `strlen(s) <= INT_MAX <= UINT_MAX` before `xs_write`; `xs_talkv` (`tools/libs/store/xs.c:682`) rejects payloads exceeding `XENSTORE_PAYLOAD_MAX` (4096).
- Checked `libxl__xs_libxl_path` (`193-199`): formats `uint32_t domid` with signed `%i` (`line 195`); Xen domain IDs are 16-bit (`< 0x8000`) and dom0-supplied.
- Checked `libxl__xs_write_checked` (`225-234`): passes `size_t length = strlen(string)` directly to `xs_write(..., unsigned int len)` without an explicit `length > UINT_MAX` check; audited all 12 callers (`libxl_device.c`, `libxl_usb.c`, `libxl_dm.c`, `libxl_dom_suspend.c`, `libxl_domain.c`) and confirmed none pass attacker-controlled or multi-gigabyte strings.
- Checked `libxl__xs_path_cleanup` (`287-326`): `strrchr(path, '/')` loop (`305-321`) truncates in place and breaks on `!strlen(path)` (`line 308`), preventing underflow or root `"/"` removal.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Userspace dom0 library (`libxenlight.so`), not Xen hypervisor code; `array_index_nospec()` / `evaluate_nospec()` are not used in `tools/libs/light/`.
- Checked all array indexing in `libxl_xshelp.c` (`kvs[i]` and `kvs[i + 1]` at lines `38,40,42,43,60,62,63,66`): both loops index only dom0-constructed `kvs` arrays.
- Leads produced: none.

## c. Double fetch, guest-memory copies, unchecked handles
- Userspace dom0 toolstack code with no `copy_from_guest` / `copy_to_guest` / `guest_handle_okay` calls.
- Checked XenStore read helpers (`libxl__xs_read` at `139-147`, `libxl__xs_directory` at `161-169`, `libxl__xs_read_mandatory` at `201-211`, `libxl__xs_read_checked` at `213-223`): `xs_read` and `xs_directory` (`tools/libs/store/xs.c:760-865,1698-1713`) allocate a private heap copy in dom0, cap message bodies at `XENSTORE_PAYLOAD_MAX`, and always append a trailing NUL byte (`xs.c:1713`).
- Checked `libxl__xs_path_cleanup` (`287-326`): reads value (`line 310`), lists children (`line 313`), and removes the node (`line 315`) inside the caller's XenStore transaction `t` (`assert(user_path && t)` at line 295), so concurrent guest/driver-domain modifications cause a commit conflict (`EAGAIN`) rather than a check-then-act mismatch.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, use-after-free
- Checked `libxenstore` concurrency and GC lifetime across all 19 functions:
  - `libxenstore` serializes wire requests per `xs_handle` via `h->request_mutex` (`tools/libs/store/xs.c:691`).
  - `libxl__xs_read` (`145`), `libxl__xs_get_dompath` (`157`), and `libxl__xs_directory` (`167`) register heap buffers with `gc` via `libxl__ptr_add` (no-op for `NOGC` and `NULL`, `libxl_internal.c:49-53`), with no early frees or UAF in `libxl_xshelp.c`.
  - Checked `xs_write` followed by `xs_set_permissions` in `libxl__xs_writev_perms` (`66-71`) and `libxl__xs_mknod` (`178-188`) for node-creation/permission TOCTOU races: all callers passing `perms` (`libxl__device_generic_add` at `libxl_device.c:175,199-205`, `libxl__domain_make` at `libxl_create.c:868`, `libxl__write_stub_dmargs` at `libxl_dm.c:1927`) execute inside an active XenStore transaction `t != XBT_NULL`, so node creation and ACL setting become visible atomically on commit.
- Leads produced: none.

## e. Reference counts and resource leaks on error paths
- No hypervisor reference counts in userspace `libxl`.
- Audited XenStore transaction handles and heap allocations across all error paths:
  - `libxl__xs_transaction_start` (`248-257`): leaves `*t == 0` when `xs_transaction_start` fails.
  - `libxl__xs_transaction_commit` (`259-274`): clears `*t = 0` on both failure (`line 264`, including `EAGAIN`) and success (`line 272`), matching xenstored's transaction teardown on `XS_TRANSACTION_END`.
  - `libxl__xs_transaction_abort` (`276-285`): early-returns on `!*t` (`line 278`) and always sets `*t = 0` (`line 284`) even if `xs_transaction_end` errors.
  - `libxl__xs_read` (`145`), `libxl__xs_get_dompath` (`153-157`), `libxl__xs_directory` (`167`): non-NULL pointers are added to `gc` without clobbering `errno` on NULL returns.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `libxl__xs_writev_perms` (`48-75`) and `libxl__xs_mknod` (`171-191`): both return `ERROR_FAIL` immediately when an intermediate `xs_write` or `xs_set_permissions` fails, relying on the caller's transaction `t` to roll back partial writes. All permission-setting callers (`libxl__device_generic_add`, `libxl__domain_make`, `libxl__write_stub_dmargs`) execute within a transaction `t` (caller-side ignored return values in `libxl_device.c:2036` and `libxl_create.c:871-969` are outside this chunk).
- Checked `libxl__xs_writev_atonce` (`83-106`): aborts `t` on every error path via `out: libxl__xs_transaction_abort(gc, &t)` (`line 102`); function has no callers.
- Checked `libxl__xs_read_mandatory` (`201-211`) and `libxl__xs_read_checked` (`213-223`): leave `*result_out` unmodified on `ERROR_FAIL`; `_checked` sets `*result_out = NULL` on `ENOENT`.
- Checked `libxl__xs_path_cleanup` (`287-326`): runs inside caller transaction `t`; if `xs_rm` fails on an ancestor (`line 315`, e.g., driver domain hitting `EACCES` on dom0-owned parent at `libxl_device.c:869`), stops walking up and returns `ERROR_FAIL`.
- Leads produced: none.

## g. Hypercall continuations, preemption, unbounded work
- Userspace library; no hypercall continuations.
- Checked every loop in `libxl_xshelp.c`:
  - `libxl__xs_kvs_of_flexarray` (`34`) and `libxl__xs_writev_perms` (`60`): bounded by dom0-constructed key/value arrays.
  - `libxl__xs_writev_atonce` (`89`): `for (;;)` transaction retry loop, but `_hidden` with zero callers.
  - `libxl__xs_path_cleanup` (`305`): bounded by `'/'` depth of dom0-formatted device path (at most ~7 iterations).
  - `libxl__xs_transaction_commit` (`259-274`): single commit attempt returning `+1` on `EAGAIN` (retry loops live in callers such as `libxl_device.c` and `libxl_dom_suspend.c`).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Userspace C `assert()` checks in `libxl_xshelp.c`:
  - `libxl__xs_transaction_start:250` (`assert(!*t)`): audited all 14 callers; every caller initializes `t = XBT_NULL` and ends/aborts `t` before starting a new transaction.
  - `libxl__xs_transaction_commit:261` (`assert(*t)`): audited all 14 callers; only reached after `libxl__xs_transaction_start` returns 0.
  - `libxl__xs_path_cleanup:295` (`assert(user_path && t)`): audited all 6 call sites (`libxl_device.c:861,862,869,875,1098`, `libxl_usb.c:320`); all pass an active transaction `t` and dom0-constructed paths (`libxl_usb.c:314` reads `be_path` only from dom0-owned `/libxl/<domid>/device/vusb/<devid>`, not attacker-writable).
- Allocation helpers (`libxl__calloc`, `libxl__strdup`, `libxl__vsprintf`) abort on OOM or negative `vsnprintf`; no untrusted input in `libxl_xshelp.c` can force multi-gigabyte allocations.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- No structs copied to guests.
- `libxl__xs_kvs_of_flexarray` (`32`) allocates zeroed memory via `libxl__calloc`.
- `libxl__xs_writev_perms` (`66`), `libxl__xs_vprintf` (`117`), `libxl__xs_mknod` (`178`), and `libxl__xs_write_checked` (`229`) write exact string lengths (`strlen(...)` or `0`), exposing no uninitialized bytes or padding to XenStore.
- Leads produced: none.

## j. 32-bit compat translation, PV / HVM / PVH differences, other vCPUs
- 64-bit userspace dom0 library with no 32-bit compat layer or vCPU state access.
- Checked domain-type paths across callers: HVM domains with stub domains reach `spawn_stub_launch_dm` (`libxl_dm.c:2342-2378`) -> `libxl__device_console_add` (`libxl_console.c:335-357`) -> `libxl__xs_writev_perms` (`libxl_xshelp.c:62`) with `console[2].output == NULL` on non-restore boots.
- Leads produced: `X44-0245-02`.

## k. XSM / XenStore ACL checks
- Userspace toolstack (no hypervisor `xsm_*` checks); audited XenStore ACL enforcement in `libxl__xs_writev_perms` (`48-75`) and `libxl__xs_mknod` (`171-191`), cross-checked against both C `xenstored` (`tools/xenstored/core.c:1429-1495,1691-1797`) and OCaml `oxenstored` (`tools/ocaml/xenstored/process.ml:301-323`, `store.ml:258-304`):
  - `libxl__xs_writev_perms` (`60-73`): when `kvs[i]` contains a `'/'` (as in `libxl_vdispl.c:75-79` `ro_front` keys `"%d/resolution"` and `"%d/unique-id"`), `xs_write` creates missing intermediate directories inheriting `dir`'s permissions (`frontend_perms`, owned by the guest `domid`), and line 69 calls `xs_set_permissions` only on the leaf path. Both `xenstored` (`do_rm` -> `rm_node` -> `delnode_sub`) and `oxenstored` (`path_rm`) check write permission only on the removed node and delete its subtree without checking child permissions, allowing the guest to `XS_RM` the intermediate node (`<frontend_path>/<N>`) and recreate `<N>/resolution` and `<N>/unique-id` with arbitrary values.
  - `libxl__xs_writev_perms` (`62`): `if (path && kvs[i + 1])` skips creating the node and setting `perms` whenever `kvs[i + 1] == NULL`, even when `perms != NULL` (`ro_fents`). On a guest/stubdom-owned `frontend_path`, any `ro_front` key passed with a `NULL` value (such as `STUBDOM_CONSOLE_RESTORE` `"output"` from `libxl_console.c:335` + `libxl_dm.c:2342-2346`, or `vdispl` `"unique-id"` if `NULL`) is omitted, leaving the guest/stubdom able to create that node itself.
  - `libxl__xs_mknod` (`171-191`): audited all callers (`libxl_create.c:871-969`, `libxl_dm.c:1941,1953,1959`). All multi-component paths (`device/suspend/event-channel`, `image/dm-argv`, `image/dmargs`, `rtc/timeoffset`) sit beneath already dom0-owned `roperm` parents (`device`, `vm_path`), so implicitly created intermediate directories inherit dom0-owned `roperm`.
- Leads produced: `X44-0245-01`, `X44-0245-02`.

## l. Chunk XSA history (`XSA-57`)
- `xsa-history.tsv` records `XSA-57` (`28d386fc4341`, 2013-06-25, *"libxl: Restrict permissions on PV console device xenstore nodes"*), which introduced `libxl__xs_writev_perms()` in `libxl_xshelp.c:48-75` to apply `ro_frontend_perms` to `ro_fents` inside a guest-owned `frontend_path`. Follow-up commit `531d3bea5e` (2024-04-26) added the `length > UINT_MAX` check and checked the return values of `xs_write` and `xs_set_permissions`.
- Re-auditing the exact XSA-57 fix site (`libxl_xshelp.c:48-75`) found two remaining gaps where `ro_frontend_perms` protection fails to prevent guest/stubdom creation or replacement of `ro_fents` nodes:
  1. Unprotected implicitly created intermediate directories for `'/'`-containing `ro_fents` keys (`libxl_xshelp.c:68-71`) -> `X44-0245-01`.
  2. Silent omission of `ro_fents` keys whose value pointer is `NULL` (`libxl_xshelp.c:62`) -> `X44-0245-02`.
- Leads produced: `X44-0245-01`, `X44-0245-02`.
