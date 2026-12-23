# Findings — Chunk Q43-D-0006

Chunk: `Q43-D-0006` (`r43`, class `R43D`)
File: `qubes-gui-daemon/gui-daemon/xside.c:2686-3577`

---

## LEAD Q43-D-0006-01 | qubes-gui-daemon/gui-daemon/xside.c:3549 | Override-redirect popups rise above active lock screen due to early break in `restack_windows` and incomplete `should_keep_on_top` matcher

- **Trust boundary & call chain:** `guest -> GuiVM/dom0` (compromised AppVM/DispVM displaying an override-redirect popup above dom0's active screen locker or confirmation prompt).
  Call chain:
  `main()` (`xside.c:5143`) -> `handle_message()` (`xside.c:4069-4070`, `MSG_MAP`) -> `handle_map()` (`xside.c:3582-3640`, specifically `xside.c:3628-3638`) -> `restack_windows()` (`xside.c:3526-3577`) -> `should_keep_on_top()` (`xside.c:3492-3521`).

- **Attacker-controlled inputs, vulnerable code, and root cause:**
  An untrusted qube controls the creation (`MSG_CREATE`), mapping (`MSG_MAP` with `override_redirect=1`), and unmapping (`MSG_UNMAP`) of its own override-redirect windows.

  Vulnerable code in `restack_windows()` (`qubes-gui-daemon/gui-daemon/xside.c:3547-3576`):
  ```c
      current_pos = -1;
      goal_pos = -1;
      for (i = 0; i < (int) children_count; i++) {
          if (children_list[i] == vm_window->local_winid) {
              current_pos = i;
              break;
          } else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
              goal_pos = i;
      }

      /* Reorder if needed */

      if (current_pos != -1 && goal_pos != -1) {
          Window to_restack[2];

          assert(current_pos > goal_pos);
  ...
          to_restack[0] = children_list[goal_pos];
          to_restack[1] = vm_window->local_winid;

          XRestackWindows(g->display, to_restack, 2);
      }

      XFree(children_list);
      return goal_pos;
  ```
  And in `should_keep_on_top()` (`qubes-gui-daemon/gui-daemon/xside.c:3499-3516`):
  ```c
      /* Check if the window has override_redirect attribute, and is mapped. */
      ret = XGetWindowAttributes(g->display, window, &attr);
      if (!(ret && attr.override_redirect && attr.map_state == IsViewable))
          return false;

      /* Check if this is a dom0 screensaver window by looking at window class.
       * (VM windows have a prefix, so this is not spoofable by a VM). */
      ret = XGetClassHint(g->display, window, &hint);
      if (!ret)
          return false;

      result = false;
      for (i = 0; i < MAX_SCREENSAVER_NAMES && g->screensaver_names[i]; i++) {
          if (strcmp(hint.res_name, g->screensaver_names[i]) == 0) {
              result = true;
              break;
          }
      }
  ```
  Caller `handle_map()` (`qubes-gui-daemon/gui-daemon/xside.c:3628-3639`):
  ```c
      map_vm_window(g, vm_window);

      if (vm_window->override_redirect) {
          /* force window update to draw colorful frame, even when VM have not
           * sent any content yet */
          do_shm_update(g, vm_window, 0, 0, vm_window->width, vm_window->height);
          if (restack_windows(g, vm_window) == -1) {
              // Ensure override redirect window is raised after mapping
              // But only if no screensaver is active
              XRaiseWindow(g->display, vm_window->local_winid);
          }
          XFlush(g->display);  // Ensure redraw and raise takes effect immediately
      }
  ```

  Two defects combine:
  1. `XQueryTree()` returns `children_list` in **bottom-to-top** stacking order. Whenever `vm_window->local_winid` is already stacked **below** an active screen locker `S` — either because the qube created the window before the screen locked, or because the qube mapped it once while locked (so `restack_windows()` moved it below `S`), sent `MSG_UNMAP`, and sent `MSG_MAP` a second time — `restack_windows()` encounters `vm_window->local_winid` first and executes `break;` at `xside.c:3552` before reaching `S`. It therefore returns `goal_pos = -1`. `handle_map()` at `xside.c:3633` interprets `-1` as "no screensaver is active" and executes `XRaiseWindow()`, raising the untrusted qube's override-redirect window directly **above** the active screen locker (bypassing lock-screen coverage even for lockers listed in `g->screensaver_names`, such as `xscreensaver`, or `xfce4-screensaver` after adding its name).
  2. `should_keep_on_top()` only matches viewable override-redirect windows whose `WM_CLASS` `res_name` is in `g->screensaver_names` (defaulting solely to `"xscreensaver"` at `xside.c:4650`, omitting Qubes 4.3's default `xfce4-screensaver`) and does not keep managed dom0 security dialogs (such as `qrexec-policy-agent` confirmation prompts) above qube override-redirect popups.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  No special configuration is required under Qubes OS 4.3 defaults (`override_redirect = "allow"`, `xfce4-screensaver` default locker; and for the early-break bug in `restack_windows()`, any configured screen locker including `xscreensaver`). An attacker can map multiple override-redirect popups (each up to 90% of work area) to cover 100% of the locked screen or cover a focused qrexec prompt. Note: while the screen locker holds keyboard/pointer grabs, no input reaches the qube (UI spoofing / lock-screen occlusion); for a focused qrexec prompt with `default_target=`, Enter can approve the hidden prompt (`ADV:91`).

- **Decisive observation for verification:**
  With a recognized screen locker active (listed in `--screensaver-name`), have a qube create an override-redirect window, map it (confirming `restack_windows()` places it below the locker), unmap it, and map it again (or map a window created prior to locking). Observe via `XQueryTree` on dom0's root window that the qube's override-redirect window is now stacked **above** the screen locker window and visible on the locked display.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported (unmerged in both `r43` and `r44`).**
  - The `restack_windows()` early-break bug and missing `xfce4-screensaver` default are reported in open PR `QubesOS/qubes-gui-daemon#201` and `ref/tracker/advisories/02-outside-threat-model-worth-fixing/43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md`.
  - Covering focused qrexec confirmation prompts is reported in `QubesOS/qubes-issues#6768`, `ADV:90`, and `ADV:91`.

- **Comparison with `r44`:**
  **Present (identical).** `r44` `qubes-gui-daemon/gui-daemon/xside.c:3746-3831` (`should_keep_on_top`, `restack_windows`) and `xside.c:3836-3894` (`handle_map`) are byte-for-byte identical to `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:restack_windows` and `should_keep_on_top`: top hits are internal `xside.c` window lifecycle functions (`handle_map`, `validate_override_redirect`, `force_on_screen`, `moveresize_vm_window`).
  - `qubesidx.py query "restack_windows should_keep_on_top screensaver XRaiseWindow override_redirect lock screen"`: returned `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py` (`RPCConfirmationWindow._show` L531-533, `FocusStealingHelper._window_state_event` L324-336 — the qrexec prompt counterpart covered by `ADV:90`/`ADV:91`), `qubes-gui-daemon/screen-layout-handler/watch-screen-layout-changes.c:main` (only watches RandR events, no restacking), and `qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.watch_window` (only watches destruction, no restacking). No other repo implements X11 lock-screen restacking.

- **Confidence:** `high` — the early-break logic defect is directly evident from source inspection of `restack_windows()` + `handle_map()`, and was independently confirmed live in the tracker's PR #201 proof.

---

## LEAD Q43-D-0006-02 | qubes-gui-daemon/gui-daemon/xside.c:2995 | Unbounded `MSG_CREATE` root-window flooding causes cross-qube `restack_windows` DoS, `XQueryTree` 16-bit `nChildren` overflow crashing other qubes' `qubes-guid`, and lock-screen restack bypass

- **Trust boundary & call chain:** `guest -> GuiVM/dom0` and `guest -> peer qube GUI` (any compromised AppVM/DispVM degrading or crashing the GUI daemons of all other running qubes, e.g., VaultVM, and dom0 X11 clients).
  Call chain:
  - Attacker qube A: `main()` (`xside.c:5143`) -> `handle_message()` (`xside.c:4061-4062`, `MSG_CREATE`) -> `handle_create()` (`xside.c:2995-3053`) -> `mkwindow()` (`xside.c:358-461`) -> `XCreateWindow(g->display, g->root_win, ...)` (`xside.c:372`).
  - Victim qube B (any other qube mapping a menu/tooltip/popup): `handle_message()` (`xside.c:4070`, `MSG_MAP`) -> `handle_map()` (`xside.c:3633`) -> `restack_windows()` (`xside.c:3526-3577`) -> `XQueryTree(g->display, g->root_win, ...)` (`xside.c:3536`) -> `should_keep_on_top()` (`xside.c:3492-3521`) -> `XGetWindowAttributes()` (`xside.c:3500`).

- **Attacker-controlled inputs, vulnerable code, and root cause:**
  An untrusted qube controls the number of `MSG_CREATE` messages sent over vchan (each only 36 bytes: 12-byte `msg_hdr` + 24-byte `msg_create`) with arbitrary unique `uint32_t` window IDs.

  Vulnerable code in `handle_create()` (`qubes-gui-daemon/gui-daemon/xside.c:2995-3046`):
  ```c
  static void handle_create(Ghandles * g, XID window)
  {
      struct windowdata *vm_window;
      struct msg_create untrusted_crt;

      vm_window =
          (struct windowdata *) calloc(1, sizeof(struct windowdata));
  ...
      read_struct(g->vchan, untrusted_crt);
      /* sanitize start */
      VERIFY((int) untrusted_crt.width >= 0
             && (int) untrusted_crt.height >= 0);
      vm_window->width =
          min((int) untrusted_crt.width, MAX_WINDOW_WIDTH);
      vm_window->height =
          min((int) untrusted_crt.height, MAX_WINDOW_HEIGHT);
  ...
      vm_window->remote_winid = window;
      if (!list_insert(g->remote2local, window, vm_window)) {
          fprintf(stderr, "list_insert(g->remote2local) failed\n");
          exit(1);
      }
      vm_window->transient_for = NULL;
      vm_window->local_winid = mkwindow(&ghandles, vm_window);
  ...
      if (!list_insert
          (g->wid2windowdata, vm_window->local_winid, vm_window)) {
          fprintf(stderr, "list_insert(g->wid2windowdata failed\n");
          exit(1);
      }
  ```
  And in `restack_windows()` (`qubes-gui-daemon/gui-daemon/xside.c:3528-3555`):
  ```c
      Window root;
      Window parent;
      Window *children_list;
      unsigned int children_count;
      int i, current_pos, goal_pos;

      /* Find all windows below parent */

      XQueryTree(g->display, g->root_win, &root, &parent, &children_list, &children_count);

      if (!children_list) {
          fprintf(stderr, "XQueryTree returned an empty list\n");
          return 0;
      }
  ...
      for (i = 0; i < (int) children_count; i++) {
          if (children_list[i] == vm_window->local_winid) {
              current_pos = i;
              break;
          } else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
              goal_pos = i;
      }
  ```

  Although `qubes-gui-daemon/gui-daemon/guid.conf:67` documents `# windows_count_limit = 500;`, no window count limit is implemented anywhere in `xside.c` (`windows_count` was removed from `Ghandles` in 4.1.20, `debian/changelog:413`). Every `MSG_CREATE` calls `mkwindow()` -> `XCreateWindow(g->display, g->root_win, ...)` as an unmapped 1x1 direct child of dom0's shared `g->root_win`. Because the windows are never mapped, `xfwm4` never reparents them, so every one stays in `g->root_win`'s child list until `MSG_DESTROY` or VM shutdown. A single `qubes-guid` X11 client has 20–21 bits of XID space (~1M–2M windows in Xorg), far exceeding 65,536.

  This causes three cross-qube impacts in dom0/GuiVM:
  1. **Cross-qube `O(N)` synchronous X11 scan DoS (for any large `N`, e.g. 20,000–65,535 windows):** Whenever *any other qube* (such as VaultVM) maps an override-redirect popup (menu, dropdown, tooltip), that victim qube's `qubes-guid` runs `restack_windows()` -> `XQueryTree(root_win)` and calls `should_keep_on_top()` -> synchronous `XGetWindowAttributes()` (`X_GetWindowAttributes` + `X_GetGeometry` + `_XReply`) for every single unmapped root child created by the attacker qube below the victim's popup (and for *all* root children under PR #201's full-stack scan). Tens of thousands of synchronous X11 round trips per popup stall every other qube's GUI for seconds and saturate dom0 Xorg CPU.
  2. **`XQueryTree` 16-bit `CARD16 nChildren` overflow / fatal X11 wire desync at `N >= 65,536` root children:** In the core X11 protocol (`/usr/include/X11/Xproto.h:477-491`), `xQueryTreeReply.nChildren` is a 16-bit `CARD16` (max 65,535), while `xQueryTreeReply.length` is a 32-bit `CARD32`. Disassembly of `/lib/x86_64-linux-gnu/libX11.so.6` (`XQueryTree` at `0x3af86`–`0x3b022`) confirms `libX11` loads `movzwl -0x50(%rbp), %esi` (16-bit `rep.nChildren`), returns immediately without draining trailing reply bytes if `rep.nChildren == 0` (at 65,536 children), and otherwise calls `_XRead32()` for only `rep.nChildren * 4` bytes, ignoring `rep.length`. If dom0's Xorg `ProcQueryTree` truncates `reply.nChildren = numChildren` while writing all `numChildren * 4` bytes on the wire (as standard Xorg `dix/dispatch.c` does), `libX11` leaves 262,144+ unread bytes in the X11 connection stream, immediately desynchronizing and fatally crashing every victim qube's `qubes-guid` (and any dom0 X11 client such as `xfwm4` or `xscreensaver` calling `XQueryTree(root_win)`). Even if Xorg instead returns `BadAlloc` for `> 65,535` children, `x11_error_handler()` (`xside.c:250-277`) does not ignore `X_QueryTree` errors, so `MAKE_X11_ERRORS_FATAL` still calls `exit(1)` and terminates every victim qube's `qubes-guid`. Furthermore, at 65,537 children (`nChildren` wraps to 1), `children_list` contains only the attacker's oldest window and omits any active screen locker, bypassing lock-screen restacking even with PR #201 applied. Additionally, `restack_windows()` (`xside.c:3530,3536`) leaves `children_list` and `children_count` uninitialized and ignores the return value of `XQueryTree()` (which returns `0` without writing `*children = NULL` on `_XReply` failure, verified at `libX11.so.6` `0x3af7e`–`0x3b030`).
  3. **Dom0 Xorg server memory exhaustion:** Each `MSG_CREATE` allocates an X11 window plus ~10 properties in dom0's shared Xorg process (and up to 64 KiB of `_NET_WM_ICON` data per window when `-i /path/to/png` sets `g->icon_data` at `xside.c:406-409`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Works from any default AppVM or DispVM with GUI enabled; requires zero privileges inside the qube beyond connecting to/controlling its own GUI vchan (or creating X11 windows inside the qube, though X11 inside the qube is capped by its own Xorg client XIDs/memory unless talking directly to vchan as root/gui-agent inside the compromised qube).
  - Unverified assumption to test live on Fedora 41 dom0 Xorg (`xorg-x11-server-Xorg` 21.1.x): confirm whether dom0's Xorg `ProcQueryTree` at 65,536 root children truncates `CARD16 nChildren` (causing libX11 stream desync) or returns `BadAlloc` (causing `x11_error_handler` fatal `exit(1)`), and measure wall-clock popup latency in a second qube at `N = 20,000` and `N = 65,536`.

- **Decisive observation for verification:**
  From an attacker qube sending `MSG_CREATE` directly over vchan (1x1 unmapped windows, `override_redirect=0`), create `N = 20,000` and then `N = 65,536` windows. In a separate victim qube (e.g., `vault`), trigger a normal override-redirect popup (menu/tooltip) and observe: (1) multi-second stall in the victim's `qubes-guid` during `restack_windows()` at `N = 20,000`, and (2) fatal X11 protocol error / I/O error / `exit(1)` of the victim qube's `qubes-guid` (closing all victim qube windows) at `N >= 65,536`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** Zero hits for unbounded `MSG_CREATE` window count, `windows_count_limit`, `XQueryTree`, `CARD16 nChildren`, or cross-qube `restack_windows()` flooding in `history.tsv`, `ref/tracker/advisories/`, `ref/tracker/docs/`, or `ref/tracker/audit/phase1/gui-daemon.md`.

- **Comparison with `r44`:**
  **Present (identical).** `r44` `qubes-gui-daemon/gui-daemon/xside.c:3249-3307` (`handle_create`), `3746-3775` (`should_keep_on_top`), and `3780-3831` (`restack_windows`), as well as `guid.conf:67`, are byte-for-byte identical to `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:handle_create`: top hits are other `xside.c` handlers (`mkwindow`, `handle_destroy`, `handle_map`, `handle_configure_from_vm`, `handle_window_dump`).
  - `qubesidx.py query "unbounded window creation XCreateWindow resource exhaustion denial of service"` and cross-repo grep for `QueryTree`: checked `qubes-gui-daemon/window-icon-updater/icon-receiver:187` (`refresh_windows_mapping`), which also calls `self.conn.core.QueryTree(self.root)` when `_NET_CLIENT_LIST` is empty (non-EWMH window managers) and issues `GetProperty` for every child; XCB frames replies by `length` (avoiding wire desync) but `root_tree.children` is still truncated modulo 65,536 and loops over all attacker root children. Also checked `qubes-gui-daemon/screen-layout-handler/watch-screen-layout-changes.c` (does not query window tree).

- **Confidence:** `high` — zero window limit in `handle_create()` (contradicting `guid.conf:67`), unconditional `O(N)` `XQueryTree` + synchronous `XGetWindowAttributes` loop in `restack_windows()`/`should_keep_on_top()`, and 16-bit `movzwl` `nChildren` handling in `libX11.so.6` `XQueryTree` are all directly verified from source and binary disassembly.

---

## LEAD Q43-D-0006-03 | qubes-gui-daemon/gui-daemon/xside.c:3500 | Unhandled `X_GetGeometry` `BadDrawable` error inside `should_keep_on_top()` allows a peer qube to crash another qube's `qubes-guid` via concurrent window destruction

- **Trust boundary & call chain:** `guest -> peer qube GUI` (compromised AppVM A crashing victim qube B's `qubes-guid` in dom0/GuiVM, closing all of victim qube B's windows).
  Call chain:
  - Victim qube B maps any override-redirect popup: `handle_message()` (`xside.c:4070`, `MSG_MAP`) -> `handle_map()` (`xside.c:3633`) -> `restack_windows()` (`xside.c:3526-3577`) -> `should_keep_on_top()` (`xside.c:3492-3521`, calling `XGetWindowAttributes()` at `xside.c:3500`) -> libX11 `_XGetWindowAttributes()` (`X_GetWindowAttributes` opcode 3 + `X_GetGeometry` opcode 14) -> `x11_error_handler()` (`xside.c:250-277`) -> `exit(1)` (`xside.c:276`).
  - Attacker qube A concurrently creates and destroys root-child windows via `MSG_CREATE` (`xside.c:2995`) / `MSG_DESTROY` (`xside.c:3078`).

- **Attacker-controlled inputs, vulnerable code, and root cause:**
  Attacker qube A controls the lifetime (creation and destruction timing) of its own X11 windows, which are direct children of dom0's shared `g->root_win` and are therefore enumerated by victim qube B's `restack_windows()` and passed into `should_keep_on_top()`.

  Vulnerable code in `should_keep_on_top()` (`qubes-gui-daemon/gui-daemon/xside.c:3492-3508`):
  ```c
  static bool should_keep_on_top(Ghandles *g, Window window) {
      int ret;
      XWindowAttributes attr;
      XClassHint hint;
      bool result;
      int i;

      /* Check if the window has override_redirect attribute, and is mapped. */
      ret = XGetWindowAttributes(g->display, window, &attr);
      if (!(ret && attr.override_redirect && attr.map_state == IsViewable))
          return false;
  ```
  Paired with `x11_error_handler()` (`qubes-gui-daemon/gui-daemon/xside.c:250-278`):
  ```c
  static int x11_error_handler(Display * dpy, XErrorEvent * ev)
  {
      /* log the error */
      dummy_handler(dpy, ev);
      if ((ev->request_code == X_DestroyWindow
           || ev->request_code == X_UnmapWindow
           || ev->request_code == X_ConfigureWindow
           || ev->request_code == X_GetProperty)
              && ev->error_code == BadWindow) {
          fprintf(stderr, "  someone else already destroyed this window, ignoring\n");
          return 0;
      }
      if (ev->request_code == X_SendEvent && ev->error_code == BadWindow) {
          fprintf(stderr, "  likely window manager restart in progress, ignoring\n");
          return 0;
      }
      /* Permit XGetWindowAttributes errors, as long as they're not for root_win */
      if (ev->request_code == X_GetWindowAttributes &&
          ev->error_code == BadWindow &&
          ev->resourceid != ghandles.root_win) {

          fprintf(stderr, "  someone else already destroyed this window, ignoring\n");
          return 0;
      }

  #ifdef MAKE_X11_ERRORS_FATAL
      exit(1);
  #endif
      return 0;
  }
  ```

  Disassembly of `/lib/x86_64-linux-gnu/libX11.so.6` (`_XGetWindowAttributes` at `0x22870`–`0x22a5f` and its async handler at `0x251b0`–`0x252d3`) confirms that `XGetWindowAttributes()` pipelines **two** X11 wire requests: `X_GetWindowAttributes` (opcode 3) followed by `X_GetGeometry` (opcode 14).
  - If `window` was destroyed *before* `X_GetWindowAttributes` executes, request 1 returns `BadWindow` (causing the async handler at `0x2521d` to clear `state->attr = NULL` and deliver `BadWindow` to `x11_error_handler`, which ignores it at `xside.c:267`), and request 2's `BadDrawable` (`0x0900`) is then swallowed by the async handler at `0x25200`–`0x25211` because `state->attr == NULL`.
  - **However**, if attacker qube A destroys `window` *after* the X server executes `X_GetWindowAttributes` (request 1 succeeds, keeping `state->attr != NULL`) and *before* the X server executes `X_GetGeometry` (request 2 fails with `BadDrawable`, error code 9, request code `X_GetGeometry` = 14) — which can occur when Xorg's smart scheduler preempts victim B's client slice between the two requests during a large `restack_windows()` scan — libX11's async handler sees `state->attr != NULL` (`0x25200: cmpq $0x0, 0x10(%r8); jne 251df`) and delivers `BadDrawable` directly to `x11_error_handler()`.
  - Because `x11_error_handler()` only ignores `X_GetWindowAttributes` + `BadWindow` and does **not** ignore `X_GetGeometry` + `BadDrawable`, and `MAKE_X11_ERRORS_FATAL` is defined (`xside.h:61`), victim qube B's `qubes-guid` immediately executes `exit(1)`, killing all of victim qube B's GUI windows.
  - Notably, `should_keep_on_top()` only reads `attr.override_redirect` and `attr.map_state`, neither of which even requires `X_GetGeometry` (unlike `xcb_get_window_attributes()` on `g->cb_connection`, which sends only `GetWindowAttributes`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS 4.3 configuration (`MAKE_X11_ERRORS_FATAL` defined at `xside.h:61`). Requires attacker qube A to create/destroy windows rapidly (and ideally create thousands of root children via `LEAD Q43-D-0006-02` to make victim B's `restack_windows()` loop span multiple 20 ms Xorg smart-scheduler quanta) while victim qube B maps an override-redirect window (menu/tooltip).
  - Unverified assumption: the practical probability per popup of Xorg's smart scheduler preempting victim B's client right between the two pipelined 8-byte requests (`X_GetWindowAttributes` and `X_GetGeometry`) in Xorg's `Dispatch()` loop needs live measurement.

- **Decisive observation for verification:**
  Run attacker qube A in a tight `MSG_CREATE`/`MSG_DESTROY` loop (across thousands of windows) while victim qube B repeatedly maps/unmaps an override-redirect popup. Observe victim qube B's `qubes-guid` stderr logging `X_GetGeometry` (major opcode 14) with `BadDrawable` (error code 9) and terminating with exit status 1.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** Zero hits for `X_GetGeometry` or `BadDrawable` in `qubes-gui-daemon` across `history.tsv`, `ref/tracker/advisories/`, `ref/tracker/docs/`, and `ref/tracker/audit/phase1/gui-daemon.md`.

- **Comparison with `r44`:**
  **Present (identical).** Both `x11_error_handler()` (`r44` `xside.c:250-278`) and `should_keep_on_top()` (`r44` `xside.c:3746-3775`) are byte-for-byte identical in `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:should_keep_on_top` and `qubesidx.py query "XGetWindowAttributes X_GetGeometry BadDrawable x11_error_handler fatal exit"`: checked all 5 `XGetWindowAttributes` call sites in `r43` (`xside.c:698, 806, 2572, 3500, 4177`). Lines 698, 806, and 4177 query `g->root_win` (never destroyed); line 2572 (`process_xevent_mapnotify`) queries `vm_window->local_winid` (only that VM's own window); only line 3500 (`should_keep_on_top`) queries windows belonging to *other* qubes. Checked `qubes-gui-daemon/window-icon-updater/icon-receiver` (uses XCB `GetProperty` and catches `xproto.WindowError`; does not call `GetGeometry`).

- **Confidence:** `medium` — the libX11 async-handler path that forwards `X_GetGeometry`/`BadDrawable` when `X_GetWindowAttributes` succeeded and the missing handler in `x11_error_handler()` are 100% confirmed from disassembly and source, but the race window between two consecutive pipelined 8-byte X11 requests inside Xorg `Dispatch()` is narrow and its real-world trigger rate requires live measurement.
