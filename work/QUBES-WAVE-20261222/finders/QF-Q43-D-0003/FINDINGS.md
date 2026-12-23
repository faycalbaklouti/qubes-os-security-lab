# Findings — Chunk Q43-D-0003 (`qubes-gui-daemon/gui-daemon/xside.c:1-892`)

## LEAD Q43-D-0003-01 | qubes-gui-daemon/gui-daemon/xside.c:747 | `/run/qubes/appviewer.lock` opened without `O_CLOEXEC`, letting orphaned `qrexec-client` hold the cross-qube GUI lock after `qubes-guid` exits

- **Trust boundary & call chain:**
  `guest -> dom0/GuiVM` (cross-boundary persistent denial of service affecting every other qube's GUI windows and global clipboard).
  1. `main()` (`qubes-gui-daemon/gui-daemon/xside.c:5063`) -> `mkghandles()` (`xside.c:747-748`): opens `/run/qubes/appviewer.lock` **without `O_CLOEXEC`** (also without `O_NOFOLLOW`), storing the descriptor in `g->inter_appviewer_lock_fd`.
  2. When the qube uses qrexec clipboard (`g->qrexec_clipboard == 1`, set automatically for stubdomain GUI at `xside.c:735-736`, for Windows qubes via `-Q`, or for any standalone HVM that requests Windows / `rpc-clipboard` features via `qubes.FeaturesRequest` / `qubes.NotifyTools`), a user secure-copy (`Ctrl+Shift+C`) or secure-paste (`Ctrl+Shift+V`) enters `is_special_keypress()` (`xside.c:1581`).
  3. Copy path: `is_special_keypress()` (`xside.c:1595`) -> `fetch_qubes_clipboard_using_qrexec()` (`xside.c:1190`) calls `inter_appviewer_lock(g, 1)` (`flock(g->inter_appviewer_lock_fd, LOCK_EX)` at `xside.c:3702`), then calls `run_clipboard_rpc(g, CLIPBOARD_COPY)` (`xside.c:1191`).
     Paste path: `is_special_keypress()` (`xside.c:1615`) calls `inter_appviewer_lock(g, 1)`, then calls `paste_qubes_clipboard_using_qrexec()` (`xside.c:1642`) -> `run_clipboard_rpc(g, CLIPBOARD_PASTE)` (`xside.c:1229`).
     (In a GuiVM, `evaluate_clipboard_policy()` -> `evaluate_clipboard_policy_domU()` at `xside.c:1378` also forks and execs `qrexec-client-vm` while holding `inter_appviewer_lock(g, 1)`.)
  4. `run_clipboard_rpc()` (`xside.c:1129-1168`) calls `fork()` and then `execl(QREXEC_CLIENT_PATH, ...)` (`xside.c:1165`) or `execl(QREXEC_CLIENT_VM_PATH, ...)` (`xside.c:1167`) without closing `g->inter_appviewer_lock_fd`. Neither `qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c`) nor `qrexec-client-vm` (`qubes-core-qrexec/agent/qrexec-client-vm.c`) closes inherited file descriptors above 2.
  5. Other qubes' `qubes-guid` processes block on the same `/run/qubes/appviewer.lock` via `inter_appviewer_lock(g, 1)` during every window SHM attach (`qubes_xcb_send_xen_fd`, `xside.c:3737`) and every global clipboard operation (`handle_clipboard_data`, `xside.c:1316`; `is_special_keypress`, `xside.c:1615`).

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted qube controls the lifetime of its `qubes.ClipboardCopy` / `qubes.ClipboardPaste` RPC handler (and a standalone HVM can self-enable `rpc-clipboard` via `qubes.FeaturesRequest`, `qubes-core-admin/qubes/ext/windows.py:48`).

  Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:747-754`):
  ```c
      g->inter_appviewer_lock_fd = open("/run/qubes/appviewer.lock",
              O_RDWR | O_CREAT, 0660);
      if (g->inter_appviewer_lock_fd < 0) {
          perror("create lock");
          exit(1);
      }
      /* ignore possible errors */
      fchmod(g->inter_appviewer_lock_fd, 0660);
  ```

  Because Linux `flock(2)` locks are associated with the kernel open file description (OFD) and `g->inter_appviewer_lock_fd` lacks `O_CLOEXEC`, the exec'd `qrexec-client` / `qrexec-client-vm` process inherits a live reference to the locked OFD. When the untrusted qube stalls its clipboard RPC, not only does `qubes-guid` block holding `/run/qubes/appviewer.lock`, **killing the offending `qubes-guid` process (via `qvm-xkill`, `SIGTERM`, or `SIGKILL`) fails to release the lock**: the orphaned `qrexec-client` child stays alive holding the inherited file descriptor and keeps `flock(LOCK_EX)` locked. Every other qube's `qubes-guid` remains deadlocked on `appviewer.lock` (unable to map/attach new windows or use the global clipboard) even after the offending `qubes-guid` is gone, until the user manually locates and kills the orphaned `qrexec-client` process or shuts down/kills the attacking qube. Note that other lock/fd opens in `xside.c` (`xen_dir_fd` at `:687`, `xen_fd` at `:689`, `get_boot_lock` at `:4895`, `shmid_filename` at `:4985`) already pass `O_CLOEXEC` (and `O_NOFOLLOW`), whereas `inter_appviewer_lock_fd` at `:747` omitted both.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - The attacking qube has `qrexec_clipboard == 1` (true by default for any Windows qube with QWT, any stubdomain-GUI HVM where `domid != target_domid`, or any standalone HVM that requests `os=Windows` + `qrexec=1` via `qubes.FeaturesRequest` / `qubes.NotifyTools`).
  - The user initiates one secure copy (`Ctrl+Shift+C`) or secure paste (`Ctrl+Shift+V`) on a window of that qube.
  - The user then kills the hung `qubes-guid` (e.g., via `qvm-xkill` or `kill`) expecting normal GUI operation for other qubes to resume.
  - Note: in Qubes OS threat model, pure availability / DoS is normally lower severity than isolation breaks, though persistent cross-qube GUI lockup surviving daemon termination is a clear cross-boundary DoS defect.

- **Decisive verification observation:**
  1. Launch a `qubes-guid` with `-Q` (or stubdom `domid != target_domid`) and trigger `Ctrl+Shift+C` / `Ctrl+Shift+V` while the qube's `qubes.ClipboardCopy` / `qubes.ClipboardPaste` hangs.
  2. Inspect `/proc/<qrexec-client-pid>/fd` (or `/proc/locks`): confirm `qrexec-client` holds an inherited open FD to `/run/qubes/appviewer.lock`.
  3. Terminate the stalled `qubes-guid` (`SIGKILL` / `SIGTERM` / `qvm-xkill`) and verify `qubes-guid` has exited.
  4. Attempt `flock(LOCK_EX | LOCK_NB)` on `/run/qubes/appviewer.lock` (or open a new window in another qube): observe `EWOULDBLOCK` / permanent stall before adding `O_CLOEXEC`, and immediate lock release upon `qubes-guid` exit after adding `O_CLOEXEC` at `xside.c:747-748`.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Partially related, distinct root cause (new):** `ref/tracker/docs/audits/entry-points-2026-12-17.md` ("A qube can hold the shared GUI lock") reported that `fetch_qubes_clipboard_using_qrexec` / `paste_qubes_clipboard_using_qrexec` holds `appviewer.lock` while waiting for `run_clipboard_rpc`, but did **not** report the missing `O_CLOEXEC` on `open("/run/qubes/appviewer.lock", ...)` at `mkghandles()` (`xside.c:747-748`) or that the lock persists after `qubes-guid` is killed due to FD inheritance into `qrexec-client`.
  - Also not in `history.tsv` or `QSBs/`.

- **Comparison with `r44` tree:**
  Present identically in `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:747-754`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:mkghandles -k 10`: checked `cleanup` (`xside.c:4913`), `main` (`xside.c:4927`, uses `O_CLOEXEC|O_NOFOLLOW` on `shmid_filename` `:4985` and `/dev/null` `:5019`), `qubes_xcb_send_xen_fd` (`xside.c:3750`, uses `O_CLOEXEC`).
  - `qubesidx.py query --tree all -k 10 'open lock file O_RDWR O_CREAT flock without O_CLOEXEC'`: checked all top hits:
    - `qubes-gui-daemon/gui-daemon/xside.c:4891` (`get_boot_lock`): properly uses `O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC`.
    - `qubes-gui-daemon/shmoverride/shmoverride.c:541` (`try_init`): properly uses `O_RDWR | O_CLOEXEC | O_CREAT | O_NOCTTY`.
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:857`: properly uses `O_RDWR | O_CREAT | O_CLOEXEC`.
    - `qubes-linux-utils/not-script/not-script.c:64` (`setup_loop`): opens `LOCK_FILE` without `O_CLOEXEC`, but closes `lock` at line 100 and does not `fork`/`exec` while holding the lock.
    - `qubes-core-admin/qubes/app.py:1286` (`Qubes._acquire_lock`): Python 3 `os.open()` sets `O_CLOEXEC` by default (PEP 446).

- **Confidence:** `high` — verified directly from `xside.c:747-748,1129-1168,1190-1203,1615-1663,3702`, `qrexec-client.c`, `qrexec-client-vm.c`, and confirmed Linux `flock(2)` OFD inheritance semantics experimentally in Python on this host kernel.

---

## LEAD Q43-D-0003-02 | qubes-gui-daemon/gui-daemon/xside.c:640 | `qubes_get_all_atom_properties()` omits `act_type`/`act_fmt` validation and computes retry length from `bytesleft` only, causing infinite loop or OOB read

- **Trust boundary & call chain:**
  `local X11 client / WM (or indirectly guest-triggered _NET_WM_STATE churn) -> dom0/GuiVM qubes-guid` (availability hang / memory-safety bug in `qubes-guid`; cross-boundary reachability from an untrusted guest is indirect and constrained).
  1. `mkghandles()` (`xside.c:770`) calls `qubes_get_all_atom_properties(g->display, g->root_win, g->net_supported, &state_list, &nitems)` at startup (also leaks `state_list` by never calling `XFree(state_list)`).
  2. `process_xevent_propertynotify()` (`xside.c:2636`) calls `qubes_get_all_atom_properties(g->display, vm_window->local_winid, g->wm_state, &state_list, &nitems)` whenever `_NET_WM_STATE` changes on a mapped guest window (which a guest can induce via `handle_wmflags()` at `xside.c:3372-3488` sending `_NET_WM_STATE` `ClientMessage` requests to the WM).

- **Attacker control, vulnerable code, and failure mode:**
  Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:640-665`):
  ```c
  static bool qubes_get_all_atom_properties(Display *const display,
          Window const window, Atom property, long **state_list, size_t *items) {
      assert(state_list && "NULL state_list in qubes_get_all_atom_properties");
      assert(items && "NULL items in qubes_get_all_atom_properties");
      *items = 0;
      unsigned long nitems = 0, bytesleft = 0;
      Atom act_type = None;
      int act_fmt = 0, ret;
  retry:
      /* Ensure we read all of the atoms */
      *state_list = NULL;
      ret = XGetWindowProperty(display, window, property,
              0, (10 * 4 + bytesleft + 3) / 4, False, XA_ATOM, &act_type, &act_fmt,
              &nitems, &bytesleft, (unsigned char**)state_list);
      if (ret != Success) {
          XFree(*state_list);
          *state_list = NULL;
          return false;
      }
      if (bytesleft) {
          XFree(*state_list);
          goto retry;
      }
      *items = nitems;
      return true;
  }
  ```

  Three defects combine here:
  1. **Infinite loop on `act_type != XA_ATOM`:** By the X11 `GetProperty` protocol specification, if `property` exists with a non-empty value whose actual type differs from `req_type` (`XA_ATOM`), `XGetWindowProperty` returns `Success` with `nitems == 0` and `bytesleft == <property byte length> > 0`. Because `qubes_get_all_atom_properties()` never checks `act_type` (nor `act_fmt == 0` / `act_type == None`), `if (bytesleft)` is always true and `goto retry` spins forever, freezing `qubes-guid` at 100% CPU/X11 traffic.
  2. **Infinite oscillation loop on concurrent property growth beyond 10 atoms:** On iteration 1 (`bytesleft == 0`), `long_length` is `(10 * 4 + 0 + 3) / 4 = 10` (40 bytes). If the property currently has `N > 10` atoms (e.g. `N = 50`, 200 bytes), iteration 1 returns `nitems = 10, bytesleft = 160`. Iteration 2 requests `(40 + 160 + 3) / 4 = 50` longs. If the property grows by even 1 atom (to `N = 51`, 204 bytes) between iteration 1 and 2, iteration 2 returns `nitems = 50, bytesleft = 4`. Iteration 3 then computes `(40 + 4 + 3) / 4 = 11` longs (dropping back from 50 to 11 because `bytesleft` was added to the constant `10 * 4` instead of the previous request length!), which returns `bytesleft = 160`, and iteration 4 again requests `50` longs, getting `bytesleft = 4` — oscillating `50 -> 11 -> 50 -> 11 ...` forever until the property shrinks.
  3. **Heap out-of-bounds read if `act_type == XA_ATOM && act_fmt != 32`:** `act_fmt` is never validated to equal `32`. If the property has type `XA_ATOM` with format 8 or 16, Xlib allocates `nitems * 1` or `nitems * 2` bytes, while callers (`mkghandles:776`, `process_xevent_propertynotify:2647`) dereference `state_list[i]` as `long` (`8 * nitems` bytes on x86_64). (Additionally, in `process_xevent_propertynotify:2636-2642`, if `qubes_get_all_atom_properties()` returns `false` while `g->log_level == 0`, the `return;` is mistakenly inside `if (g->log_level > 0)`, though `*items = 0` and `*state_list = NULL` prevents a crash there.)

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under Qubes OS defaults (dom0/GuiVM running Xfce/xfwm4), `_NET_SUPPORTED` and `_NET_WM_STATE` are written by the trusted local window manager as valid 32-bit `XA_ATOM` arrays.
  - For `_NET_WM_STATE`, xfwm4 normally stores at most ~6-8 atoms on a window (`< 10`), and a guest cannot directly choose `act_type`, `act_fmt`, or arbitrary atoms in `_NET_WM_STATE` (only request standard WM states via `MSG_WINDOW_FLAGS`, `xside.c:3381-3487`).
  - Therefore, reaching the type-mismatch hang, format-8/16 OOB read, or >10-atom oscillation requires either a buggy/custom window manager or a local dom0/GuiVM X11 client modifying `_NET_SUPPORTED` or `_NET_WM_STATE` (or a WM exposing >10 `_NET_WM_STATE` atoms while the guest toggles flags concurrently).
  - Unverified assumption: whether any supported Qubes WM (xfwm4, KWin, i3, awesome) can place >10 atoms in `_NET_WM_STATE` on a guest-controlled window.

- **Decisive verification observation:**
  1. Set a root property `_NET_SUPPORTED` (or a mapped guest window's `_NET_WM_STATE`) to type `XA_STRING` (non-empty) and trigger `qubes_get_all_atom_properties()` -> observe `qubes-guid` hang indefinitely in `retry` loop sending continuous `GetProperty` requests.
  2. Set the property to `XA_ATOM` format 8 with 16 bytes -> under ASan, observe a heap-buffer-overflow read in caller indexing `state_list[i]` as `long`.
  3. Set the property to 50 `XA_ATOM` items and grow to 51 items between the first and second `XGetWindowProperty` replies -> observe infinite oscillation between `long_length = 50` and `long_length = 11`.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New in `qubes-gui-daemon`.** A sibling missing-`act_type`/`act_fmt` bug was previously reported in the *guest-side* `qubes-gui-agent-linux/gui-agent/vmside.c` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md`, and `qubes-gui-agent-linux#279`), but `qubes-gui-daemon/gui-daemon/xside.c:qubes_get_all_atom_properties()` and its infinite retry-loop bugs were not reported in `history.tsv` or `ref/tracker/`.

- **Comparison with `r44` tree:**
  Present identically in `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:640-665`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:qubes_get_all_atom_properties -k 10` and `qubesidx.py query --tree all -k 10 'XGetWindowProperty actual_type actual_format bytes_after retry loop'`:
    - `qubes-gui-daemon/gui-daemon/xside.c:479,508` (`update_work_area`): explicitly checks `act_fmt == 32` and `act_type == XA_CARDINAL` (no retry loop).
    - `qubes-gui-daemon/gui-daemon/xside.c:1863` (`moveresize_vm_window` reading `_NET_FRAME_EXTENTS`): **sibling missing `act_fmt == 32 && act_type == XA_CARDINAL` check** at `xside.c:1867` (`if (ret == Success && nitems == desktop_coordinates_size)` without checking `act_fmt` or `act_type`, outside chunk `Q43-D-0003`, also leaks `frame_extents` if `ret == Success && nitems != 4`).
    - `qubes-gui-daemon/window-icon-updater/icon-receiver:228`: checks `remote_id_reply.format == X_FORMAT_WINDOWID` (32) cleanly.

- **Confidence:** `low` (for cross-boundary security impact; `high` that the C logic bugs exist) — the infinite loops and missing `act_type`/`act_fmt` checks are clear, deterministic defects in `qubes_get_all_atom_properties()`, but triggering them under default Qubes OS dom0/xfwm4 requires a buggy WM or local dom0 X11 client rather than an untrusted guest acting alone.
