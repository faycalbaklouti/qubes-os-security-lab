# Bug-Class Checklist — X44-0227 (`tools/libs/light/libxl_domain.c:1-1461`)

Chunk reviewed: `X44-0227` (`r44`, class `G`, 52 functions, lines 1–1461 of `tools/libs/light/libxl_domain.c`).
Note: This is dom0 userspace (`libxenlight`), not hypervisor code; hypervisor-only checklist classes note how the class maps to userspace/libxl.

## Scope & Reachability Note Check (`scope.tsv`)
`scope.tsv` says:
> libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies

Checked against lines 1–1461:
- **Guest-writable xenstore nodes** are directly read/written here only in `libxl__domain_pvcontrol_read` (756–766), `libxl__domain_pvcontrol` (768–832, touching `/local/domain/<domid>/control/feature-<cmd>` and `/local/domain/<domid>/control/shutdown`, both `rwperm` owned by the guest), `pvcontrol_acked` (834–840), and `pvcontrol_cb` (876–890).
- **Guest-influenced hypervisor data (`xc_domaininfo_t`)** is processed in `libxl__xcinfo2xlinfo` (275–314), `libxl_list_domain` (316–346), `libxl_domain_info` (348–365), and `domain_death_xswatch_callback` (915–1013).
- **Stubdom-influenced teardown** occurs in `dm_destroy_cb` (1316–1342), which kills the dom0 `vchan-socket-proxy` by PID from `/local/domain/<stubdomid>/image/qmp-proxy-pid` (`roperm`, owned by dom0) after a compromised Linux stubdom could have caused `vchan-socket-proxy` to exit early.
- **No direct driver-domain backend xenstore reads or QMP parsing** occur in lines 1–1461 (those live in `libxl_device.c`, `libxl_qmp.c`, and lines >1461 of `libxl_domain.c`).
- All other xenstore nodes read in lines 1–1461 (`/local/domain/<id>/name`, `/local/domain/<id>/image/device-model-domid`, `/local/domain/<id>/image/device-model-pid`, `/local/domain/<id>/target`, `/vm/<uuid>/name`) are `roperm` (owned by dom0, read-only to the guest/stubdom), and domid-history files under `/var/run/xen/domid-history` are dom0-local.

---

## Bug-Class Audit

### (a) Sizes, counts, and indices from a guest
- Checked `PAGE_TO_MEMKB(pages)` (19, used at 302–306): `xcinfo->*pages` are `uint64_t` page counts from Xen; `libxl_dominfo.*_memkb` are `uint64_t`. Xen bounds physical/domain pages well below `UINT64_MAX / 4`.
- Checked `libxl_list_domain` (316–346): batch size fixed at 1024; `size + ret` is bounded by `DOMID_FIRST_RESERVED` (32752), no integer overflow in `(size + ret) * sizeof(libxl_dominfo)`.
- Checked `libxl_list_vm` (369–401): allocates `n_doms ? n_doms : 1` elements; `idx` increments at most once per `i < n_doms`.
- Checked `domain_death_xswatch_callback` (915–1013): stack VLA `xc_domaininfo_t domaininfos[nentries]` has `nentries` strictly 1 or 200 (928–929); `rc` from `xc_domain_getinfolist` is bounded by `nentries`; `gotend = &domaininfos[rc]` checked against `rc == -1` (933) and `got == gotend` (962).
- Checked `libxl__xcinfo2xlinfo` (298) and `domain_death_xswatch_callback` (995–997): guest-controlled `shutdown_reason` is masked with `XEN_DOMINF_shutdownmask` (0xff) to 0..255; verified consumers (`libxl__enum_gen_jso`, `xl_info.c:510`, `xl_vmcontrol.c`) handle values outside 0..5 safely without out-of-bounds indexing.
- Checked `libxl__read_recent` (1434–1461) and `libxl__get_domid_reuse_timeout` (1344–1350): dom0-local file and env var only (`ctxt->ts.tv_sec - *sec` uses unsigned subtraction on `unsigned long` vs signed `time_t` / `long timeout`, but file is dom0-written from `CLOCK_MONOTONIC`).
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Not applicable to dom0 userspace `libxl` (no kernel/hypervisor Spectre-v1 guest-indexed table lookups). Checked all array indexing in lines 1–1461 (`info[i]` at 330/388–391, `domaininfos[rc]` at 939–944, `perms` at 775, `roperm` at 213): none are indexed by guest-controlled values.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles / TOCTOU
- No `copy_from_guest` / `guest_handle_okay` (userspace library).
- Checked xenstore TOCTOU and double-read patterns on guest-writable nodes:
  - `libxl__domain_pvcontrol` (792–822): reads guest-writable `/local/domain/<domid>/control/feature-<cmd>` and writes+chmods guest-writable `/local/domain/<domid>/control/shutdown` inside a single xenstore transaction, retrying indefinitely on `EAGAIN` while holding `CTX_LOCK` and allocating GC buffers on every iteration. See **LEAD X44-0227-01**.
  - `dm_destroy_cb` (1328–1335): reads `/local/domain/<dm_domid>/image/qmp-proxy-pid` and sends `SIGHUP` to that PID via `libxl__kill_xs_path` without verifying process identity, allowing a TOCTOU / PID-reuse race if a compromised Linux stubdom causes `vchan-socket-proxy` to exit early before domain destruction. See **LEAD X44-0227-02**.
  - `pvcontrol_cb` (876–890): single read performed by `xswait_xswatch_callback` (`libxl_aoutils.c:75`), passed as `const char *state` to `pvcontrol_acked`; no TOCTOU defect.
- Leads produced: **X44-0227-01**, **X44-0227-02**.

### (d) Locking, lock order, races with teardown, use-after-free
- Checked `CTX_LOCK` / `CTX_UNLOCK` usage across all 52 functions:
  - `libxl_domain_resume`, `libxl_domain_remus_start`, `libxl_domain_suspend`, `libxl_domain_suspend_only`, `libxl_domain_pause`, `libxl_domain_core_dump`, `libxl_domain_unpause`, `libxl_domain_shutdown`, `libxl_domain_reboot`, `libxl_domain_destroy`: acquire recursive `CTX_LOCK` via `AO_CREATE` and release via `AO_INPROGRESS` / `AO_CREATE_FAIL`.
  - In `libxl__domain_pvcontrol` (768–832), called synchronously from `libxl_domain_shutdown`/`libxl_domain_reboot` and from `domain_suspend_callback_common` while `CTX_LOCK` is held: the unbounded `EAGAIN` retry loop (792–822) stalls the caller while holding `CTX_LOCK` (blocking all concurrent libxl operations in the same `libxl_ctx`, e.g., `libvirtd` libxl driver). See **LEAD X44-0227-01**.
  - `domain_death_xswatch_callback` (915–1013), `libxl_evenable_domain_death` (1015–1044), `libxl__evdisable_domain_death` (1046–1062): all properly bracketed with recursive `CTX_LOCK`/`CTX_UNLOCK`; `domain_death_occurred` saves `XEN_TAILQ_NEXT(evg, entry)` before unlinking `evg` from `death_list` (903–912); `NEW_EVENT`/`libxl__event_occurred` defer user callbacks until after `CTX_UNLOCK`, preventing re-entrancy UAF on `evg`.
  - `libxl__domain_destroy` (1139–1159), `stubdom_destroy_callback` (1161–1184), `domain_destroy_callback` (1186–1200), `destroy_finish_check` (1202–1209): parallel teardown of stubdom and guest uses `stubdom_finished`/`domain_finished` flags synchronized under `CTX_LOCK` in libxl event loop; no UAF on `dds`.
  - Checked parallel stubdom/guest destroy race between `libxl_domain_destroy` -> `dm_destroy_cb` reading `libxl_is_stubdom` and `libxl__stubdomain_is_linux_running(gc, target_domid)` (1328–1329): if the guest domain's `devices_destroy_cb` removes `/local/domain/<target_domid>` before the stubdom's `dm_destroy_cb` runs, `libxl__stubdomain_is_linux_running` reads `/libxl/<target_domid>/dm-version` (also removed by `devices_destroy_cb` at line 1601), which would cause `libxl__stubdomain_is_linux_running` to return false and skip killing `qmp-proxy` and cleaning up QMP sockets (minor teardown resource leak, not guest-controlled isolation break, though worth noting).
- Leads produced: **X44-0227-01**.

### (e) Reference counts and resource leaks on error paths
- No Xen page/domain/grant refcounts (userspace library). Checked heap allocations, file handles, and xenstore transactions:
  - `libxl__domain_rename` (21–165): `got_old_name` freed on both mismatch and match (100, 103); `our_trans` aborted on `x_rc` (159); `info` disposed (160).
  - `libxl_domain_preserve` (209–273): leaks xenstore transaction `t` if `libxl__domain_rename` fails at line 260 (dom0-only error path, not guest-triggerable).
  - `libxl_list_domain` (316–346): frees `ptr` on `ret < 0` (338); note if `libxl__xcinfo2xlinfo` allocated `ssid_label` strings in earlier iterations before a later `xc_domain_getinfolist` fails, `free(ptr)` would leak `ssid_label` (dom0-only, XSM/Flask is off under Qubes defaults so `ssid_label` is always `NULL`).
  - `libxl__domain_pvcontrol` (792–822): every retry allocates new strings via `GCSPRINTF`, `libxl__xs_get_dompath`, `libxl__xs_read`, and `libxl__vsprintf` onto the AO's `gc->alloc_ptrs` array without freeing them until the AO ends; unbounded retries grow `gc->alloc_ptrs` and heap memory until OOM or `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`) aborts the dom0 toolstack process. See **LEAD X44-0227-01**.
  - `libxl__open_domid_history` / `libxl__close_domid_history` / `libxl__domid_history_dispose`: properly close `FILE *f` on all error paths.
- Leads produced: **X44-0227-01**.

### (f) Error paths leaving state half-updated
- `libxl__domain_rename` (21–165): all xenstore writes happen inside a single transaction `trans`; failure aborts `our_trans`. Minor dom0-only issue: if `old_name == NULL` and `stub_dm_domid != 0`, `libxl__stub_dm_name(gc, NULL)` produces `"(null)-dm"` and fails old_name check.
- `libxl_domain_preserve` (209–273): ignores non-`EAGAIN` error from `xs_transaction_end` (267) and returns `0` (dom0-only).
- `libxl_domain_remus_start` (406–479): `assert(info)` at line 468 appears after `info` was dereferenced at line 421 (dom0-only, unused in Qubes).
- `destroy_domid_pci_done` (1256–1314): sets `rc = ERROR_FAIL` when `xc_domain_pause` fails (1277), then proceeds to call `libxl__destroy_device_model` or `dm_destroy_cb(egc, &dis->ddms, 0)` discarding `rc` (minor dom0-only error-handling quirk; domain is still destroyed).
- `dm_destroy_cb` (1316–1342): logs `rc < 0` from `libxl__destroy_device_model` (1325–1326) and proceeds with `libxl__devices_destroy` regardless; for Linux stubdoms `dm_present` is 0 on the guest (`destroy_domid_pci_done:1282`), and for the stubdom itself `dm_present` is 0 unless a PV QEMU backend is active.
- `libxl__domain_pvcontrol` (827–829): if `libxl__xswait_start` fails after committing the transaction, `control/shutdown` remains written with `cmd` (minor, guest-harmless).
- Leads produced: none (beyond X44-0227-01 / X44-0227-02).

### (g) Hypercall continuations, preemption, and unbounded work
- No hypercall continuations (userspace). Checked loops for unbounded work driven by untrusted domains:
  - `libxl__domain_pvcontrol` (792–822): unbounded `retry_transaction` loop on `EAGAIN` against guest-writable nodes (`control/feature-<cmd>` and `control/shutdown`) with no retry cap, no backoff, and `CTX_LOCK` held throughout. Under Qubes default C `xenstored` (WRL enabled), a guest's writes are rate-limited to `WRL_RATE / wrl_ndomains` after `WRL_DBURST` (10) writes, which bounds sustained write frequency per second once credit is exhausted; however, during burst or with multiple domains / slower libxl round-trips / without WRL, each conflicting write forces `EAGAIN` retries, and unlike bounded loops, there is no retry limit at all. See **LEAD X44-0227-01** for full analysis of C `xenstored` WRL interaction.
  - `libxl__domain_rename` (52–155) and `libxl_domain_preserve` (251–270): unbounded `EAGAIN` retry loops, but every node accessed inside those transactions is dom0-owned `roperm`, so an unprivileged guest/stubdom cannot trigger `EAGAIN`.
  - `libxl_list_domain` (327–334) and `domain_death_xswatch_callback` (925–1006): both iterate monotonically over Xen's sorted domain list (max ~32752 domains); bounded.
  - `libxl__read_recent` (1443–1458): `fscanf(ctxt->f, "%lu %u", sec, domid)` loops infinitely if `/var/run/xen/domid-history` contains malformed non-numeric text (`r == 0` never advances the stream), but this file is strictly dom0-owned and written only by `libxl__mark_domid_recent`.
- Leads produced: **X44-0227-01**.

### (h) `ASSERT()`-only checks and reachable `BUG()`/`abort()`/`assert()` paths
- Checked every `assert()` and `abort()` in lines 1–1461:
  - Line 468: `assert(info)` in `libxl_domain_remus_start` (dom0 caller arg, after dereference).
  - Line 979: `assert(evg->domid == got->domain)` in `domain_death_xswatch_callback` (mathematically invariant after `>` and `<` branches at 967 and 974).
  - Line 1005: `assert(rc)` in `domain_death_xswatch_callback` (invariant because `rc == 0` consumes all remaining `evg` entries at 957–960 and jumps to `all_reported` at 949).
  - Line 1252: `assert(rc)` in `libxl__destroy_domid` (`out:` only reached when `rc != 0`).
  - Line 1295: `abort()` in `destroy_domid_pci_done` (unreachable default of `libxl_domain_type` enum switch; `libxl__domain_type` returns only `PV`, `HVM`, `PVH`, or `INVALID`).
  - Line 1311: `assert(rc)` in `destroy_domid_pci_done` (`out:` only reached when `rc != 0` at 1269 or 1292).
- Checked indirect `assert()` reachable via `libxl__ptr_add` (`libxl_internal.c:63`): `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` is reachable if `libxl__domain_pvcontrol` retries millions of times (see **LEAD X44-0227-01**).
- Leads produced: **X44-0227-01**.

### (i) Uninitialized data copied to a guest
- No data structures are copied directly to a guest from lines 1–1461. Xenstore writes to guest-readable nodes write NUL-terminated formatted strings (`new_name`, `vm_path`, `uuid_string`, constant `cmd` `"poweroff"`/`"reboot"`/`"suspend"`).
- `libxl__xcinfo2xlinfo` initializes every field of `libxl_dominfo` (verified all 22 fields against `libxl_types.idl:367-395`).
- Leads produced: none.

### (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- No 32-bit compat translation in x86_64 dom0 `libxl`.
- Checked PV vs HVM vs PVH differences:
  - `libxl__domain_pvcontrol_available` (734–742): treats `LIBXL_DOMAIN_TYPE_HVM` (which covers both HVM and PVH in `xcinfo->flags & XEN_DOMINF_hvm_guest`, distinguished via `libxl__domain_type`) by checking `HVM_PARAM_CALLBACK_IRQ`; for PVH/PV, `libxl__domain_type` returns `LIBXL_DOMAIN_TYPE_PVH` (not `HVM`), so PVH returns `1` directly at line 735 and immediately reaches `libxl__domain_pvcontrol`'s transaction loop for `poweroff`/`reboot`/`suspend`. HVM guests with PV drivers set `HVM_PARAM_CALLBACK_IRQ` and also reach it (and any HVM guest can set `HVM_PARAM_CALLBACK_IRQ` via `HVMOP_set_param` itself).
  - `libxl__domain_unpause` (663–667) and `destroy_domid_pci_done` (1280–1296): correctly distinguish HVM (with/without stubdom) vs PVH vs PV.
  - `dm_destroy_cb` (1328–1335): Linux stubdom QMP proxy kill path applies specifically to HVM qubes with Linux stubdomains (`type="stubdom-linux"`, Qubes default for HVM qubes such as `sys-net`, `sys-usb`, Windows HVMs, and standalone HVMs).
- Leads produced: **X44-0227-01**, **X44-0227-02**.

### (k) XSM checks
- Not applicable inside dom0 `libxl` (dom0 already holds full toolstack privileges; XSM checks are enforced in Xen on hypercalls from unprivileged domains). Checked `libxl__xcinfo2xlinfo` (285–287): gracefully sets `xlinfo->ssid_label = NULL` when Flask/XSM is disabled (Qubes default).
- Leads produced: none.

### (l) Chunk's own XSA history
- `xsa-history.tsv` records `-` (no historical XSAs touching `tools/libs/light/libxl_domain.c`).
- Cross-checked Qubes-specific patches touching this chunk (612, 613, 614, 1202):
  - Patch `0612` (`libxl_domain_suspend_only:568`): adds a debug `LOGD` statement — clean.
  - Patches `0613` and `0614` (`libxl__domain_pvcontrol:772-822`): Qubes-specific patches introducing the xenstore transaction around guest-writable `control/feature-<cmd>` and `control/shutdown` with unbounded `EAGAIN` retry while holding `CTX_LOCK` — produced **LEAD X44-0227-01**.
  - Patch `1202` (`destroy_vgt_instance:1124-1137`): adds Intel GVT-g sysfs cleanup helper with fixed dom0 sysfs path and `domid <= 0` check — clean.
- Leads produced: **X44-0227-01**.
