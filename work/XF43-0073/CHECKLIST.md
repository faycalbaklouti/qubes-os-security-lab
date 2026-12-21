# Bug-Class Checklist — X43-0073 (`tools/libs/light/libxl_domain.c:1-1459`, tree `r43`)

## a. Sizes, counts and indices from a guest
- Checked `PAGE_TO_MEMKB(pages)` (`libxl_domain.c:19`) used in `libxl__xcinfo2xlinfo` (`libxl_domain.c:300-304`): operates on `uint64_t` hypervisor page counts (`outstanding_pages`, `tot_pages`, `shr_pages`, `paged_pages`, `max_pages`) bounded by Xen physical memory / dom0-configured `max_pages`.
- Checked `libxl_list_domain` (`libxl_domain.c:314-344`): `size += ret` and `(size + ret) * sizeof(libxl_dominfo)` reallocation is bounded by hypervisor domain count (`< DOMID_FIRST_RESERVED`, 32752), with strictly increasing domids from `xc_domain_getinfolist`.
- Checked `libxl_list_vm` (`libxl_domain.c:367-399`): allocates `n_doms ? n_doms : 1` entries (`libxl_domain.c:383`) and writes `idx <= i < n_doms`.
- Checked `domain_death_xswatch_callback` (`libxl_domain.c:913-1011`): stack VLA `xc_domaininfo_t domaininfos[nentries]` is capped at `nentries <= 200` (`libxl_domain.c:926`), `rc == -1` checked (`libxl_domain.c:931`), and guest-supplied `shutdown_reason` is masked with `XEN_DOMINF_shutdownmask` (`0xff`) at `libxl_domain.c:296` and `libxl_domain.c:993-995`; `libxl__yajl_gen_enum` handles unknown enum values returning `NULL` from `libxl_shutdown_reason_to_string` (`libxl_json.c:86-92`).
- Checked `libxl__read_recent` (`libxl_domain.c:1432-1459`): `ctxt->ts.tv_sec - *sec <= ctxt->timeout` (`libxl_domain.c:1453`) involves mixed signed `time_t`/`long` and `unsigned long *sec`, reading only the root-owned dom0 file `/var/run/xen/domid-history` and dom0 env var `LIBXL_DOMID_REUSE_TIMEOUT`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `libxl_domain.c:1-1459`: `ptr[size + i]` (`libxl_domain.c:328`), `ptr[idx]` (`libxl_domain.c:388-389`), `domaininfos[rc]` (`libxl_domain.c:937`), `domaininfos[0]` / `domaininfos[rc - 1]` (`libxl_domain.c:941-942`). All indices come from hypervisor `xc_domain_getinfolist` return counts in dom0 userspace (`libxl`), not guest-supplied array indices.
- Leads produced: none.

## c. Guest memory double fetch / unchecked guest copies / XenStore re-reads
- Userspace dom0 library: no `copy_from_guest` / `copy_to_guest` / `guest_handle_okay` calls exist in this chunk.
- Audited every XenStore read and write in `libxl_domain.c:1-1459` against XenStore node permissions set in `libxl_create.c:878-993` and `libxl_dm.c:2414-2462`:
  - `libxl__domain_rename` (`libxl_domain.c:46, 70, 88, 105, 122`): accesses `/local/domain/<id>/name`, `/local/domain/<id>/image/device-model-domid`, and `/vm/<uuid>/name` — all inherit `roperm` (dom0 RW, guest R).
  - `libxl_domain_preserve` (`libxl_domain.c:254-265`): accesses `/vm/<uuid>`, `/local/domain/<id>/vm`, `/vm/<uuid>/uuid` — all `roperm`.
  - `libxl_list_vm` (`libxl_domain.c:386`) and `dm_destroy_cb` (`libxl_domain.c:1326-1330`): access `/local/domain/<id>/target`, `/libxl/<target>/dm-version`, and `/local/domain/<id>/image/qmp-proxy-pid` — all `roperm` or `noperm`.
  - `destroy_domid_pci_done` (`libxl_domain.c:1278-1287`): accesses `/libxl/<id>/type`, `/local/domain/<id>/image/device-model-domid`, and `/local/domain/<id>/image/device-model-pid` — all `noperm` or `roperm`.
  - `libxl__domain_pvcontrol_read` (`libxl_domain.c:754-764`): would read guest-writable `/local/domain/<id>/control/shutdown`, but has zero callers in `r43`.
  - `pvcontrol_cb` / `pvcontrol_acked` (`libxl_domain.c:832-838, 874-888`): inspects `state` read once per event by `xswait_xswatch_callback` (`libxl_aoutils.c:75`) using `EGC_GC` with a 60 s timer.
  - `libxl__domain_pvcontrol` (`libxl_domain.c:766-830`, Qubes patches 615 and 616): repeatedly reads guest-writable `/local/domain/<domid>/control/feature-<cmd>` (`libxl_create.c:940-948`) and writes/chmods guest-writable `/local/domain/<domid>/control/shutdown` (`libxl_create.c:937-939`) inside an unbounded `EAGAIN` XenStore transaction retry loop.
- Leads produced: `X43-0073-01`.

## d. Locking, races with teardown, and use after free
- Checked `CTX_LOCK` / `CTX_UNLOCK` pairing across `libxl_domain.c:1-1459`:
  - `domain_death_xswatch_callback` (`libxl_domain.c:919, 1010`), `libxl_evenable_domain_death` (`libxl_domain.c:1019, 1039`), `libxl__evdisable_domain_death` (`libxl_domain.c:1046, 1059`): balanced on all exit paths; `CTX_LOCK` is initialized as `PTHREAD_MUTEX_RECURSIVE` (`libxl_internal.c:365`), so the nested lock in `libxl_evenable_domain_death:1032` -> `libxl__evdisable_domain_death:1046` does not self-deadlock.
  - `domain_death_occurred` (`libxl_domain.c:890-911`): advances `*evg_upd` before `XEN_TAILQ_REMOVE(&CTX->death_list, evg, entry)` under `CTX_LOCK`, avoiding use-after-removal during list traversal.
  - `AO_CREATE` (`libxl_internal.h:2510-2516`) acquires `CTX_LOCK` before `libxl_domain_shutdown` (`libxl_domain.c:847`), `libxl_domain_reboot` (`libxl_domain.c:862`), and `libxl_domain_suspend_only` (`libxl_domain.c:552`), holding `CTX_LOCK` across `libxl__domain_pvcontrol` (`libxl_domain.c:790-820`) while the unbounded `EAGAIN` retry loop spins on guest-writable XenStore nodes.
- Checked async teardown state lifetimes in `libxl__domain_destroy`, `stubdom_destroy_callback`, `domain_destroy_callback`, and `destroy_finish_check` (`libxl_domain.c:1137-1207`), plus `GCNEW` / struct initialization across all callers (`libxl_domain.c:187, 451, 518, 562, 704, 851, 866, 1080`, `libxl_create.c:2154-2158, 2410-2414`).
  - `libxl_domain_shutdown` (`libxl_domain.c:851`) and `libxl_domain_reboot` (`libxl_domain.c:866`) allocate `pvcontrol` with `GCNEW` without calling `libxl__xswait_init(pvcontrol)`, leaving `pvcontrol->watch_ev.slotnum == 0` instead of `-1`. On any error in `libxl__xswait_start`, `libxl__xswait_stop` calls `libxl__ev_xswatch_deregister`, which treats slot `0` as registered, calls `xs_unwatch(CTX->xsh, NULL, token)` (`xs.c:1185`), and would push `&CTX->watch_slots[0]` onto `CTX->watch_freeslots` and decrement `CTX->nwatches`.
  - `dm_destroy_cb` (`libxl_domain.c:1326-1333`) signals the detached `vchan-socket-proxy` process (`libxl_dm.c:2655-2693`) using only the stored PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` via `libxl__kill_xs_path` (`libxl_aoutils.c:630-659`, `kill(pid, SIGHUP)` as root) without checking UID, process identity, or start time; a compromised Linux stubdom can make `vchan-socket-proxy` exit early (`vchan-socket-proxy.c:371-374, 552-559`) while the domain remains running, leaving a stale PID across teardown.
- Leads produced: `X43-0073-01`, `X43-0073-02`, `X43-0073-03`.

## e. Reference counts and resource leaks on error paths
- Checked `xs_transaction_t` handling across all transaction loops:
  - `libxl__domain_rename` (`libxl_domain.c:52-160`): aborts `our_trans` at `x_rc:` (`libxl_domain.c:159`); `xs_transaction_end` closes transaction on commit/EAGAIN.
  - `libxl_domain_preserve` (`libxl_domain.c:251-270`): leaks `xs_transaction_t t` if `libxl__domain_rename` fails at line 259-263 (dom0-only xl preserve path, unused under Qubes/libvirt).
  - `libxl__domain_pvcontrol` (`libxl_domain.c:790-820`): aborts `t` on lines 800, 806, 811, and closes `t` via `xs_transaction_end(ctx->xsh, t, 0)` on line 815; however, every `EAGAIN` retry appends 4 pointers to `ao->gc` (`libxl__xs_get_dompath`, `GCSPRINTF`, `libxl__xs_read`, `libxl__xs_printf` -> `libxl__vsprintf`) that are never freed until the AO finishes, causing O(N^2) linear scans in `libxl__ptr_add` (`libxl_internal.c:56-66`) and unbounded heap growth.
- Checked memory/FD cleanup in `libxl_list_domain` (`libxl_domain.c:334-339`: calls `free(ptr)` rather than `libxl_dominfo_list_free(ptr, size)` on mid-loop `ret < 0`, leaking `ssid_label` only if FLASK is enabled), `libxl_domain_suspend` / `domain_suspend_cb` (`libxl_domain.c:497-501, 530-533`), `destroy_vgt_instance` (`libxl_domain.c:1130-1134`), and `libxl__open_domid_history` / `libxl__close_domid_history` / `libxl__domid_history_dispose` (`libxl_domain.c:1385-1430`).
- Leads produced: `X43-0073-01`.

## f. Error paths that leave state half-updated
- Checked `libxl_domain_shutdown` (`libxl_domain.c:844-857`) and `libxl_domain_reboot` (`libxl_domain.c:859-872`) -> `libxl__domain_pvcontrol` (`libxl_domain.c:825-827`) -> `libxl__xswait_start` (`libxl_aoutils.c:45-61`): failing `libxl__ev_time_register_rel` or `libxl__ev_xswatch_register` triggers `libxl__xswait_stop` on uninitialized `pvcontrol->watch_ev.slotnum == 0`.
- Checked `libxl_evenable_domain_death` (`libxl_domain.c:1029-1033`): removes and frees `evg` via `libxl__evdisable_domain_death` if `@releaseDomain` watch registration fails.
- Checked `destroy_domid_pci_done` (`libxl_domain.c:1267-1306`): verified via `libxl_pci.c:2245, 2352, 2594` that `libxl__device_pci_destroy_all` runs with `force = true` so compromised stubdom QMP errors/timeouts do not cause `destroy_domid_pci_done` to abort teardown before `xc_domain_pause` / `libxl__devices_destroy` / `xc_domain_destroy`.
- Checked `libxl_domain_preserve` (`libxl_domain.c:254-263`): leaves open XenStore transaction `t` if `libxl__domain_rename` fails (dom0-only, unused in Qubes).
- Checked `dm_destroy_cb` (`libxl_domain.c:1326-1333`): early exit of detached `vchan-socket-proxy` leaves `/local/domain/<dm_domid>/image/qmp-proxy-pid` stale until domain teardown calls `libxl__kill_xs_path`.
- Leads produced: `X43-0073-02`, `X43-0073-03`.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in `libxl_domain.c:1-1459`:
  - `libxl__domain_rename` (`libxl_domain.c:52-155`): `goto retry_transaction` touches only dom0-owned `roperm` XenStore paths (`/local/domain/<id>/name`, `/vm/<uuid>/name`), so guests cannot cause `EAGAIN`.
  - `libxl_domain_preserve` (`libxl_domain.c:251-269`): `goto retry_transaction` touches only dom0-owned `roperm` paths (and unused under Qubes).
  - `libxl_list_domain` (`libxl_domain.c:325-332`): bounded by hypervisor domain count (`< 32752`).
  - `libxl__domain_pvcontrol` (`libxl_domain.c:790-820`): unbounded `goto retry_transaction` on `errno == EAGAIN` where both `/local/domain/<domid>/control/feature-<cmd>` and `/local/domain/<domid>/control/shutdown` are writable by the untrusted guest (and its stubdom), with no retry cap, no backoff, and no timeout (bypassing `pvcontrol->timeout_ms = 60 * 1000` at line 824).
  - `domain_death_xswatch_callback` (`libxl_domain.c:923-1004`): outer and inner loops make strict progress along sorted `CTX->death_list` and strictly increasing `domaininfos` from `xc_domain_getinfolist`, including when multiple `evg` entries share a `domid`.
  - `libxl__read_recent` (`libxl_domain.c:1441-1456`): `fscanf(ctxt->f, "%lu %u", sec, domid)` spins if non-numeric data is present in `/var/run/xen/domid-history` (root-owned dom0 file written only by `libxl__mark_domid_recent`, not guest-writable).
- Leads produced: `X43-0073-01`.

## h. `ASSERT()` / `assert()` / `BUG()` / `abort()` paths reachable by a guest
- Checked every `assert()` and `abort()` directly in `libxl_domain.c:1-1459`:
  - `libxl_domain.c:466`: `assert(info)` in `libxl_domain_remus_start` (dom0 pointer, after dereference at line 419; Remus unused in Qubes).
  - `libxl_domain.c:977`: `assert(evg->domid == got->domain)` in `domain_death_xswatch_callback` (guaranteed by prior `>` and `<` branches at lines 965 and 972).
  - `libxl_domain.c:1003`: `assert(rc)` in `domain_death_xswatch_callback` (guaranteed because `!rc` drains `evg` and jumps to `all_reported:` at lines 945-958).
  - `libxl_domain.c:1250`, `libxl_domain.c:1309`: `assert(rc)` on `out:` error labels only entered with `rc != 0`.
  - `libxl_domain.c:1293`: `abort()` in `default:` of `libxl__domain_type` switch (reads dom0-only `/libxl/<id>/type`).
- Checked indirect `assert()` / `abort()` reachable via helpers called from `libxl_domain.c:1-1459`:
  - In `libxl__domain_pvcontrol` (`libxl_domain.c:790-820`), unbounded `gc` growth inside `retry_transaction` reaches `libxl__ptr_add` (`libxl_internal.c:63` `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` and `libxl_internal.c:66` `libxl__alloc_failed()` -> `abort()`).
- Leads produced: `X43-0073-01`.

## i. Uninitialised data copied to a guest
- Audited all writes to guest-visible XenStore nodes in `libxl_domain.c:1-1459`: `libxl__domain_rename` writes `new_name` (`strlen(new_name)`), `libxl_domain_preserve` writes `vm_path` and `uuid_string` (`strlen(...)`), and `libxl__domain_pvcontrol` writes constant string `cmd` (`"poweroff"`, `"reboot"`, `"suspend"`). No uninitialised memory or struct padding is copied to any guest.
- Leads produced: none.

## j. 32-bit compat; PV vs HVM vs PVH differences; other vCPUs
- Dom0 `libxl` is x86_64 userspace; no 32-bit hypercall compat translation exists here.
- Checked domain-type branching across PV, HVM, and PVH:
  - `libxl__xcinfo2xlinfo` (`libxl_domain.c:310-311`): maps `XEN_DOMINF_hvm_guest` to `LIBXL_DOMAIN_TYPE_HVM` (including PVH; standard libxl behavior).
  - `libxl__domain_pvcontrol_available` (`libxl_domain.c:728-740`): returns `1` for PV and PVH unconditionally, and `!!pvdriver` (`HVM_PARAM_CALLBACK_IRQ`) for HVM — so both PVH AppVMs (Qubes default) and HVM qubes with PV drivers (e.g., `sys-net`, `sys-usb`, Windows HVM with QWT) reach the transaction loop in `libxl__domain_pvcontrol`.
  - `libxl__domain_unpause` (`libxl_domain.c:661-665`) and `destroy_domid_pci_done` (`libxl_domain.c:1278-1294`): properly distinguish HVM (with/without stubdom) from PV/PVH using dom0-only `/libxl/<id>/type`.
- Leads produced: `X43-0073-01`.

## k. XSM
- `libxl` runs in dom0 as the trusted toolstack; XSM is disabled under Qubes OS defaults.
- Checked `libxl__xcinfo2xlinfo` (`libxl_domain.c:283-286`): safely sets `xlinfo->ssid_label = NULL` when `libxl_flask_sid_to_context` returns `< 0` (which occurs when FLASK is disabled).
- Leads produced: none.

## l. Chunk's XSA history and Qubes patch audit
- `xsa-history.tsv` records no historical XSAs touching `tools/libs/light/libxl_domain.c`.
- Audited all four Qubes `release4.3` patches touching `tools/libs/light/libxl_domain.c` (from `meta/r43/patches.tsv` and `patch-lines.json`):
  - Patch `0614` (`libxl_domain.c:566`): adds a single `LOGD(DEBUG, ...)` statement in `libxl_domain_suspend_only`.
  - Patch `0615` (`libxl_domain.c:770-775, 790-793, 803-820`) and Patch `0616` (`libxl_domain.c:776, 794-802`): introduce the XenStore transaction, `control/feature-<cmd>` check, `xs_set_permissions` on `control/shutdown`, and unbounded `EAGAIN` `retry_transaction` loop in `libxl__domain_pvcontrol`.
  - Patch `1202` (`libxl_domain.c:1113-1136`, called at line 1610): adds `destroy_vgt_instance(int domid)` writing `-%d\n` to `/sys/kernel/vgt/control/create_vgt_instance` if present, with `domid <= 0` and `fopen` NULL guards.
- Also verified `scope.tsv` reachability note for `tools/libs/light/libxl_domain.c`: accurate for `libxl__domain_pvcontrol` and `pvcontrol_cb` (reading guest- and stubdom-writable `/local/domain/<id>/control/*` XenStore nodes), plus `@releaseDomain` / `SCHEDOP_shutdown` `shutdown_reason` reaching `domain_death_xswatch_callback` and `libxl__xcinfo2xlinfo`; note that lines 1–1459 do not directly parse QMP replies (QMP parsing happens in `libxl_pci.c`, `libxl_dom_suspend.c`, and `libxl_qmp.c`).
- Leads produced: `X43-0073-01`.
