# Independent Cross-Family Defensive QA Signoff (`Cross-Signoff-Final`)

- **Reviewer:** `Cross-Signoff-Final` (`gemini/gemini-4-carbon#high`)
- **Date:** 2026-12-05
- **Scope:** Hostile/defensive cross-family QA of the post-review patches synthesized by Anthropic (`claude-opus-5-5` / `claude-fable-5-2`) across Lanes `P4`, `P1B`, `P3`, and `P6`, cross-checked against the sibling `verify-carbon-*` artifacts and upstream baselines.
- **Workspace & Isolation:** All verification artifacts and logs were written exclusively inside `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/cross-signoff/` (`<= -j2` CPU, `< 1 GiB` RAM). All `/srv/qubes-lab/runs/post-sat-20261204/verify-*` directories were accessed strictly read-only; `/srv/qubes-lab/tracker`, `/srv/qubes-lab/repos`, live `dom0`, and all other `/srv/qubes-lab/runs/*` directories were untouched.

---

## Executive Summary & Verdict Matrix

| Target | Audited Artifact(s) | Verdict | Summary of Findings |
|---|---|---|---|
| **1A** | `verify-opus-p4/patches/final-qubes-gui-daemon-p4-{main,r43}.patch` (and `-upstream.patch`) — **Commit 1/2** (`override_redirect` / ICCCM §4.1.4) | **NEEDS-CHANGE** | **3 concrete defects found** (2 empirically reproduced): (1) checking `map_request_pending \|\| local_frame_winid != None` *before* `win_attr.map_state != IsUnmapped` calls `XMapWindow()` on an already-mapped framed window during normal `process_xevent_mapnotify()` -> `MSG_MAP` confirmation, wedging `map_request_pending = true` permanently and breaking both subsequent `IconicState` `XWithdrawWindow()` and post-unmap popup reuse (`test_p4_wedged_pending.py`); (2) `NextRequest(g->display)` macro reads a stale pre-XCB sequence number after `xcb_shm_detach` / `xcb_aux_sync` / `xcb_shm_put_image` (`test_xcb_seq2.c`: `10` vs `15`); (3) `X_QueryTree` is absent from `x11_error_handler()`'s `BadWindow` whitelist under `MAKE_X11_ERRORS_FATAL` and `!XGetWindowAttributes()` falls through instead of returning early. Serial wraparound, `i3`/`xfwm4`/`awesome` `XWithdrawWindow()` scoping, and memory cleanup are sound. |
| **1B** | `verify-opus-p4/patches/final-qubes-gui-daemon-p4-{main,r43}.patch` (and `-upstream.patch`) — **Commit 2/2** (`update_work_area`) | **PASS** | Bounds math (`(current_desktop + 1UL) * 4 <= 4,194,308`), format/length guards (`nitems == work_area_items && act_fmt == 32 && act_type == XA_CARDINAL`), fallback preservation, and `XFree(scratch)` paths are exact on `main`, `release4.3`, and plain upstream. |
| **2** | `verify-opus-p1b/patches-fixed/0018-tools-xenstored-abort-a-live-update-session-owned-by.patch` (vs `verify-carbon-p1b/patches-fixed/0017*.patch`) | **PASS** *(with mandatory P1B merge note)* | Carbon's `0017` (`if (conn == lu_get_connection()) talloc_free(lu_status);`) already covers the exact same runtime cases (`lu_begin` and `lu_start`, ring-domain `fd < 0`, `disconnect_domain()` target-pinned, and socket `fd >= 0`). Opus's `0018` (`lu_abort_for_conn()` in `lu.c`/`lu.h` + `syslog` + `NO_LIVE_UPDATE` inline stub) is cleaner and verified free of talloc double-free or UAF. **Merge requirement:** When combining series, keep Carbon's `0017` `core.c` hunks (`17-A` orphaned transaction `ACC_MEM` guard + `17-B` `check_store()` re-entrancy UAF guard) and Carbon's `0012` `ASSERT_UNREACHABLE()` removal alongside Opus's `0018` (replacing Carbon's inline `lu_get_connection()` snippet in `domain.c`). |
| **3A** | `verify-opus-p3/patches-fixed/0015a-tests-qtest-netfilter-accept-padded-frames-f996ee991c.patch` | **PASS** | 100% faithful backport of upstream QEMU commit `f996ee991c1f234046fd9a81ca152a7c8cf7ce3a` (`Peter Maydell`). Author, date, trailers, and post-image blobs (`9972712cb4`, `a4f9b73c72`) match upstream; `test-filter-buffer.c` does not exist in QEMU 9.0.2. |
| **3B** | `verify-opus-p3/patches-fixed/0017-v2-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-guard-ide_dma_cb.patch` (vs `verify-carbon-p3/patches-fixed/0017*.patch`) | **NEEDS-CHANGE** | `0017-v2`'s `cancel_unstarted` hook rightly avoids Carbon's `BM_STATUS_DMAING` clear across `SRST`/`DEVICE RESET` (`S14`), **but** `0017-v2` omitted `bm->dma_cb = NULL;` in `bmdma_reset()` (`hw/ide/pci.c`), omitted `!(s->status & DRQ_STAT)` in `ide_dma_cb()`, and left `ide_atapi_cmd_read_dma_cb()` (`hw/ide/atapi.c`) unguarded. Reproduced live against `ide-min-V2-0017v2` (`test_p3_0017v2_reset.py`: `STALE_CB_SURVIVED=True` — unstarted `WIN_READDMA` survives `system_reset` and executes unsolicited post-reset DMA because `IDE_DMA_READ == 0`). Also retain Carbon's `patches-fixed/0008*` (`usb-uas`). |
| **4A** | `verify-fable-p6/fixes/fixup-p6-02-{main,r43}-preload-tags.patch` (`qubes-core-admin`) | **NEEDS-CHANGE** | Fixes `pylint R0911` and `tag-created-vm-with` false positives, **but** omits Carbon's `GUI`/`AUDIO` `clone-properties` handlers (`audiovm-dom0` left on `audiovm=None` `DispVM`s), ignores direct tag edits on preloaded `DispVM`s (`disp.tags.add(...)`), and omits `expire=` rule expiration tracking (`p6-fable-gaps.log` `1a`–`1c`). |
| **4B** | `verify-fable-p6/fixes/fixup-p6-03-main-start-cancel.patch` + `r43` guidance (`qubes-core-admin`) | **NEEDS-CHANGE** | `_abort_spawn()`, `(Exception, asyncio.CancelledError)`, and dropping unreachable `r43` `qubesvm.py` hunks are right, **but** 4 Python exception-safety / locking bugs remain (`p6-fable-gaps.log` `2a`–`2c`): (1) `startup_task` leaks on `prohibit-start`, `_ensure_shutdown_handled()`, and `libvirtError`; (2) no `try/finally` around `notify_failed_startup()` leaves `_power_state == "Transient"` / unclosed resources if a `domain-start-failed` listener raises; (3) `yield` outside `try:` in `change_libvirt_state()` leaks `_lifecycle_waiter["STARTED"]` on `createWithFlags` `libvirtError`/timeout; (4) `vm_volume_import_end()` checks `is_halted()` without `self.dest.startup_lock`. |
| **4C** | `11317a` (`qubes/ext/admin.py`, `qubes/api/internal.py` on `main` & `r43`) | **NEEDS-CHANGE** *(minor lint fixup)* | Tag validation, `backup-restore-*` state machine, `SystemInfoCache` `DispVM` `template` export, and `r43`/`main` compatibility are sound, **but** `_can_manage_backup_restore_tag()` has 8 returns (`pylint R0911`, max 6) and no fixup patch was emitted in `verify-fable-p6/fixes/`. |
| **4D** | `verify-fable-p6/fixes/fixup-p6-04-{main,r43}-keep-custom-chains.patch` & `fixup-p6-04b-{main,r43}-OPTIONAL-accept-replies.patch` (`qubes-core-agent-linux`) | **PASS** | Preserves `ip6 qubes` `custom-input`/`custom-forward` when IPv6 is disabled and deletes `ip6 qbs-filter` (`policy drop`) when IPv6 is enabled; optional `04b` (`ct state established,related accept`) keeps RA/ND untracked and dropped while permitting intra-VM tunnel replies. |
| **4E** | `verify-fable-p6/fixes/fixup-p6-05-{main,r43}-no-nmhook-quiet-nft.patch` (`qubes-core-agent-linux`) | **PASS** | Correctly drops the `qubes-nmhook` `down`/`dns-change` regression (which repointed NM WireGuard VPN DNS to the clearnet uplink resolver on tunnel drop) and preserves `nft` exit codes without Python tracebacks while flushing stale port-53 conntrack flows. |
| **4F** | `onion-grater` (`p6-06` + `frontiers/onion-grater-main.patch`) | **NEEDS-CHANGE** | `verify-fable-p6/fixes/` has no fixup patch for `p6-06`, leaving bare-`\r` smuggling (`b"DEL_ONION\rQUIT\r\n"` bypassing `ch not in ("\t", "\r", "\n")` and matching `(?P<cmd_arg_sep>\s*)`) unfixed; also `p6-06` must be explicitly folded/ordered after `frontiers/onion-grater-main.patch` (`grouped_pattern`) and `dist-ai` `40_bisq.yml` test updated if `DisableNetwork=1` stays blocked. |
| **4G** | `verify-fable-p6/fixes/fixup-p6-07-dry-run-assertions.patch` (`whonix-firewall`) | **NEEDS-CHANGE** | Only edits `tests/test_firewall_dry_run.sh` to match `ip daddr 127.0.0.1`, leaving P6's **fail-open local-IP bypass** (`127.0.0.2:9108` and Gateway's own IPs `10.152.152.10:9050`, `[fd19:c33d:88bc::10]:9050` traversing `oifname "lo"` before `oifname "lo" counter accept`), missing `else` fail-closed `9108` reject when `SDWDATE_USER` is empty, and leaving `nd-redirect` in `whonix-host-firewall`. (Also agree 100% on dropping `p6-01` and `p6-08`.) |

---

## Target 1: `qubes-gui-daemon` Merged Consensus Series (`verify-opus-p4/patches/final-qubes-gui-daemon-p4-{main,r43}[-upstream].patch`)

### 1.1 Commit 1/2 (`gui-daemon: do not change override_redirect of a window the WM manages`) — Verdict: **NEEDS-CHANGE**

#### Defect 1.1.1 — Functional & ICCCM §4.1.4 Regression: Permanently Wedged `map_request_pending` on Reparenting WMs
In `handle_map()` (`gui-daemon/xside.c:3870-3887` on `main`), the merged patch reversed the order of the two early-return guards relative to `verify-carbon-p4`:

```c
    if (vm_window->map_request_pending || vm_window->local_frame_winid != None) {
        vm_window->is_mapped = 1;
        map_vm_window(g, vm_window);
        return;
    }
    if (XGetWindowAttributes(g->display, vm_window->local_winid, &win_attr) &&
        win_attr.map_state != IsUnmapped) {
        vm_window->is_mapped = 1;
        return;
    }
```

Whenever a reparenting WM (`xfwm4`, `i3`, `awesome`) frames and maps a window while `vm_window->is_mapped == 0` (for example after `MSG_MAP(0) -> MSG_UNMAP`), `process_xevent_reparent()` sets `vm_window->local_frame_winid = ev->parent`, and `process_xevent_mapnotify()` clears `map_request_pending` and sends `MSG_MAP` to the guest GUI agent asking it to confirm. When the guest replies with `MSG_MAP(0)`, `vm_window->local_frame_winid != None` is true while `local_winid` is **already `IsViewable`** on the X server.

Because the `local_frame_winid != None` branch now runs *before* the `win_attr.map_state != IsUnmapped` check, `handle_map()` calls `map_vm_window()`, which sets `vm_window->map_request_pending = true` and calls `XMapWindow()` on an **already-mapped** window. Per the X11 core protocol (`MapWindow`), mapping an already-mapped window is a no-op that generates neither `MapRequest` nor `MapNotify`. Consequently, `vm_window->map_request_pending` stays **wedged `true` for the remainder of the window's lifetime**, causing two deterministic regressions verified against the real `final-main-prod` `qubes-guid` + Qubes-patched `xfwm4` (`cross-signoff/test_p4_wedged_pending.py`, logs in `cross-signoff/p4-wedge-{final,carbon}-main-prod/run.log`):

1. **ICCCM §4.1.4 `IconicState` withdrawal broken (`CASE_A`):** When that window is later minimized (`WINDOW_FLAG_MINIMIZE`) and unmapped (`MSG_UNMAP`), `handle_unmap()` checks `!vm_window->map_request_pending` (false!), skips `XWithdrawWindow()`, and leaves the unmapped window stuck framed in `xfwm4`:
   - `final-main-prod`: `CASE_A got_guid_map=1 confirmed={'map': 2, 'ovr': 0, 'framed': True} icon={'map': 0, 'ovr': 0, 'framed': True} after_unmap={'map': 0, 'ovr': 0, 'framed': True}` (**FAIL**)
   - `carbon-main-prod`: `CASE_A got_guid_map=1 confirmed={'map': 2, 'ovr': 0, 'framed': True} icon={'map': 0, 'ovr': 0, 'framed': True} after_unmap={'map': 0, 'ovr': 0, 'framed': False}` (**PASS**)
2. **Post-unmap `override_redirect=1` reuse broken (`CASE_B`):** Even after a clean unmap (`framed: False`), reusing that top-level window as an `override_redirect=1` popup is permanently refused:
   - `final-main-prod`: `CASE_B after_clean_unmap={'map': 0, 'ovr': 0, 'framed': False} after_popup_map={'map': 2, 'ovr': 0, 'framed': True}` (**FAIL**)
   - `carbon-main-prod`: `CASE_B after_clean_unmap={'map': 0, 'ovr': 0, 'framed': False} after_popup_map={'map': 2, 'ovr': 1, 'framed': False}` (**PASS**)

**Required fix:** Place the `XGetWindowAttributes()` check **before** `if (vm_window->map_request_pending || vm_window->local_frame_winid != None)` in `handle_map()`. (Security against the `XGetWindowAttributes` TOCTOU race is completely preserved because `vm_window->map_request_pending` is already `true` from the preceding `MSG_MAP(0)`, so when `win_attr.map_state == IsUnmapped` it immediately enters the `map_request_pending` guard without modifying attributes.)

#### Defect 1.1.2 — Stale `NextRequest(g->display)` Macro Under Mixed Xlib + XCB Socket Handoff
In `map_vm_window()` (`gui-daemon/xside.c:2026`):
```c
vm_window->map_request_serial = NextRequest(g->display);
```
`NextRequest(dpy)` is the Xlib macro `(((_XPrivDisplay)(dpy))->request + 1)`, which reads `dpy->request` directly without calling Xlib's `require_socket(dpy)`. `qubes-guid` issues direct XCB requests on `g->cb_connection = XGetXCBConnection(g->display)` (`xcb_shm_detach()` in `MSG_UNMAP`, `xcb_shm_attach_fd_checked()` + `xcb_aux_sync()` in `MSG_MFNDUMP`/`MSG_WINDOW_DUMP`, and `xcb_shm_put_image()` in `MSG_SHMIMAGE`). While XCB owns the socket, XCB advances its internal sequence counter without updating `dpy->request` until the next Xlib request re-acquires the socket.

Verified deterministically against `libX11 1.8.11` in `localhost/verify-opus-s4-fc41c` (`cross-signoff/test_xcb_seq2.c`):
```text
macro_before=10 after_minus_1=15 mapnotify_ev_serial=15
```
`XNextRequest(dpy)` (the Xlib function, which locks the display and resynchronizes `dpy->request` from XCB) returned the exact `MapWindow` serial (`14 == 14` in `test_xcb_seq.c`), whereas `NextRequest(dpy)` lagged by 5 requests.

**Required fix:** Replace `NextRequest(g->display)` with `XNextRequest(g->display)` in `map_vm_window()`.

#### Defect 1.1.3 — `BadWindow` Error Handling for `XQueryTree` Under `MAKE_X11_ERRORS_FATAL`
- `gui-daemon/xside.h:64` unconditionally defines `#define MAKE_X11_ERRORS_FATAL`, causing `x11_error_handler()` (`xside.c:250-279`) to call `exit(1)` on any X11 error not explicitly whitelisted.
- **Guest mid-query destroy:** Cannot occur because `qubes-guid` is single-threaded (`main()` processes one X event / one vchan message sequentially, so `MSG_DESTROY` cannot run during `handle_map()`), and `handle_map()` returns early for docked windows (`if (vm_window->is_docked) return;`).
- **External dom0 destroy:** `x11_error_handler()` ignores `BadWindow` for `X_DestroyWindow`, `X_UnmapWindow`, `X_ConfigureWindow`, `X_GetProperty`, `X_SendEvent`, and `X_GetWindowAttributes` (`ev->resourceid != ghandles.root_win`), **but not `X_QueryTree`**. Moreover, in `handle_map()`, if `XGetWindowAttributes()` fails with `BadWindow` and returns `0`, `if (XGetWindowAttributes(...) && win_attr.map_state != IsUnmapped)` evaluates to false and falls through into `window_parent_is_root()` -> `XQueryTree()`, triggering fatal `exit(1)` instead of reaching `if (!XQueryTree(...)) return false;`.
- **Required fix:** Return early in `handle_map()` when `!XGetWindowAttributes(g->display, vm_window->local_winid, &win_attr)`, and add `|| ev->request_code == X_QueryTree` to the `ev->error_code == BadWindow && ev->resourceid != ghandles.root_win` check in `x11_error_handler()`.

#### Other Specific Checks on Commit 1/2 (Verified Clean)
- **X11 serial wraparound (`(long)(ev->serial - vm_window->map_request_serial) >= 0`):** On 64-bit `LP64` (`x86_64`), Xlib widens the 16-bit wire sequence number monotonically into a 64-bit `unsigned long`, and `gui-daemon/Makefile` compiles with `-fno-strict-overflow` (two's-complement wrap semantics well-defined; $2^{63}$ requests exceeds $2.9 \times 10^5$ years at $10^6$ req/s). Even on 32-bit `ILP32`, wraparound past $2^{31}$ requests without a `MapNotify` fails closed (leaves `map_request_pending == true`, keeping `override_redirect=0`).
- **`XWithdrawWindow()` interaction with tiling (`i3`) and reparenting (`xfwm4`, `awesome`) WMs:** `handle_unmap()` gates `XWithdrawWindow()` on `was_mapped && !vm_window->map_request_pending && vm_window->local_frame_winid != None && attr.map_state == IsUnmapped`. On `i3` (`src/x.c:1257`), hiding an inactive workspace/tab/scratchpad container unmaps `con->frame.id` while leaving `con->window->id` mapped (`attr.map_state == IsUnviewable != IsUnmapped`), so `handle_unmap()` uses plain `XUnmapWindow()` and avoids emitting duplicate `UnmapNotify` events that trigger `i3`'s container-close race. On `xfwm4` (`src/events.c:1248`) and `awesome`, minimized (`IconicState`) windows have `attr.map_state == IsUnmapped` inside the WM frame and cleanly unframe upon the synthetic `UnmapNotify` from `XWithdrawWindow()`.
- **Memory & resource leaks:** `window_parent_is_root()` frees `children` via `XFree(children)` whenever non-NULL (`XQueryTree` sets `*children = NULL` on failure); `struct windowdata` is zero-allocated via `calloc()` in `handle_create()` and freed in `handle_destroy()`.

### 1.2 Commit 2/2 (`gui-daemon: read _NET_WORKAREA from its start in update_work_area()`) — Verdict: **PASS**
- `current_desktop` is validated `<= max_display_width` (`1UL << 20`) prior to `work_area_items = (current_desktop + 1UL) * desktop_coordinates_size` (`<= 4,194,308`), preventing integer overflow on both 32-bit and 64-bit `unsigned long` as well as X11's `long_length`.
- Reading from offset `0` eliminates the X11 `BadValue` fatal exit when `_NET_CURRENT_DESKTOP` exceeds `_NET_WORKAREA`'s item count.
- `nitems != work_area_items || act_fmt != 32 || act_type != XA_CARDINAL` is checked before indexing `scratch + current_desktop * 4`, preserving old work-area coordinates and freeing `scratch` on all touched paths.

---

## Target 2: `tools/xenstored` Live-Update Abort (`verify-opus-p1b/patches-fixed/0018*.patch` vs `verify-carbon-p1b/patches-fixed/0017*.patch`)

### Verdict: **PASS** *(for `0018` itself, with mandatory P1B series-merge requirement)*

1. **Equivalence Comparison (`Carbon 0017` hunk `17-C` vs `Opus 0018`):**
   - Carbon's `0017` (`tools/xenstored/domain.c:982-985`) added:
     ```c
     #ifndef NO_LIVE_UPDATE
         if (conn == lu_get_connection())
             talloc_free(lu_status);
     #endif
     ```
     where `lu_get_connection()` (`lu.c:46-49`) returns `lu_status ? lu_status->conn : NULL`.
   - Opus's `0018` adds `lu_abort_for_conn(const struct connection *conn)` in `lu.c`/`lu.h` (with an inline no-op stub under `#ifdef NO_LIVE_UPDATE`) and calls `lu_abort_for_conn(conn);` at the exact same site in `ignore_connection()`.
   - Because `conn` in `ignore_connection(conn, err)` is unconditionally non-NULL, `conn == lu_get_connection()` and `lu_status && lu_status->conn == conn` are **logically identical**. Both cover `lu_begin()`-only sessions (before `lu_start()`) and `lu_start()` delayed sessions, across ring-domain connections (`conn->fd < 0`), `disconnect_domain()` target-pinned connections, and socket connections (`conn->fd >= 0`). Neither catches a runtime case that the other misses for `lu_status`.
   - Opus's `0018` is **cleaner architecturally**: it keeps `lu_status` ownership encapsulated in `lu.c`, avoids `#ifndef NO_LIVE_UPDATE` in `domain.c`, and emits `syslog(LOG_INFO, "live-update: abort, connection ignored\n")` matching `lu_abort()`.

2. **Talloc Ownership, Double-Free, and UAF Verification:**
   - `lu_begin(conn)` allocates `lu_status = talloc_zero(conn, struct live_update)` (parent `conn`) with destructor `lu_destroy()` (`lu_destroy_arch(data); lu_status = NULL; return 0;`).
   - `lu_start(conn)` stores `lu_status->in = conn->in` and calls `delay_request(conn, conn->in, do_lu_start, conn, false)`, which allocates `dreq = talloc(in, struct delayed_request)` (parent `in`, which is a direct talloc child of `conn`, *not* `lu_status`), registers destructor `undelay_request` (`list_del(&req->list); delayed_requests--;`), and detaches `conn->in = NULL` (`core.c:401-402`).
   - During `ignore_connection(conn, err)`:
     1. `lu_abort_for_conn(conn)` calls `talloc_free(lu_status)`, unlinking `lu_status` from `conn`, running `lu_destroy()` (which sets `lu_status = NULL` without dereferencing `lu_status->in`), and freeing `lu_status` and its string/kernel children.
     2. `list_for_each_entry_safe(dreq, dtmp, &conn->delayed, list)` calls `talloc_free(dreq->in)`, unlinking `dreq->in` from `conn`, running `undelay_request()`, and freeing `dreq` and `dreq->in`.
     3. `talloc_free(conn->in)` is `talloc_free(NULL)` (or frees an unrelated partial `conn->in` buffer).
     4. Subsequent `talloc_free(conn)` (immediately for `conn->fd >= 0`, or later on domain teardown) sees both `lu_status` and `dreq->in` already unlinked from `conn`'s talloc children list -> **zero double-free, zero talloc UAF**.
   - Even if both Carbon's inline `if (conn == lu_get_connection()) talloc_free(lu_status);` and Opus's `lu_abort_for_conn(conn);` were executed back-to-back, `lu_destroy()` synchronously sets `lu_status = NULL` on the first call so the second call is a guaranteed no-op (note, however, that `git am` will conflict in `domain.c` unless only one is kept).

3. **Mandatory P1B Series-Merge Requirement:**
   - Opus's `verify-opus-p1b/patches-fixed/0017*.patch` **omitted** two real `tools/xenstored/core.c` bug fixes present in `verify-carbon-p1b/patches-fixed/0017*.patch`:
     - **17-A:** Passing a zeroed `struct node_account_data acc = {};` (`slash ? &acc : NULL`) to `db_delete()` in `clean_store_()` so deleting orphaned transaction nodes (`"<gen>/<path>"`) does not subtract `ACC_MEM` from `perms[0].id` instead of the transaction owner.
     - **17-B:** `static bool checking;` re-entrancy guard in `check_store()` preventing an ASan-reproduced heap-UAF in `hashtable_iterate()` when `db_delete()` on an orphan owned by a destroyed domain triggers `corrupt()` -> `check_store()`.
   - Also keep Carbon's `0012` refinement removing `ASSERT_UNREACHABLE()` inside `if ( !vioapic )` for `CONFIG_DEBUG=y` multi-IOAPIC PVH `hardware_domain` safety.
   - **Action:** Take Carbon's `0012` and Carbon's `0017` (`17-A` + `17-B` + `conn->delayed` move without the inline `lu_get_connection()` lines in `domain.c`), followed by Opus's `0018`.

---

## Target 3: QEMU 9.0.2 Stubdomain Fixes (`verify-opus-p3/patches-fixed/{0015a,0017-v2}*.patch`)

### 3.1 `0015a-tests-qtest-netfilter-accept-padded-frames-f996ee991c.patch` — Verdict: **PASS**
- Compared directly against `git show f996ee991c1f234046fd9a81ca152a7c8cf7ce3a` in upstream `qemu.git`:
  - Author (`Peter Maydell <peter.maydell@linaro.org>`), timestamp (`Tue Nov 10 18:06:53 2026 +0000`), commit message, `Signed-off-by:`, `Reviewed-by:`, and `Message-id:` match upstream verbatim.
  - Both applicable hunks (`tests/qtest/test-filter-mirror.c` -> blob `9972712cb4`, `tests/qtest/test-filter-redirector.c` -> blob `a4f9b73c72`) are bit-for-bit identical to upstream.
  - Verified that `tests/qtest/test-filter-buffer.c` does not exist in QEMU 9.0.2, and the backport note documents dropping that hunk.

### 3.2 `0017-v2-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-guard-ide_dma_cb.patch` — Verdict: **NEEDS-CHANGE**

Cross-checking Opus's `0017-v2` against Carbon's `verify-carbon-p3/patches-fixed/0017*.patch` showed that **each patch caught one real bug that the other missed**:

1. **What `0017-v2` got right over Carbon's `0017` (`S14`):**
   - Carbon's `0017` called `s->bus->dma->ops->set_inactive(s->bus->dma, false)` in `cmd_device_reset()` and `ide_perform_srst()`, which clears `BM_STATUS_DMAING` in the PCI Bus Master controller across an ATA software/device reset (`SRST` / `DEVICE RESET`) and stalls a guest that sets `BM_CMD_START` before `SRST` (`S14`).
   - Opus `0017-v2`'s `IDEDMAOps.cancel_unstarted` (`bmdma_cancel_unstarted`: `if (!dma->aiocb && !(bm->status & BM_STATUS_DMAING)) bm->dma_cb = NULL;`) cleanly drops an armed-but-unstarted callback without modifying `BM_STATUS_DMAING`.

2. **Defect 3.2.1 in `0017-v2` — Unstarted `bm->dma_cb` Survives `bmdma_reset()` (Proven Live):**
   - In `hw/ide/pci.c:344-365`, `bmdma_reset()` calls `bmdma_cancel(bm)`, which only clears `bm->dma_cb` if `bm->status & BM_STATUS_DMAING` is set. `0017-v2` omitted Carbon's `bm->dma_cb = NULL;` in `bmdma_reset()`, and also omitted `!(s->status & DRQ_STAT)` in `ide_dma_cb()`.
   - Because `IDE_DMA_READ == 0` (`include/hw/ide/ide-dev.h:46`) and `ide_reset()` sets `s->nsector = 1`, `0017-v2`'s top-of-`ide_dma_cb()` guard (`s->dma_cmd != IDE_DMA_READ && ...`) passes on a freshly reset idle `IDE_HD` disk!
   - Verified deterministically against Opus's `verify-opus-p3/bin/ide-min-V2-0017v2` (`cross-signoff/test_p3_0017v2_reset.py`): arming `WIN_READDMA` (`0xc8`) without `BM_CMD_START`, issuing QMP `system_reset` (`bmdma_reset()`), issuing non-DMA `WIN_FLUSH_CACHE` (`0xe7`), and setting `BM_CMD_START` overwrote guest RAM with unsolicited post-reset DMA:
     ```text
     0017-v2 post-bmdma_reset buf: 00000000000000000000000000000000 STALE_CB_SURVIVED=True
     ```

3. **Defect 3.2.2 in `0017-v2` — Missing Guard in `ide_atapi_cmd_read_dma_cb()` (`hw/ide/atapi.c`) & `DRQ_STAT` Placement:**
   - Unlike Carbon's `0017`, `0017-v2` left `ide_atapi_cmd_read_dma_cb()` completely unguarded; if an unstarted ATAPI DMA callback survives `bmdma_reset()` and `bus->retry_unit` moves to an `IDE_HD` drive (or idle CD drive), `ide_atapi_cmd_read_dma_cb()` runs on the wrong/idle `IDEState` (calling `block_acct_done()` on an unstarted `BlockAcctCookie` and mutating `s->nsector`).
   - **Important `DRQ_STAT` placement constraint:** Because `cmd_device_reset()` and `ide_perform_srst()` call `ide_transfer_halt(s)` (which clears `DRQ_STAT`) *before* `ide_cancel_dma_sync(s)` drains an in-flight `aiocb`, the `!(s->status & DRQ_STAT)` guard in `ide_dma_cb()` **must** remain *after* `dma_buf_commit()` / `if (s->nsector == 0) goto eot;` (at `hw/ide/core.c:936`, as in Carbon's `0017`, so `s->sg` is not leaked on drain), while `!s->blk || s->drive_kind == IDE_CD || (s->dma_cmd != ...)` stays at the top of `ide_dma_cb()`, and `ide_atapi_cmd_read_dma_cb()` similarly checks `!s->blk || s->drive_kind != IDE_CD || s->dma_cmd != IDE_DMA_ATAPI` at entry and `!(s->status & DRQ_STAT)` after `if (s->packet_transfer_size <= 0) goto eot;`.

4. **Required fix for `0017-v2` (and P3 series note):**
   - Add `bm->dma_cb = NULL;` to `bmdma_reset()` (`hw/ide/pci.c`).
   - Add `!(s->status & DRQ_STAT)` before launching the next transfer in `ide_dma_cb()` (`hw/ide/core.c`) and add the symmetric `!s->blk || s->drive_kind != IDE_CD || s->dma_cmd != IDE_DMA_ATAPI` + `!(s->status & DRQ_STAT)` guards to `ide_atapi_cmd_read_dma_cb()` (`hw/ide/atapi.c`), while keeping `0017-v2`'s `cancel_unstarted` hook.
   - Also retain `verify-carbon-p3/patches-fixed/0008*` (`hw/usb/dev-uas.c` HighSpeed stream-cancel `SIGABRT` + SuperSpeed `tag == 0` queue-wedge fixes).

---

## Target 4: `verify-fable-p6/fixes/` (`qubes-core-admin`, `qubes-core-agent-linux`, `onion-grater`, `whonix-firewall`, `11317a`)

*(Note: Full agreement with `verify-fable-p6` on **dropping `p6-08`** — proven false positive that breaks real `systemd-socket-proxyd` — and **dropping `p6-01`** — `ProtocolError` breaks `qvm-device attach --persistent`, and `qubes-issues#11323` already confirmed `devices_denied` is intentional UI manual-attach protection.)*

### 4.1 `fixup-p6-02-{main,r43}-preload-tags.patch` (`qubes-core-admin`) — Verdict: **NEEDS-CHANGE**
Fable's fixup cleanly resolves `pylint R0911` (`max-returns=6`) and avoids discarding preloads when `tag-created-vm-with` adds creator tags, **but** testing `verify-fable-p6/wt/qubes-core-admin-main-fix` (`cross-signoff/test_p6_fable_gaps.py`, log `cross-signoff/p6-fable-gaps.log`) confirmed three remaining gaps that `verify-carbon-p6/patches-fixed/p6-02*` solved:
1. **Stale `guivm-dom0` / `audiovm-dom0` tags left on `DispVM`s (`1a`):** Upstream `GUI` (`qubes/ext/gui.py`) and `AUDIO` (`qubes/ext/audio.py`) add `guivm-dom0`/`audiovm-dom0` on `domain-init` and lack `clone-properties` handlers. On any disposable template with `audiovm=None` (or non-default `guivm`/`audiovm`), `DispVM` retains the wrong `audiovm-dom0` tag (`1a. DispVM audiovm=None -> stale audiovm-dom0 in disp.tags: True`), affecting `@tag:audiovm-*`/`@tag:guivm-*` policy evaluation.
2. **Direct tag edits on a preloaded `DispVM` ignored (`1b`):** Comparing only `self._template_tags != set(appvm.tags)` ignores tags added to or removed from the preloaded `DispVM` itself (`1b. Direct tag added to preloaded disp42 -> is_preload_outdated: {}`). Comparing both `(self._preload_template_tags, self._preload_self_tags)` (captured in `DispVM.__init__`, `mark_preload()`, and `on_domain_loaded()`) catches both template and disposable tag changes without false positives.
3. **`expire=` firewall rule expiration ignored (`1c`):** Once an `expire=` `accept` rule expires on both `appvm` and `disp`, `r.api_rule` becomes `None` on both (`[] == []`), leaving a preloaded `DispVM` that ran with permissive rules marked valid (`1c. After expire= accept rule expires -> is_preload_outdated: {}`). Merge Carbon's `_had_expired_rule` flag in `qubes/firewall.py` while keeping `is_preload_outdated()` folded to `<= 6` returns (and use `Optional[frozenset]` on `release4.3` to match `dispvm.py` style).

### 4.2 `fixup-p6-03-main-start-cancel.patch` & `r43` Guidance (`qubes-core-admin`) — Verdict: **NEEDS-CHANGE**
Fable's `_abort_spawn()` (calling `self.kill()` when `domain_created=True` so storage is stopped by `domain-stopped` *after* domain destruction), `(Exception, asyncio.CancelledError)` narrowing, non-empty `"startup cancelled"` reason, and removal of unreachable `qubesvm.py` cancellation hunks on `release4.3` are all improvements. However, four exception-safety and locking defects remain (`cross-signoff/p6-fable-gaps.log`):
1. **`self.startup_task` leaked on three exit paths (`2a`, `2c`):** `prohibit-start`, `_ensure_shutdown_handled()`, and `except libvirt.libvirtError:` exit `start()` without clearing `self.startup_task = None` (`2a. After prohibit-start -> vm.startup_task is None: False`). Wrap the locked body of `start()` in `try: ... finally: self.startup_task = None`.
2. **Missing `try/finally` around `notify_failed_startup()` in all four `except` blocks (`2b`):** `qubes.utils.async_shield()` re-raises any exception raised by a `domain-start-failed` listener (`awaitable.result()`), skipping `self._power_state = "Halted"`, `qmemman_client.close()`, `_abort_spawn(domain_created)`, and `self.kill()` (`2b. After domain-start-failed listener error -> vm._power_state: Transient vm.startup_task is None: False`). Wrap each `notify_failed_startup` call in `try: ... finally: ...`.
3. **`change_libvirt_state()` leaks `_lifecycle_waiter[event]` on `yield` exception or timeout (`2c`):** `yield` sits outside `try:`, and `finally:` only clears `_lifecycle_waiter[event]` when `waiter.cancelled()` is true. When `createWithFlags()` raises `libvirt.libvirtError` (or `wait_for` times out without cancelling `waiter`), `_lifecycle_waiter["STARTED"]` remains non-None (`2c. ... _lifecycle_waiter[STARTED] is None: False`). Wrap `yield` inside `try: ... finally: if self._lifecycle_waiter[event] is waiter: self._lifecycle_waiter[event] = None`.
4. **Unlocked `is_halted()` check in `vm_volume_import_end()` (`qubes/api/internal.py`, `main` & `release4.3`):** Serialize the `success=True` `is_halted()` check and `import_data_end(success=True)` under `async with self.dest.startup_lock:` (as in Carbon's `p6-03`) so a concurrent `start()` cannot race between `is_halted()` and volume commit.

### 4.3 `11317a` (`qubes/ext/admin.py`, `qubes/api/internal.py` on `main` & `release4.3`) — Verdict: **NEEDS-CHANGE** *(minor lint fixup)*
- Audited every line of commit `67ddf6b5` (`main`) and `01f856f8` (`release4.3`):
  - `_is_disallowed_created_vm_tag()`, `_can_set_restore_in_progress_creator_tag()`, `_can_manage_backup_restore_tag()`, `on_tag_created_vm_with_pre_set()`, `on_tag_set_or_remove()`, and `on_tag_add()` properly enforce protected-tag invariants across `AdminVM`, `sys-gui` paranoid backup-restore orchestration, and untrusted `@tag:backup-restore-mgmt` restore `DispVM`s.
  - `SystemInfoCache.get_system_info()` (`qubes/api/internal.py`) safely exports `"template"` for `DispVM`s (`qubes.vm.dispvm` is imported at module top on both `main` and `release4.3`).
- **Required change:** `_can_manage_backup_restore_tag()` has 8 `return` statements, violating upstream `.pylintrc` `R0911` (`max-returns=6`), and no fixup patch was included in `verify-fable-p6/fixes/`. Replace `if tag == "backup-restore-storage": return True` + `return False` with `return tag == "backup-restore-storage"`, and `if tag == "backup-restore-in-progress": return True` with `return tag == "backup-restore-in-progress"` (`8 -> 6` returns).

### 4.4 `fixup-p6-04*`, `fixup-p6-04b*`, and `fixup-p6-05*` (`qubes-core-agent-linux`) — Verdict: **PASS**
- **`fixup-p6-04-{main,r43}-keep-custom-chains.patch`:** Essential fix. Keeps `table ip6 qubes { chain custom-input {}; chain custom-forward {} }` when IPv6 is disabled (preventing community/user `ip6 qubes custom-forward` scripts from failing) and deletes `table ip6 qbs-filter` in `qubes-ipv6.nft` (preventing `qbs-filter`'s `policy drop` forward chain from blackholing IPv6 after IPv6 is enabled).
- **`fixup-p6-04b-{main,r43}-OPTIONAL-accept-replies.patch`:** Clean optional maintainer policy choice. `ct state established,related accept` in `qbs-filter` `input` allows replies on intra-VM IPv6 tunnels while keeping unsolicited inbound IPv6 and ICMPv6 RA/ND (which `nf_conntrack` leaves untracked) dropped.
- **`fixup-p6-05-{main,r43}-no-nmhook-quiet-nft.patch`:** Essential fix. Reverts P6's `qubes-nmhook` `down`/`dns-change` DNS-leak regression on NetworkManager WireGuard teardown and exits cleanly with `sys.exit(nft.returncode)` (`import sys` verified present) on `nft` errors while retaining the port-53 conntrack flush.

### 4.5 `onion-grater` (`p6-06` + `frontiers/onion-grater-main.patch`) — Verdict: **NEEDS-CHANGE**
- `verify-fable-p6/fixes/` omitted a fixup for `p6-06`, leaving P6's control-character check (`ch not in ("\t", "\r", "\n")` across the full `line`) vulnerable to bare-`\r` smuggling (`b"DEL_ONION\rQUIT\r\n"` passes the check because `get_client_request()` partitions on `\n`, and `(?P<cmd_arg_sep>\s*)` matches `\r`).
- **Required fix:** Incorporate Carbon's `body = line[:-2] if line.endswith("\r\n") else line[:-1]` check rejecting `(ord(ch) < 0x20 and ch != "\t") or ord(ch) == 0x7F` in `body`; fold or explicitly document `p6-06`'s dependency on `frontiers/onion-grater-main.patch` (`grouped_pattern()`, `own-onions-only`); and update `dist-ai`'s `40_bisq.yml` profile test if `SETCONF DisableNetwork=1` remains intentionally blocked.

### 4.6 `fixup-p6-07-dry-run-assertions.patch` (`whonix-firewall`) — Verdict: **NEEDS-CHANGE**
- Fable's `fixup-p6-07-dry-run-assertions.patch` only adjusted `tests/test_firewall_dry_run.sh` to match `skuid != ... ip daddr 127.0.0.1 tcp dport 9108`, leaving three security/completeness gaps in P6's `p6-07`:
  1. **Fail-open local-IP bypass over `oifname "lo"`:** On Linux, local processes connecting to `127.0.0.2:9108` or to Whonix-Gateway's own interface addresses (`10.152.152.10:9050`, `[fd19:c33d:88bc::10]:9050`, where Tor's `SocksPort` listens) route over `oifname "lo"`, bypassing `ip daddr 127.0.0.1` / `ip6 daddr ::1` rules and matching `oifname "lo" counter accept`.
  2. **Fail-open when `SDWDATE_USER` is empty:** If `SDWDATE_USER` is unset/empty (`id -u sdwdate` fails), `if [ -n "${SDWDATE_USER}" ]; then ... fi; continue` emits no reject rule at all for port `9108` in `timesync-fail-closed` mode.
  3. **Incomplete `nd-redirect` removal:** `usr/bin/whonix-host-firewall:141` still accepts `nd-redirect` on `output`.
- **Required fix:** Use Carbon's `oifname "lo"` port-rejection rules (`verify-carbon-p6/patches-fixed/p6-07-whonix-firewall-post-sat-ipv6-ndp-timesync.patch`, verified syntax-clean via `nft -c -f -` including `meta nfproto ipv6 meta l4proto ... dnat to "[::1]:..."`), add an `else` branch `${nftables_cmd} add rule inet filter output oifname "lo" tcp dport 9108 counter reject` so port `9108` fails closed if `SDWDATE_USER` is empty, and update `tests/test_firewall_dry_run.sh` (both the `oifname lo tcp dport 9108 skuid != [0-9]* counter reject` assertion and line 357 `meta l4proto != tcp counter reject` from `s8`).

---

## Verification Artifacts in `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/cross-signoff/`

- `review.md` — this cross-family QA report.
- `test_p4_wedged_pending.py`, `p4-wedge-final-main-prod/run.log`, `p4-wedge-carbon-main-prod/run.log` — live `qubes-guid` + `xfwm4-qubes` reproduction of Commit 1's wedged `map_request_pending` regression (`CASE_A` & `CASE_B`).
- `test_xcb_seq.c`, `test_xcb_seq2.c` — `libX11` + `XCB` sequence-number desynchronization reproducer (`NextRequest` macro vs `XNextRequest` function).
- `test_p3_0017v2_reset.py`, `p3-0017v2-run/qemu.log` — live `qtest` reproduction of unstarted `WIN_READDMA` surviving `system_reset` (`bmdma_reset()`) on `ide-min-V2-0017v2`.
- `test_p6_fable_gaps.py`, `p6-fable-gaps.log` — in-process `qubes-core-admin` verification of `fixup-p6-02` (`1a`–`1c`) and `fixup-p6-03` (`2a`–`2c`) gaps.

---

## Round-2 Re-Verification Addendum

- **Reviewer:** `Cross-Signoff-Round2` (`gemini/gemini-4-carbon#high`)
- **Date:** 2026-12-05 (post-14:45 UTC update)
- **Scope:** Read-only re-verification of the updated staged artifacts across `stage-userspace/out/`, `stage-vmm/out/`, and `stage-py-net/out/`, plus independent `git am --whitespace=error` assembly, ASan/UBSan builds, X11 TOCTOU/wedge scenarios, in-process `qubes-core-admin`/`onion-grater`/`whonix-firewall` functional checks, AST `max-returns` checks, and global secret/CRLF/trailer hygiene scans (`100` `.patch` files / `186` commits) inside `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/cross-signoff/round2/`.
- **Overall Round-2 Verdict:** **ALL ITEMS PASS — `11/11` PASS (`0` `NEEDS-CHANGE` remaining).**

### Round-2 Updated Verdict Matrix

| Target | Staged Artifact(s) Verified (with SHA-256 where applicable) | Round-1 | Round-2 | Verification Summary |
|---|---|---|---|---|
| **1A** | `stage-userspace/out/p4-gui-x11/qubes-gui-daemon-p4-{main,r43}[-upstream].patch` (`14:45 UTC`: `main` `f3e1dda9...`, `r43` `021b8901...`, `main-upstream` `13407473...`, `r43-upstream` `37e1a6d9...`) — **Commit 1/2** | NEEDS-CHANGE | **PASS** | All 3 Round-1 defects fixed **plus** the subtle secondary TOCTOU wedge (`attr_serial = XNextRequest(g->display)` captured before `XGetWindowAttributes()` so a WM `MapNotify` arriving between the query and `XMapWindow()` still clears `map_request_pending` while pre-query stale `MapNotify`s remain ignored). Verified on `main` & `r43` (`r2-1445-{main,r43}-{case-ab,toctou-wedge}`, `r2-1445-main-{s08,race-t2}`, `0` sanitizer reports, `0` wedged windows). |
| **1B** | `stage-userspace/out/p4-gui-x11/qubes-gui-daemon-p4-{main,r43}[-upstream].patch` — **Commit 2/2** (`update_work_area`) | PASS | **PASS** | Carried unchanged across all 4 variants (identical diff & patch-id); `git am --whitespace=error` and `git diff --check` clean. |
| **2** | `stage-vmm/out/p1-xen-419/{0012,0017,0018}*.patch` (and full `0001..0018` series, `SHA256SUMS.txt` `18/18 OK`) | PASS *(merge note)* | **PASS** | Series merge requirement satisfied cleanly: `0012` omits `ASSERT_UNREACHABLE()`; `0017` (`71da1007...` / commit `af022e35`) retains `clean_store_()` full-key + zeroed `acc` `ACC_MEM` fix (`17-A`), `check_store()` `static bool checking` re-entrancy guard with `goto out` on `ENOMEM` (`17-B`), and `conn->delayed` cleanup in `ignore_connection()` without duplicate inline `lu_status` lines; `0018` (`e308338f...` / commit `a9b257eb`) adds `lu_abort_for_conn()` cleanly (`-Werror` default & `-DNO_LIVE_UPDATE` builds + ASan/UBSan `t17-c5-qa` & `t18-lu-ignore` all `rc=0`). |
| **3A** | `stage-vmm/out/p3-qemu-902/0016-tests-qtest-Make-netfilter-tests-accept-padded-ether.patch` | PASS | **PASS** | Inserted sequentially right after `0015` (`CVE-2026-118490`); `test-filter-mirror` (`1/1`) and `test-filter-redirector` (`2/2`) pass. |
| **3B** | `stage-vmm/out/p3-qemu-902/0018-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-gu.patch` + `0008*.patch` (`SHA256SUMS.txt` `18/18 OK`) | NEEDS-CHANGE | **PASS** | Cleanly merges `cancel_unstarted` (`bmdma_cancel_unstarted`), `bm->dma_cb = NULL` in `bmdma_reset()`, entry `!s->blk` / `drive_kind` / `dma_cmd` guards in both `ide_dma_cb()` and `ide_atapi_cmd_read_dma_cb()`, and places `!(s->status & DRQ_STAT)` **after** `dma_buf_commit()` / `s->nsector == 0` and `s->packet_transfer_size <= 0` (proven via A/B LSan: `1632 B / 6 allocs` `s->sg` drain leak eliminated -> `0` leaks; `17/17` Opus `ide_regress.py` + `25/25` Carbon QA matrix + `13/13` `ide-test` all PASS; `0008` `usb-uas` retained). |
| **4A** | `stage-py-net/out/p6-qubesd-net-whonix/qubes-core-admin-{main,r43}.patch` (**Commit 1**: `P6-2`) + `pass2-unified/qubes-core-admin-{main,r43}.patch` | NEEDS-CHANGE | **PASS** | Incorporates `GUI`/`AUDIO` `clone-properties` handlers (`1a`: no stale `audiovm-dom0`/`guivm-dom0` on `DispVM`), dual `_template_tags` + `_preload_self_tags` snapshots (`1b`: catches direct `disp.tags` edits without `tag-created-vm-with` false positives), `_had_expired_rule` tracking (`1c`: `{'firewall': ['expired']}`), `Optional[frozenset]` on `r43`, and `<= 6` returns (`round2/test_r2_target4.log`). |
| **4B** | `stage-py-net/out/p6-qubesd-net-whonix/qubes-core-admin-{main,r43}.patch` (**Commits 2–4** on `main`, **Commits 2–3** on `r43`) | NEEDS-CHANGE | **PASS** | `main`: `start()` clears `self.startup_task = None` in `try/finally` across all exits (`2a`), wraps all 4 `notify_failed_startup()` paths in `try/finally` (`_abort_spawn` destroys paused domain before `storage.stop()`; `_abort_post_spawn` clears `startup_task` before `kill()`, verified `['create', 'listener_raise', 'destroy', 'storage_stop', 'qmemman_close']` in `2b`), wraps `yield` in `change_libvirt_state()` in `try/finally` clearing `_lifecycle_waiter[event]` (`2c`); `main` & `r43`: serializes `vm_volume_import_end(b"ok")` under `self.dest.startup_lock` (`2d`), re-checks `vm_remove` under `startup_lock`, and keeps zero `qubesvm.py` hunks on `r43`. |
| **4C** | `stage-py-net/out/fixups-existing/11317a-qubes-core-admin-tag-created-vm-with-{main,r43}.patch` | NEEDS-CHANGE | **PASS** | `_can_manage_backup_restore_tag()` folded from 8 returns down to 5 (`max-returns=6` satisfied on both `main` and `r43`, verified via AST and `pylint --rcfile=.pylintrc` with 0 warnings); `black -l80` clean; `ext_admin` unit tests pass. |
| **4D** | `stage-py-net/out/p6-qubesd-net-whonix/qubes-core-agent-linux-{main,r43}.patch` (**Commit 1**: `P6-4`) + `pass2-unified` | PASS | **PASS** | `$ipt = "ipv6"`, `ct state established,related accept` in `qubes-ipv6-disabled.nft` (`net-04b-{main,r43}.log`), `table ip6 qubes { chain custom-input {}; chain custom-forward {} }` preserved, `delete table ip6 qbs-filter` in `qubes-ipv6.nft`, commutes cleanly in both orders with `pass2-unified` (which excludes superseded commit `11/13`). |
| **4E** | `stage-py-net/out/p6-qubesd-net-whonix/qubes-core-agent-linux-{main,r43}.patch` (**Commit 2**: `P6-5a`) | PASS | **PASS** | Port-53 UDP/TCP `conntrack -D` flush on DNAT change with quiet `sys.exit(nft.returncode)` error propagation and **zero** `qubes-nmhook` changes (`P6-5b` dropped; `P6-1` and `P6-8` also confirmed dropped across `out/`). |
| **4F & 4G** | `stage-py-net/out/{fixups-existing,p6-qubesd-net-whonix}/{onion-grater-main,whonix-firewall}.patch` (+ rebased Whonix fixups) | NEEDS-CHANGE | **PASS** | **4F (`onion-grater`):** 4-commit `p6` series adds `_has_disallowed_control_chars()` on `body = line[:-2] if line.endswith("\r\n") else line[:-1]` (blocking bare-`\r`, `\x00`, `0x7F` while preserving `\t` and bare `\n`), documents `grouped_pattern()` / `own-onions-only` dependency on `fixups-existing/onion-grater-main.patch` (0 new `pylint` warnings), and applies cleanly on both `fixups-existing` and `verified/frontiers`. **4G (`whonix-firewall`):** 3-commit `p6` series removes `nd-redirect` across Gateway, Workstation, and `whonix-host-firewall`, scopes Gateway RA to `EXT_IF`, uses `oifname "lo"` port rejections across all local/loopback IPs with `skuid != "${SDWDATE_USER}"` + fail-closed `else` reject when `SDWDATE_USER` is empty, and updates `tests/test_firewall_dry_run.sh` in both `fixups-existing` (`95/95`) and `p6` (`97/97`). |

---

### Detailed Round-2 Technical Notes

#### 1. `qubes-gui-daemon` (`stage-userspace/out/p4-gui-x11/qubes-gui-daemon-p4-{main,r43}[-upstream].patch`, 14:45 UTC)
Verified exact SHA-256 digests:
- `qubes-gui-daemon-p4-main.patch`: `f3e1dda91b46c9f5fd9e8c1bc12d7ed57df03440bfba7393bc45df61f27f248e`
- `qubes-gui-daemon-p4-r43.patch`: `021b89019622c06bd80d0242a5fc19b343aee15c34bd1c8bd420175e321cd783`
- `qubes-gui-daemon-p4-main-upstream.patch`: `13407473f8f1b4dbd4384491d8ae3d407a68843e670776388dd37f1f9a09238e`
- `qubes-gui-daemon-p4-r43-upstream.patch`: `37e1a6d969274048bfc9b054938519207a400dad2490eccc17c1e29c92b469ef`

All three Round-1 items plus one subtle Round-2 timing interaction were verified:
1. **Guard ordering & early return (`1.1.1` + `1.1.3`):** `handle_map()` now returns early on `!XGetWindowAttributes(...)`, then checks `if (win_attr.map_state != IsUnmapped) { vm_window->is_mapped = 1; return; }` *before* `if (vm_window->map_request_pending || vm_window->local_frame_winid != None)`. `x11_error_handler()` whitelists `X_QueryTree` `BadWindow` errors for non-root windows alongside `X_GetWindowAttributes`.
2. **Xlib/XCB sequence synchronization (`1.1.2`):** `map_vm_window()` uses the `XNextRequest(g->display)` function rather than the `NextRequest()` macro.
3. **TOCTOU serial threshold (`attr_serial`):** During Round-2 testing of the intermediate 13:54 UTC build, both `Stack-Userspace` and `Cross-Signoff-Round2` independently observed that if a window manager maps an earlier `MapRequest` in the microsecond window *after* `XGetWindowAttributes()` (`attr_serial`) replies `IsUnmapped` and *before* `map_vm_window()` sends `XMapWindow()` (`attr_serial + 1`), the WM's `MapNotify` carries `ev->serial == attr_serial` while `XMapWindow()` becomes a server no-op (`round2/test_toctou_wedge.py`). Capturing `attr_serial = XNextRequest(g->display)` immediately before `XGetWindowAttributes()` and setting `vm_window->map_request_serial = attr_serial` on the `map_request_pending || local_frame_winid != None` re-map path (introduced in the 14:45 UTC patches) resolves this completely:
   - Any pre-`MSG_UNMAP` stale `MapNotify` has `ev->serial < S_unmap < attr_serial` and is still rejected (`r2-1445-main-s08`: `trials=5 pad=40 D1=0`).
   - Forced TOCTOU attacks remain blocked (`r2-1445-main-race-t2`: `trials=10 final_D1=0 any_D1=0 covers_decoration=0`).
   - Both normal confirmation (`r2-1445-{main,r43}-case-ab`) and forced post-query WM map (`r2-1445-{main,r43}-toctou-wedge`: `W1_after_withdraw={'map': 0, 'ovr': 0, 'framed': False}`, `W2_popup={'map': 2, 'ovr': 1, 'framed': False}`) pass on `main` and `release4.3` with `0` ASan/UBSan reports.

#### 2. `stage-vmm/out/p3-qemu-902/0018*.patch` and `stage-vmm/out/p1-xen-419/0017..0018*.patch`
- **QEMU `0018` (`sha256: b37345253fc82182d350f685a2254837eb92184995632f84a83ca23b02527788`):**
  - Verified against `hw/ide/core.c` and `hw/ide/atapi.c`: `ide_transfer_halt()` clears `DRQ_STAT` without zeroing `s->io_buffer_size`, so placing `if (!(s->status & DRQ_STAT))` immediately after `dma_buf_commit()` / `if (s->nsector == 0) goto eot;` in `ide_dma_cb()` (and after `if (s->packet_transfer_size <= 0) goto eot;` in `ide_atapi_cmd_read_dma_cb()`) allows `ide_cancel_dma_sync()` during SRST / ATAPI `DEVICE RESET` to destroy `s->sg` cleanly (`0` bytes leaked under LSan vs `1632` bytes leaked when checked at function entry), while still aborting before `prepare_buf()` / `ide_buffered_readv()` on an idle or halted drive (`s->io_buffer_size == 0`, `!(s->status & DRQ_STAT)`).
  - `bmdma_reset()` unconditionally clears `bm->dma_cb = NULL;`, `cmd_device_reset()` and `ide_perform_srst()` call `ide_cancel_unstarted_dma(s)`, `0008` (`hw/usb/dev-uas.c`) and `0016` (`f996ee991c` netfilter test companion) are in place, and `SHA256SUMS.txt` verifies `18/18 OK`.
- **Xen `0012`, `0017`, `0018` (`SHA256SUMS.txt` `18/18 OK`):**
  - `0012` (`sha256: 066789cd...`) returns `false` after `domain_crash()` in `hvm_mmio_accept()` and guards `!vioapic` without `ASSERT_UNREACHABLE()`.
  - `0017` (`sha256: 71da1007...`) + `0018` (`sha256: e308338f...`) combine Carbon's `clean_store_()` `ACC_MEM` guard, `check_store()` `static bool checking` re-entrancy guard (all exit paths routed through `out: checking = false;`), and `conn->delayed` teardown in `ignore_connection()` with Opus's encapsulated `lu_abort_for_conn()` (`lu.c`/`lu.h`/`domain.c`) with zero duplicate lines or conflicts.

#### 3. `stage-py-net/out/{p6-qubesd-net-whonix,fixups-existing,pass2-unified}/` (`4A`–`4G`)
- Checksums (`SHA256SUMS.txt`) verified `6/6 OK` (`p6-qubesd-net-whonix`), `7/7 OK` (`fixups-existing`), and `11/11 OK` (`pass2-unified`).
- All 4 critical drops (`P6-1`, `P6-5b`, `P6-8`, and `release4.3` `qubesvm.py` / `cancel_start()` hunks) are strictly enforced across every staged patch file.
- Independent Round-2 assembly and runtime/AST tests (`round2/verify_r2_all.log`, `round2/test_r2_target4.log`, `round2/test_r2_target4_og_wf_ast.log`) confirmed:
  - **4A / 4B / 4C (`qubes-core-admin`):** `main` and `release4.3` apply cleanly with `fixups-existing/11317a`, the verified stack, `p6`, and `pass2-unified` (commuting in both orders); all `1a`–`1c` and `2a`–`2d` checks pass; every function in touched modules satisfies `max-returns <= 6`.
  - **4D / 4E (`qubes-core-agent-linux`):** `P6-4` (including `ct state established,related accept`, `table ip6 qubes` custom chains, and `delete table ip6 qbs-filter`) and `P6-5a` commute cleanly in both orders with the 12 non-overlapping `pass2-unified` commits.
  - **4F (`onion-grater`) & 4G (`whonix-firewall`):** Bare-`\r` / NUL / DEL control-char filtering, `grouped_pattern()` / `own-onions-only` dependency notes, `oifname "lo"` `skuid != "${SDWDATE_USER}"` + empty-`SDWDATE_USER` `else` fail-closed port-9108 reject, `whonix-host-firewall` `nd-redirect` removal, and `test_firewall_dry_run.sh` (`95/95` standalone `fixups-existing`, `97/97` stacked with `p6`) are all verified. *(Informational external-CI note: `Kicksecure/dist-ai` is an external test repository outside `onion-grater` and `qubes-whonix`; its `40_bisq.yml` `DisableNetwork=1` expectation and 3 `ai`-branch-specific `replace_ips_fixup_test.py` assertions live in `Kicksecure/dist-ai`, not in the staged target repos.)*
- **Global Hygiene Scan:** `100` `.patch` files (`186` commits) across `stage-userspace/out`, `stage-vmm/out`, and `stage-py-net/out` passed secret-regex, LF-only (`0` CRLF), and `Co-authored-by` trailer verification.

### Round-2 Verification Artifacts in `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/cross-signoff/round2/`

- `verify_r2_all.sh`, `verify_r2_all.log` — clean `git am --whitespace=error` & `git diff --check` verification across the 14:45 UTC `p4-gui-x11` variants and `stage-py-net` full stacks.
- `test_toctou_wedge.py`, `test_rapid_wedge.py`, `r2-1445-{main,r43}-{case-ab,toctou-wedge}/`, `r2-1445-main-{s08,race-t2}/` — live ASan+UBSan `qubes-guid` + `xfwm4-qubes` verification of the 14:45 UTC `p4-gui-x11` patches.
- `test_r2_target4.py`, `test_r2_target4.log`, `test_r2_target4_og_wf_ast.log` — independent `4A`–`4G` functional, AST `max-returns`, and 100-file / 186-commit hygiene verification.

---

## Round-3 Userspace Stage Cross-Signoff

- **Reviewer:** `Cross-Signoff-Userspace` (`gemini-4-carbon#high`, independent cross-family defensive QA)
- **Date:** 2026-12-05 (UTC)
- **Audited Directory (read-only):** `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/stage-userspace/out/` (`p4-gui-x11/`, `p5-ipc-userspace/`, `rebased-and-pass2/` — `29` `.patch` files / `60` commits + `3` `README.md` + `3` `SHA256SUMS.txt` = `35` files total, including the `Polish-Userspace-And-V4320` updates)
- **Verification Workspace (write-isolated):** `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/cross-signoff/round3-userspace/`
- **Threat-Model & Claim-Bar Check:** Every staged item is accurately labeled `"no security impact demonstrated"` / `advisories/02-outside-threat-model-worth-fixing/` (non-QSB).
- **Overall Round-3 Userspace Verdict:** **ALL 29 PATCH FILES PASS (`29/29 PASS`, `0 NEEDS-CHANGE`).**

### Round-3 Userspace Verdict Matrix (All 29 Patch Files + Metadata)

| Folder / File | Commits | SHA-256 Prefix | Target Base (+ Prerequisites) | Verdict | Cross-Family Verification Summary |
|---|---:|---|---|---|---|
| `p4-gui-x11/qubes-gui-daemon-p4-main.patch` | 2 | `f3e1dda91b46c9f5` | `main` @ `9d1dc9648e` + 7 verified | **PASS** | Strict `git am --whitespace=error` + `diff --check` clean; reference `+`/`-` hunks verified in Round 2 & Round 3. |
| `p4-gui-x11/qubes-gui-daemon-p4-r43.patch` | 2 | `021b89019622c06b` | `release4.3` @ `1fec627cf1` + 7 verified | **PASS** | 100% byte-identical `+`/`-` hunks to `main`; strict `git am` + `diff --check` clean. |
| `p4-gui-x11/qubes-gui-daemon-p4-main-upstream.patch` | 2 | `b081ba39a010ff43` | `main` @ `4d8c2519ec` (plain) | **PASS** | 100% byte-identical `+`/`-` hunks; preserves upstream `#11316` `border-bypass` (`051f39e`, `9a6c804`, `fba5824`); live `S01` + `11316` (`1264/1264` border px) + `TOCTOU_WEDGE` PASS. |
| `p4-gui-x11/qubes-gui-daemon-p4-r43-upstream.patch` | 2 | `c698b7a4df686607` | `release4.3` @ `0542143e1b` (`v4.3.20`, plain) | **PASS** | 100% byte-identical `+`/`-` hunks; preserves upstream `#11316` (`5210198`, `5bedb94`, `28f007d`); live `S01` + `11316` (`1264/1264` border px) + `TOCTOU_WEDGE` PASS. |
| `p4-gui-x11/qubes-gui-daemon-p4-main-v4320-stack.patch` | 2 | `460d365baf79f60f` | `main` @ `4d8c2519ec` + 5 verified (`11330a`, `11330c`, `h03`, `11326e`, `s4`) | **PASS** | 100% byte-identical `+`/`-` hunks; preserves `#11316` + `h03` `XDeleteProperty(..., g->frame_extents)`; live ASan+UBSan `11316` (`1264/1264`) + `TOCTOU_WEDGE` PASS (`0` sanitizer reports). |
| `p4-gui-x11/qubes-gui-daemon-p4-r43-v4320-stack.patch` | 2 | `fffa2783d80539a4` | `release4.3` @ `0542143e1b` + 5 verified (`-r43`) | **PASS** | 100% byte-identical `+`/`-` hunks; preserves `#11316` + `h03` `XDeleteProperty(..., g->frame_extents)`; live ASan+UBSan `11316` (`1264/1264`) + `TOCTOU_WEDGE` PASS (`0` sanitizer reports). |
| `p5-ipc-userspace/qubes-linux-utils-main.patch` | 3 | `f37caf2d787b6244` | `main` @ `a760ba7cd9` + `frontiers` + `s6` | **PASS** | `unpack.c:272` `free(path_dup)` has zero double-free/UAF across all return & `do_exit()` error paths (`test_unpack_paths.c` ASan+UBSan+LSan PASS); `unicode.c` guard order & `gptfixer` checks intact; `make -C qrexec-lib check` PASS. |
| `p5-ipc-userspace/qubes-linux-utils-r43.patch` | 3 | `9f446a1050b9b401` | `release4.3` @ `2c79ddbf9d` + `frontiers` + `s6` | **PASS** | Identical `+`/`-` hunks to `main` (omits stray `qubes_pure_parse_nonneg_ll` prototype on `r43`); ASan+UBSan+LSan multi-path `unpack` & `make -C qrexec-lib check` PASS. |
| `p5-ipc-userspace/qubes-app-u2f-main.patch` | 2 | `7a5668d5e7bb8b18` | `main` @ `c3e581b080` + `h07` + `s6` | **PASS** | Regressive `_mux()` 5s-abort and `0x12`/`INVALID_CBOR` hunks 100% absent; `P5-06` `hidemu.py` + `util.py` `int_to_bytes(0)` + `protocol.py` + `ctap2.py` + `mux.py` (`code > 0xFF` clamp) intact; `mypy` `0` errors, `pylint` `0` new msgs, `73/73` pytest PASS. |
| `p5-ipc-userspace/qubes-app-u2f-r43.patch` | 2 | `7a5668d5e7bb8b18` | `main` @ `c3e581b080` + `h07` + `s6` (R4.3 builds `main`) | **PASS** | Byte-identical to `-main.patch`; verified on R4.3 target branch. |
| `p5-ipc-userspace/qubes-core-qrexec-main.patch` | 3 | `ff4f0065d12cbc18` | `main` @ `662cbf08f7` + `11331a` + `h02` + `s6` | **PASS** | `DispVM` policy `KeyError`/stale-`default_dispvm` guards (`black` + `pylint` `10.00/10`), `parse_socket_ident()` ASan/UBSan (`16/16` edge cases, `'%s'` log quotes kept), and 3 `int LLVMFuzzerTestOneInput` harnesses verified. |
| `p5-ipc-userspace/qubes-core-qrexec-r43.patch` | 3 | `c7290c12cf364481` | `release4.3` @ `205db68abd` + `11331a` + `h02` + `s6` | **PASS** | Identical `+`/`-` hunks to `main`; `black` + `pylint` `10.00/10` + `parse_socket_ident()` ASan/UBSan `16/16` PASS. |
| `p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch` | 1 | `064913a269410e4a` | `main` @ `506ed5d5d1` + `rebased-and-pass2` | **PASS** | `timestamp_seen` bounds `command_GENKEY`; stacks cleanly on updated `rebased-and-pass2` (`mypy --strict` `0` errors, `pylint` `10.00/10`, `34` tests OK). |
| `p5-ipc-userspace/qubes-app-linux-split-gpg2-r43.patch` | 1 | `064913a269410e4a` | `main` @ `506ed5d5d1` + `rebased-and-pass2` (R4.3 builds `main`) | **PASS** | Byte-identical to `-main.patch`. |
| `p5-ipc-userspace/qubes-rpm-oxide-main.patch` | 2 | `61876aee8f3509c7` | `main` @ `7d453a2889` + `frontiers` + `s5b` | **PASS** | `rpmTagTypeGetClass` typedefs in `ffi.c` + non-Linux `CStr`/`libc::size_t`/`if let Some(ref tmp)` in `rpmcanon.rs`; `CFLAGS="-Wall -Wextra -Werror" RUSTFLAGS="-D warnings" cargo test --workspace --all-features` `72/72` PASS on FC41 & FC44. |
| `p5-ipc-userspace/qubes-rpm-oxide-r43.patch` | 2 | `61876aee8f3509c7` | `release4.3` = `main` @ `7d453a2889` + `frontiers` + `s5b` | **PASS** | Byte-identical to `-main.patch`. |
| `p5-ipc-userspace/qubes-app-linux-input-proxy-main.patch` | 1 | `dbd9ef2fc233445d` | `main` @ `6a517c4c7d` + `frontiers` + `s4` | **PASS** | `long_set_all_bits()` (`REL_CNT=16`, `LED_CNT=16`, `KEY_CNT=768`, `ABS_CNT=64`) + `{ 0 }` `absinfo_setup`; dead negative-bit guards omitted while negative indices still return `0` (`test_ip_bits` ASan/UBSan PASS). |
| `p5-ipc-userspace/qubes-app-linux-input-proxy-r43.patch` | 1 | `dbd9ef2fc233445d` | `main` @ `6a517c4c7d` + `frontiers` + `s4` (R4.3 builds `main`) | **PASS** | Byte-identical to `-main.patch`. |
| `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` | 2 | `6710e1bd1a715aa0` | `main` @ `e15ab90f9a` (standalone P7 rebase) | **PASS** | `mypy --ignore-missing-imports` `0` errors; `dash -n` / `bash -n` clean; `TC_40_USBProxy_scripts` `5/5` PASS under `dash`. |
| `p5-ipc-userspace/qubes-app-linux-usb-proxy-r43.patch` | 1 | `50b3eb8cf5fdc9fc` | `release4.3` @ `207cf66afa` + `s6-r43` | **PASS** | Fixes POSIX `sh` `if ! port_status=$(grep ...); then status=$?` (`0`) and empty `local_busid` on `release4.3`; `mypy` `0` errors + `TC_40_USBProxy_scripts` `5/5` PASS under `dash`. |
| `rebased-and-pass2/02-qubes-vmm-xen-stubdom-linux-s2.patch` | 3 | `ab1ed0ebb1873a54` | `main` @ `33cfacfd50` | **PASS** | Diff vs P7 `rebased/out/` is exclusively the 3 blank context lines in `qemu/gui-agent-qubes-gui.patch`; passes `git am --whitespace=error` and `make -C tests check` (ASan/UBSan `test-vchan-socket-proxy` + `test-init-dm-argv.sh`). |
| `rebased-and-pass2/01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` | 2 | `7a96fc69af05123e` | `main` @ `9c7c0302c4` | **PASS** | Standalone `git am --whitespace=error` clean; `xen_refs`/`qubesgui_domid` + `old_image` unref, `qubesgui_surface_pages()`, `int64_t` discard & motion delta clamping verified. |
| `rebased-and-pass2/qubes-app-linux-split-gpg-main.patch` | 3 | `52a35ef88e5114ae` | `main` @ `fc30cff92b` | **PASS** | Disallows `--trusted-key` (with `--always-trust` in `gpg-client-wrapper`), restricts `--trust-model` to `always`/`direct`/`auto`, fixes `0xF4` `total_size = 4` & `multiplex.c`; ASan/UBSan `test_trust_options.py` `OK` + `bash -n`/`dash -n` PASS. |
| `rebased-and-pass2/qubes-app-linux-split-gpg2-main.patch` | 2 | `3e5b5003be3daf17` | `main` @ `506ed5d5d1` | **PASS** | Updated `test_hardening.py:166` (`typing.Dict[bytes, typing.Union[KeyInfo, SubKeyInfo]]`) resolves the upstream CI `mypy --strict splitgpg2` gate (`0` errors across 6 files, `pylint` `10.00/10`, `34` tests OK). |
| `rebased-and-pass2/qubes-app-linux-usb-proxy-main.patch` | 2 | `6710e1bd1a715aa0` | `main` @ `e15ab90f9a` | **PASS** | Byte-identical (`6710e1bd...`) to `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`; `mypy` + `TC_40` `5/5` PASS. |
| `rebased-and-pass2/qubes-desktop-linux-manager-main.patch` | 2 | `e0f99cdb54d20221` | `main` @ `61f1abeab4` | **PASS** | Escapes all Pango markup sinks via `GLib.markup_escape_text()`, adds `RemoteVM = 5`, fixes `RowWrapper.__lt__` `<`; `black -l88 --check` passes across all 122 repo files (`0` diffs). *(Cosmetic note: commit 2/2 retains P7's `Qubes Security Audit <audit@qubes-os.local>` author header.)* |
| `rebased-and-pass2/qubes-app-linux-gpg-sign-main.patch` | 1 | `a64773aad0fe5bf0` | `main` @ `22cf787946` | **PASS** | Rejects lowercase `a-f` fingerprints with exit `16`; `make all check` (ASan/UBSan `test-signer.sh`) PASS (`all signer checks passed`). |
| `rebased-and-pass2/qubes-core-qubesdb-pass2-main.patch` | 4 | `7b1f07c79a3fba31` | `main` @ `0e21ba3580` + `11322` + `s6` | **PASS** | Rejects `QDB_RESP_OK` with data, `CMD_RM` empty path (`path[-1]`), OOM value clobber, and `WATCH`/`UNWATCH` with data; ASan/UBSan `make -C tests/regression check` `9/9` PASS. |
| `rebased-and-pass2/qubes-core-qubesdb-pass2-r43.patch` | 2 | `5a5d5380e07cdc6c` | `release4.3` @ `aeb3c8d848` + `11322-r43` + `s6-r43` | **PASS** | Updated 2-commit series backports Q1 (`CMD_RM` empty-path `path[-1]` guard) alongside Q2 (`QDB_RESP_OK` with data) onto `release4.3`; ASan/UBSan `make -C tests/regression check` `5/5` PASS. |
| `{p4-gui-x11,p5-ipc-userspace,rebased-and-pass2}/{SHA256SUMS.txt,README.md}` | — | — | Metadata & documentation (`6` files) | **PASS** | `sha256sum -c SHA256SUMS.txt` passes `6/6`, `14/14`, and `9/9` (`29/29` total); `0` CRLF, `0` secret matches, `60/60` `Co-authored-by` trailers (`verify_29_master.log`). |

---

### Detailed Round-3 Technical Audit Notes

#### 1. `p4-gui-x11/`: Hunk Equivalence & Upstream `#11316` (`border-bypass`) Preservation
- **Exact `+`/`-` Equivalence Across All 6 Variants:** Programmatic extraction (`verify_polish_updates.sh`) confirmed that every added and removed code line in both Commit 1/2 (`gui-daemon: do not change override_redirect of a window the WM manages`) and Commit 2/2 (`gui-daemon: read _NET_WORKAREA from its start in update_work_area()`) is 100% byte-identical across `qubes-gui-daemon-p4-{main,r43}.patch`, `qubes-gui-daemon-p4-{main,r43}-upstream.patch` (`4d8c2519ec` / `0542143e1b`), and `qubes-gui-daemon-p4-{main,r43}-v4320-stack.patch` (`4d8c2519ec` / `0542143e1b` + `11330a`, `11330c`, `h03`, `11326e`, `s4`). In `v4320-stack`, `h03`'s `XDeleteProperty(g->display, vm_window->local_winid, g->frame_extents);` immediately after `handle_unmap(g, vm_window);` is also preserved.
- **Preservation of Upstream `border-bypass` (`QubesOS/qubes-issues#11316`):**
  1. `do_shm_update()` is 100% untouched by P4 (`fn_up == fn_post` verified in `verify_deep_runtime.py`), preserving `051f39e`/`5210198` (window-size clamping before border decision so tiny `1x1` images do not skip border drawing) and `9a6c804`/`5bedb94` (`image_padding = border_width + border_padding` for `border2` trayicon mode).
  2. In `handle_map()`, `(void) XMapWindow(...)` is replaced in-place by `map_vm_window(g, vm_window);` *before* `if (vm_window->override_redirect) { do_shm_update(...); ... XFlush(g->display); }`, preserving `fba5824`/`28f007d` (post-map border redraw and immediate flush).
  3. **Early-Return Invariant Check:** In `handle_map()`, `vm_window->override_redirect` is invariantly `0` whenever `vm_window->map_request_pending || vm_window->local_frame_winid != None` holds (`map_vm_window()` only sets `map_request_pending` when `!override_redirect`, `process_xevent_reparent()` clears `override_redirect = 0` whenever setting `local_frame_winid != 0`, and `handle_configure_from_vm()` never transitions `0 -> 1`). Thus, neither early return can skip initial border drawing for an unmapped `override_redirect=1` popup.
  4. **Live Xvfb Pixel & Wedge Proofs (`round3-userspace/run_11316_and_rpm.log`, `verify_polish_updates.log`):** Tested both plain-upstream (`4d8c2519ec` & `0542143e1b` prod) and `v4320-stack` (`main` & `r43` ASan+UBSan): `test_11316_border_bypass.py` painted `1264/1264` `0xcc0000` border pixels on both zero-image (`fba5824`) and `1x1`-image (`051f39e`) popups, and `test_toctou_wedge.py` passed `CASE_A` & `CASE_B` (`SCENARIO_RC=0`, `SANITIZER_REPORTS=0`).

#### 2. `p5-ipc-userspace/`: Memory Safety, Absence of Regressive Hunks & Bounds Verification
- **`qubes-linux-utils-{main,r43}.patch`:**
  - Audited `process_one_file_dir()` (`qrexec-lib/unpack.c:255–288`): `path_dup` is a stack-local `strdup()` pointer never stored externally. On `mkdirat(safe_dirfd, last_segment, 0700) == 0`, `last_segment` (pointing inside `path_dup`) is never dereferenced again, `free(path_dup)` runs once, and `return;` exits immediately before the `EEXIST` path. On `mkdirat() != 0`, `path_dup` remains live across `openat(safe_dirfd, last_segment, ...)`, all error branches terminate via `static _Noreturn void do_exit()`, and the `EEXIST` completion path frees `path_dup` once at line 288. Proven under Clang ASan+UBSan+LSan (`detect_leaks=1:halt_on_error=1`) across nested directory creation, `EEXIST` second-pass `0500`/`0555` chmod fixups, `ENOTDIR` file/dir collision, `ENOENT` missing parent, and `../` rejection (`test_unpack_paths.c`: `0` leaks, `0` errors on `main` and `r43`).
  - Confirmed `unicode.c` (`while (j < max_text_line_length && untrusted_str[i])` + `(size_t)utf8_ret > max_text_line_length - j`), `pure.h` NUL-termination docs (without the nonexistent `qubes_pure_parse_nonneg_ll` prototype on `release4.3`), and `gptfixer/gpt.c` (`sectors < 6`, `EXIT_IO`, `StartingLBA > EndingLBA`, `old_sectors < 6`).
- **`qubes-app-u2f-{main,r43}.patch`:**
  - Confirmed `_mux()` is 100% untouched (slow user touches continue waiting across `DEVICE_TIMEOUT` rounds) and `0x12` / `INVALID_CBOR` does not appear anywhere in the patch (unsupported CTAP2 commands still raise `0x01` `INVALID_COMMAND`).
  - Confirmed all `P5-06` `client/hidemu.py` fixes (`init.bcnt > const.MAX_MSG_SIZE` -> `INVALID_LENGTH`, `if self.remaining > 0`, `self.sync()` before `INVALID_SEQ` in `cont()`, `ctypes.memset` continuation zeroing, `cid == CTAPHID_CID.RESERVED`), `util.int_to_bytes(0) == b"\x00"`, `InvalidRequest` `int_to_bytes()`, `req_cls(InvalidRequest(APDU.WRONG_DATA))` (keeping 2-byte `0x6a80` on `CTAPHID.MSG` while clamping `code > 0xFF` to `0x01` on `fido2` and `sys_usb/mux.py`), and `Ctap2Request` `GetInfo` empty-payload + `Mapping` checks (`run_container_qa.log`: `mypy` `0` errors, `pylint` `0` new warnings, `73/73` unit tests + protocol assertions PASS).
- **Remaining `p5-ipc-userspace/` Patches:** Verified `qubes-core-qrexec-{main,r43}.patch` (`black` + `pylint` `10.00/10`, `parse_socket_ident()` ASan/UBSan `16/16` edge cases without `long long` overflow, 3 fuzzers returning `int`), `qubes-app-linux-split-gpg2-{main,r43}.patch` (`timestamp_seen`), `qubes-rpm-oxide-{main,r43}.patch` (`72/72` `cargo test --workspace --all-features` on FC41 & FC44), `qubes-app-linux-input-proxy-{main,r43}.patch` (exact `*_CNT` bitmaps under ASan/UBSan), and `qubes-app-linux-usb-proxy-{main,r43}.patch` (`mypy` `0` errors, `TC_40_USBProxy_scripts` `5/5` under `dash` on both `main` and `r43`).

#### 3. `rebased-and-pass2/`: Whitespace Normalization, Rebases, `mypy --strict` & `qubesdb` R4.3 Backport
- **`02-qubes-vmm-xen-stubdom-linux-s2.patch`:** `diff -u` against P7's `rebased/out/02-qubes-vmm-xen-stubdom-linux-s2.patch` confirmed that the only code change is stripping the single trailing space on 3 blank context lines inside the embedded `qemu/gui-agent-qubes-gui.patch` so `git am --whitespace=error` passes; `make -C tests check` (ASan/UBSan `test-vchan-socket-proxy` + `test-init-dm-argv.sh`) passes cleanly.
- **`rebased-and-pass2/qubes-app-linux-split-gpg2-main.patch` (`3e5b5003...`):** Updating `splitgpg2/test_hardening.py:166` from bare `dict` to `typing.Dict[bytes, typing.Union[KeyInfo, SubKeyInfo]]` makes upstream CI's `mypy --strict splitgpg2` pass with `0` errors across all 6 source files (`pylint splitgpg2` `10.00/10`, `./run-tests.sh` `34` tests OK), both standalone and with `p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch` stacked on top.
- **`rebased-and-pass2/qubes-core-qubesdb-pass2-r43.patch` (`5a5d5380...`):** Expanding `r43` from 1 commit to 2 commits cleanly backports Pass-2 commit 2 (`daemon: reject RM with an empty path` in `daemon/db-cmds.c` and `daemon/db-core.c`) onto `release4.3`, passing `5/5` ASan/UBSan regression tests (`make -C tests/regression check`) alongside `9/9` on `qubes-core-qubesdb-pass2-main.patch`.
- **Remaining `rebased-and-pass2/` Patches:** Verified `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch`, `qubes-app-linux-split-gpg-main.patch` (ASan/UBSan `test_trust_options.py` `OK`), `qubes-app-linux-usb-proxy-main.patch`, `qubes-desktop-linux-manager-main.patch` (`black -l88 --check` `0` diffs across all 122 files), and `qubes-app-linux-gpg-sign-main.patch` (`make all check` ASan/UBSan `all signer checks passed`).

### Round-3 Userspace Verification Artifacts in `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/cross-signoff/round3-userspace/`

- `verify_29_master.py`, `verify_29_master.log` — final 35-file (`29` patches / `60` commits) `SHA256SUMS.txt`, CRLF/secret/trailer hygiene, and fresh-clone `git am --whitespace=error` + `git diff --check` verification.
- `verify_polish_updates.sh`, `verify_polish_updates.log` — 6-way `p4-gui-x11` `+`/`-` hunk equivalence, `split-gpg2` `mypy --strict` + `pylint` + `34`-test suite, `qubesdb-pass2-r43` `5/5` ASan/UBSan suite, and `v4320-stack` ASan+UBSan `#11316` + `TOCTOU_WEDGE` live runs (`p4-v4320-{main,r43}-{11316,toctou}-asan/`).
- `test_11316_border_bypass.py`, `run_11316_and_rpm.log`, `p4-now-{main,r43}-{s01,11316,toctou-wedge}/`, `rpm-{frontiers-fc41-rust,build-rust-tcb-fc44}.log` — live Xvfb `#11316` pixel checks (`1264/1264` border pixels on zero-image and `1x1`-image popups) on `4d8c2519ec` & `0542143e1b` + FC41/FC44 `rpm-oxide` `--all-features` suites (`72/72` passed).
- `test_unpack_paths.c`, `verify_deep_runtime.py`, `verify_deep_runtime.log`, `run_container_qa.sh`, `run_container_qa.log`, `run_part2_qa.sh`, `run_part2_qa.log`, `test_psi_qr-{main,r43}.c` — `unpack.c:272` multi-path ASan+UBSan+LSan harness, `u2f` / `dlm` / `usb-proxy` / `qrexec` / `input-proxy` / `split-gpg` / `gpg-sign` / `stubdom` verification logs.
