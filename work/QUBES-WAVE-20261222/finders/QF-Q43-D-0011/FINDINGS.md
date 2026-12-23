# Security Audit Findings — Chunk Q43-D-0011

Target chunk: `qubes-gui-daemon/window-icon-updater/icon-receiver:1-422` (tree `r43`, class `R43D`, 17 functions).

---

## LEAD Q43-D-0011-01 | qubes-gui-daemon/window-icon-updater/icon-receiver:313 | Single 2048x2048 icon exceeds X11 BIG-REQUESTS max request length and terminates icon-receiver for all qubes

- **Trust boundary:** `guest (any AppVM/DispVM/TemplateVM) -> dom0 / GuiVM` (persistent cross-qube DoS on the shared dom0/GuiVM `icon-receiver` daemon).
- **Exact call chain:**
  1. Untrusted qube connects to `qubes.WindowIconUpdater` (allowed by default in `qubes-gui-daemon/common/90-default-gui-daemon.policy:14`: `qubes.WindowIconUpdater * @anyvm dom0 allow`) -> `qrexec` connects to `/var/run/qubes/icon-receiver.sock` (`qubes-core-qrexec/libqrexec/exec.c:807-830`).
  2. `IconReceiver.handle_clients` (`icon-receiver:337-338`) -> `IconReceiver.handle_client` (`icon-receiver:360-370`).
  3. `IconReceiver.retrieve_icon_for_window` (`icon-receiver:291-310`) -> `qubesimgconverter.Image.get_from_stream_async(reader, ICON_MAXSIZE, ICON_MAXSIZE)` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:46,226-271`) where `ICON_MAXSIZE = 2048`.
  4. `IconReceiver.set_icon_for_window` (`icon-receiver:312-321`) -> `self.conn.core.ChangeProperty(...)` (`xcffib/xproto.py:2708-2712`) -> `self.conn.flush()` (`xcffib/__init__.py:561-574,631-633`).
  5. Unhandled `xcffib.ConnectionException` propagates out of `handle_client` to `main.handle_exception` (`icon-receiver:405-409`) -> `sys.exit(1)`.
- **Attacker control, vulnerable code, and failure mechanism:**
  An untrusted qube controls the window ID line and the `width`, `height`, and RGBA pixel stream sent over `qubes.WindowIconUpdater`, and controls at least one of its own mapped GUI windows so `search_for_window()` succeeds.

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:291-321
    async def retrieve_icon_for_window(self, reader, color):
        # intentionally don't catch exceptions here
        # the Image.get_from_stream method receives UNTRUSTED data
        # from given stream (stdin), sanitize it and store in Image() object
        icon = await Image.get_from_stream_async(reader,
            ICON_MAXSIZE, ICON_MAXSIZE)
        # now we can tint the icon to the VM color
        icon_tinted = icon.tint(color)
        # conver RGBA (Image.data) -> ARGB (X11)
        icon_tinted_data = self._convert_rgba_to_argb(icon_tinted.data)
        icon_property_data = struct.pack(
            "II", icon_tinted.width, icon_tinted.height)
        # and then append the actual icon
        icon_property_data += icon_tinted_data
        return icon_property_data

    def set_icon_for_window(self, window, icon_property_data):
        self.conn.core.ChangeProperty(
            xproto.PropMode.Replace,
            window,
            self.atom_net_wm_icon,  # property
            xproto.Atom.CARDINAL,  # type
            BITS_PER_PIXEL,  # format
            len(icon_property_data) // BYTES_PER_PIXEL,
            icon_property_data)
        self.conn.flush()
  ```

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:405-409
    def handle_exception(loop, context):
        e = context.get('exception')
        if isinstance(e, xcb.ConnectionException):
            logging.error("Connection error: %s", e)
            sys.exit(1)
  ```

  `qubesimgconverter.ICON_MAXSIZE` is `2048` (`qubesimgconverter/__init__.py:46`), so `retrieve_icon_for_window()` accepts a `2048x2048` icon and builds a `16,777,224`-byte (`4,194,306` 32-bit CARDINALs) `icon_property_data` buffer without checking `self.conn.get_maximum_request_length()`. Passing this buffer to `ChangeProperty` requires 6 header words (24 bytes) + 1 BIG-REQUESTS extended-length word (4 bytes) + `4,194,306` property words = `4,194,313` 32-bit words (`16,777,252` bytes). Standard Xorg with BIG-REQUESTS caps requests at `4,194,303` 32-bit words (`16,777,212` bytes; without BIG-REQUESTS, `65,535` words, exceeded even by `256x256`). `libxcb` immediately shuts down the shared X11 connection with `XCB_CONN_CLOSED_REQ_LEN_EXCEED` (`4`), `self.conn.flush()` raises `xcffib.ConnectionException(4)`, and `main.handle_exception` calls `sys.exit(1)`. Because `icon-receiver` is launched once at session login via `/etc/xdg/autostart/qubes-icon-receiver.desktop` (`window-icon-updater/Makefile:10`) with no restarting supervisor, a single message permanently disables window icon updates for every qube in the dom0/GuiVM session.
- **Preconditions under Qubes OS defaults:** None beyond a compromised GUI qube with at least one mapped window (default policy allows `@anyvm -> dom0` on `qubes.WindowIconUpdater`). Note: if Xorg is configured with a larger `maxBigRequestSize` than the default `4194303` 32-bit words, the threshold shifts upward accordingly; standard Fedora/Xorg in Qubes OS 4.3 uses the default `4194303`.
- **Decisive observation for verification:** After a qube sends a single valid `2048x2048` icon for one of its mapped windows over `qubes.WindowIconUpdater`, observe `icon-receiver` log `Connection error:` (code 4 / `XCB_CONN_CLOSED_REQ_LEN_EXCEED`) and exit with status `1`, leaving `/var/run/qubes/icon-receiver.sock` dead and subsequent icon updates from a separate benign qube failing. (Also note that any fix checking `conn.get_maximum_request_length()` should account for all 7 ChangeProperty+BIG-REQUESTS header words plus 2 dimension words, i.e., `width * height + 9`, rather than `+ 8`.)
- **Duplicate check:**
  - `history.tsv`: not listed in any QSB or submitted PR/issue in `docs/submissions.md`.
  - `/srv/lanes/qubeswave/ref/tracker/`: previously found and documented in local tracker (`patches/qubes-gui-daemon.patch` PATCH 11/15, `patches/gui-daemon-evidence.md:57`, `work/FINDINGS-ENTRY-POINTS-20261217/docs.patch:293`), NOT merged upstream in `r43` or `r44`. (Note the unmerged tracker patch checked `width * height + 8 > max_req_len`, omitting the 1 BIG-REQUESTS length word, though no `w, h <= 2048` factors `4,194,295` exactly.)
- **r44 comparison:** **Still vulnerable in `r44`** (`r44/qubes-gui-daemon/window-icon-updater/icon-receiver:303-333,427-431` is identical).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.retrieve_icon_for_window` and `IconReceiver.set_icon_for_window`: all top hits are within `icon-receiver` itself (`AdminVM.icon` at rank 7 is unrelated property accessor).
  - `qubesidx.py query --tree r43 "X11 ChangeProperty maximum request length BIG-REQUESTS ConnectionException exit"`: top hits in `qubes-gui-daemon/gui-daemon/xside.c` (`too_big_window_error:3801`, `bad_length:3810`, `qubes_xcb_handler:230`, `process_xevent_propertynotify:2616`). Checked: `xside.c` runs one `qubes-guid` process per VM (not shared across all VMs), does not call `ChangeProperty` with guest-sized 16 MiB icons, and bounds property payloads (`MAX_WINDOW_WIDTH`/`MAX_WINDOW_HEIGHT`/vchan limits). Grep across `r43`/`r44` confirmed `icon-receiver` is the only dom0/GuiVM `xcffib` daemon.
- **Confidence:** `high` — exact wire-length arithmetic (`4,194,313 > 4,194,303`), `ICON_MAXSIZE = 2048` in `qubesimgconverter`, `xcffib` `@ensure_connected` raising `ConnectionException`, and `main.handle_exception` calling `sys.exit(1)` are all verified directly in source.

---

## LEAD Q43-D-0011-02 | qubes-gui-daemon/window-icon-updater/icon-receiver:337 | Missing per-qube connection limit on r43 allows single-qube dom0/GuiVM memory exhaustion

- **Trust boundary:** `guest (any AppVM/DispVM/TemplateVM) -> dom0 / GuiVM` (cross-boundary memory exhaustion / OOM DoS in dom0 or GuiVM).
- **Exact call chain:**
  1. Untrusted qube initiates multiple concurrent `qubes.WindowIconUpdater` qrexec calls (allowed by default via `qubes-gui-daemon/common/90-default-gui-daemon.policy:14`).
  2. `IconReceiver.handle_clients` (`icon-receiver:334-339`) accepts every incoming Unix socket connection with no per-domain or global limit.
  3. Each concurrent `IconReceiver.handle_client` task (`icon-receiver:341-377`) calls `IconReceiver.retrieve_icon_for_window` (`icon-receiver:366-367`) -> `qubesimgconverter.Image.get_from_stream_async(reader, ICON_MAXSIZE, ICON_MAXSIZE)` (`qubesimgconverter/__init__.py:226-271`) -> `await reader.readexactly(width * height * 4)` (`qubesimgconverter/__init__.py:263`).
- **Attacker control, vulnerable code, and failure mechanism:**
  An untrusted qube controls the number of simultaneous `qubes.WindowIconUpdater` connections (up to `qrexec-daemon`'s `MAX_FDS = 256` per VM in `qubes-core-qrexec/libqrexec/qrexec.h:34`) and controls the declared dimensions and byte pacing on each connection.

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:334-373
    async def handle_clients(self, socket_path=SOCKET_PATH):
        if os.path.exists(socket_path):
            os.unlink(socket_path)
        server = await asyncio.start_unix_server(
            self.handle_client, socket_path)
        await server.serve_forever()

    async def handle_client(self, reader, writer):
        try:
            ...
            domain = header_parts[1]
            color = self.get_color(domain)

            log.info('connected: %s', domain)

            while True:
                untrusted_w = await reader.readline()
                if untrusted_w == b'':
                    break
                if len(untrusted_w) > 32:
                    raise ValueError("WindowID too long")
                remote_winid = (domain, int(untrusted_w))
                icon_property_data = await self.retrieve_icon_for_window(
                    reader, color)
  ```

  On `r43`, `icon-receiver` imposes no limit on concurrent connections per domain. Each connection can send a window ID line, `2048 2048\n`, and `16,777,215` bytes (stalling one byte before completion), pinning `~16 MiB` inside `asyncio.StreamReader._buffer` waiting in `reader.readexactly(16777216)`. With ~240-250 concurrent connections from one qube, `icon-receiver` allocates ~3.8-4.0 GiB of resident RAM in dom0 (matching default dom0 max memory of 4 GiB), triggering the dom0/GuiVM OOM killer.
- **Preconditions under Qubes OS defaults:** None beyond a compromised qube able to run `qrexec-client-vm dom0 qubes.WindowIconUpdater`. Default `qrexec-daemon` `MAX_FDS = 256` limits one qube to ~250 simultaneous connections (~4 GiB peak buffer); multiple compromised qubes multiply this further.
- **Decisive observation for verification:** Open `N > 2` (e.g., 10) concurrent `qubes.WindowIconUpdater` connections from one qube in `r43`, each sending a window ID, `2048 2048\n`, and partial pixel data without closing; observe all `N` connections remain open simultaneously and `icon-receiver` RSS grows by ~16 MiB per connection (whereas `r44` refuses connections past `MAX_CONNECTIONS_PER_DOMAIN = 2`).
- **Duplicate check:**
  - `history.tsv`: not in `history.tsv` directly, but fixed upstream on `main` (`r44`, commit `7ca6dd713b5a`) for `QubesOS/qubes-issues#11202`.
  - `/srv/lanes/qubeswave/ref/tracker/`: missing `release4.3` backport previously documented as `U5-03` (`docs/uncovered-territories-coverage-2026-12-12.md:39`, `work/FINDINGS-ENTRY-POINTS-20261217/docs.patch:293`, comment on `QubesOS/qubes-issues#11202`), still unfixed in `r43`.
- **r44 comparison:** **Fixed in `r44`** via `MAX_CONNECTIONS_PER_DOMAIN = 2` (`r44/qubes-gui-daemon/window-icon-updater/icon-receiver:56,125-128,367-376,398-402`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.handle_clients` and `qubesidx.py query --tree r43 "asyncio start_unix_server qrexec socket unbounded concurrent connections memory exhaustion"`: checked top hits:
    - `qubes-core-admin/qubes/api/__init__.py:296-304,495-556` (`QubesDaemonProtocol` / `create_servers`): enforces `self.buffer_size` per connection in `data_received()`, and Admin API access is policy-restricted (not `@anyvm allow`).
    - `qubes-core-qrexec/qrexec/server.py:50-78` (`SocketService`): no explicit connection limit or read cap, but used for `dom0 -> GuiVM` (`policy.Ask`/`policy.Notify`), not `@anyvm -> dom0`.
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:142-207,328-344`: restricts callers to authorized policy/GuiVM clients and bounds reads to 96 bytes (`read_all_up_to_limit`).
- **Confidence:** `high` — directly confirmed by `r43` vs `r44` diff, `qubesimgconverter.ICON_MAXSIZE = 2048`, and `qrexec.h` `MAX_FDS = 256`.

---

## LEAD Q43-D-0011-03 | qubes-gui-daemon/window-icon-updater/icon-receiver:313 | Unchecked ChangeProperty BadWindow error on shared X11 connection kills other qubes' icon streams and aborts event draining

- **Trust boundary:** `guest (AppVM A) -> dom0 / GuiVM -> peer guest (AppVM B)` (cross-qube denial of service breaking window icon updates for other qubes and corrupting/stalling `icon-receiver`'s X11 event drain).
- **Exact call chain:**
  1. Attacker qube A triggers `IconReceiver.set_icon_for_window(w, data)` (`icon-receiver:312-321`) on a window `w` that has already been destroyed (either via direct `MSG_DESTROY` race or deterministically via a permanently stale mapping created when `w` is destroyed before un-flushed `IconReceiver.watch_window(w)` at `icon-receiver:145-150,234` takes effect).
  2. `set_icon_for_window` sends an **unchecked** X11 `ChangeProperty` request (`xcffib/xproto.py:2708`, `is_checked=False`). Xorg responds with an asynchronous `BadWindow` error packet (`response_type == 0`) on `icon-receiver`'s single shared X11 connection `self.conn`.
  3. On `add_reader` callback (`icon-receiver:251-252`), `IconReceiver.handle_pending_events` (`icon-receiver:261`) calls `self.conn.poll_for_event()`. `libxcb` reads queued packets from the X11 socket into its user-space event queue; `xcffib.Connection.hoist_event()` (`xcffib/__init__.py:683-686`) invokes `_process_error()` (`xcffib/__init__.py:644-649`) on the first `BadWindow` packet and raises `xcffib.xproto.WindowError`, aborting the `for ev` drain loop while leaving any subsequent `BadWindow` packets buffered inside `libxcb`'s user-space queue (with the kernel socket FD now empty, so `epoll` does not re-trigger `add_reader`).
  4. When innocent victim qube B sends an icon update, victim B's `IconReceiver.handle_client` (`icon-receiver:369`) calls `IconReceiver.search_for_window` (`icon-receiver:244`) -> `IconReceiver.handle_pending_events` (`icon-receiver:261`) -> `self.conn.poll_for_event()`, which pops attacker A's buffered `BadWindow` packet and raises `xproto.WindowError` inside victim B's `handle_client` coroutine.
  5. `handle_client` (`icon-receiver:341-377`) has no `except` block; its `finally:` closes victim B's qrexec connection. Repeating this 5 times while victim B's `icon-sender` reconnects and immediately runs `initial_sync()` causes victim B's `icon-sender` (`restart_tries = 5`, `fail_threshold_seconds = 5`) to exit permanently (`giving up after 5 tries`).
- **Attacker control, vulnerable code, and failure mechanism:**
  Attacker qube A controls creation/destruction timing of its own GUI windows (via `qubes-guid` `MSG_CREATE`/`MSG_DESTROY`) and the timing/rate of icon frames sent on its `qubes.WindowIconUpdater` stream.

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:145-150
    def watch_window(self, w):
        self.conn.core.ChangeWindowAttributesChecked(
            w,
            xproto.CW.EventMask,
            [xproto.EventMask.StructureNotify]
        )

  # qubes-gui-daemon/window-icon-updater/icon-receiver:230-234
                    win_remote_id = (domain, self._unpack_int32_array(
                        remote_id_reply)[0])
                    self.remote2local_window_map[win_remote_id] = w
                    self.local2remote_window_map[w] = win_remote_id
                    self.watch_window(w)

  # qubes-gui-daemon/window-icon-updater/icon-receiver:261-276
        for ev in iter(self.conn.poll_for_event, None):
            if isinstance(ev, xproto.DestroyNotifyEvent):
                ...
            elif isinstance(ev, xproto.CreateNotifyEvent):
                for remote_winid, icon_property_data in list(self.icon_cache):
                    try:
                        local_winid = self.search_for_window(remote_winid)
                        self.set_icon_for_window(local_winid, icon_property_data)
                        self.icon_cache.remove((remote_winid, icon_property_data))
                    except (KeyError, ValueError):
                        pass

  # qubes-gui-daemon/window-icon-updater/icon-receiver:312-321
    def set_icon_for_window(self, window, icon_property_data):
        self.conn.core.ChangeProperty(
            xproto.PropMode.Replace,
            window,
            self.atom_net_wm_icon,  # property
            xproto.Atom.CARDINAL,  # type
            BITS_PER_PIXEL,  # format
            len(icon_property_data) // BYTES_PER_PIXEL,
            icon_property_data)
        self.conn.flush()
  ```

  Three bugs compose cleanly here:
  1. `watch_window(w)` sends `ChangeWindowAttributesChecked` after `GetProperty` without calling `.check()` or `self.conn.flush()`; if `w` is destroyed before `StructureNotify` applies, `DestroyNotifyEvent` never arrives and `(A, remote_winid) -> w_dead` stays permanently pinned in `remote2local_window_map`.
  2. `set_icon_for_window()` uses unchecked `ChangeProperty`, routing `BadWindow` errors onto the shared X11 event stream instead of handling them locally with `ChangePropertyChecked(...).check()` and invalidating stale map entries.
  3. `handle_pending_events()` neither catches `xcb.X11Error`/`xproto.WindowError` around `poll_for_event()` nor isolates `handle_client()` from X11 errors originating in another qube's request. Because `libxcb` buffers all readable socket packets in user space on one `poll_for_event()` call, a burst of `BadWindow` responses leaves primed error packets in `libxcb`'s user-space queue that deterministically crash subsequent innocent `handle_client()` callers.
- **Preconditions under Qubes OS defaults:** None beyond a compromised GUI qube A and any victim GUI qube B running default `qubes-gui-agent` (`icon-sender`). Note: `icon-sender` behavior (`restart_tries = 5`, `fail_threshold_seconds = 5`, immediate `initial_sync()`) was verified against the shipped Fedora 44 `icon-sender` snapshot in `/srv/lanes/qubeswave/ref/tracker/work/EXP-U7/shipped/fedora-44-xfce/usr/lib/qubes/icon-sender:326-346`; other OS templates may vary in reconnect policy, though every victim `handle_client` disconnect in dom0/GuiVM occurs identically.
- **Decisive observation for verification:** Have qube A create and destroy a window while sending a burst of `1x1` icon frames for that window ID so `BadWindow` responses are queued on `icon-receiver`'s X11 connection; then have benign qube B send a normal `1x1` icon update for one of its windows and observe `icon-receiver` immediately close qube B's `qubes.WindowIconUpdater` connection due to `xcffib.xproto.WindowError` raised inside qube B's `handle_client` task (and after 5 such disconnects within 5s each, observe qube B's `icon-sender` log `giving up after 5 tries` and exit).
- **Duplicate check:**
  - `history.tsv`: **new** (not present).
  - `/srv/lanes/qubeswave/ref/tracker/`: **new** (no mention of `WindowError`, `BadWindow`, or unchecked `ChangeProperty` in `icon-receiver`).
- **r44 comparison:** **Still vulnerable in `r44`** (`r44/qubes-gui-daemon/window-icon-updater/icon-receiver:151-156,242-246,273-288,324-333,353-404` retains the exact same unchecked `ChangeProperty`, un-flushed `watch_window`, and unhandled `poll_for_event()` error path).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.handle_pending_events` and `qubesidx.py query --tree r43 "xcffib poll_for_event WindowError unchecked ChangeProperty X11 error event"`: top non-self hits are `qubes-gui-daemon/gui-daemon/xside.c` (`qubes_xcb_handler:230-248`, `x11_error_handler:250-279`, `process_xevent:2950-2968`). Checked: `xside.c` explicitly ignores `BadWindow` in `x11_error_handler` and runs one `qubes-guid` per VM, so it is not affected by this cross-VM pattern. No other dom0/GuiVM process in `r43`/`r44` uses `xcffib`.
- **Confidence:** `high` — `xcffib/__init__.py:608-615,644-649,683-686` and `xcffib/xproto.py:2708-2712` directly confirm unchecked `ChangeProperty` errors are hoisted into `xproto.WindowError` inside `poll_for_event()`, and `icon-receiver` has zero `X11Error`/`WindowError` handling in `handle_pending_events` or `handle_client`.

---

## LEAD Q43-D-0011-04 | qubes-gui-daemon/window-icon-updater/icon-receiver:269 | Mutual recursion between handle_pending_events and search_for_window plus global 5-slot icon_cache causes RecursionError, X11 scan amplification, and cross-qube cache eviction

- **Trust boundary:** `guest (AppVM A) -> dom0 / GuiVM -> peer guest (AppVM B)` (cross-qube icon loss, event-loop CPU/X11 amplification DoS, and `RecursionError` terminating innocent `handle_client` tasks or aborting X11 event draining).
- **Exact call chain:**
  1. Attacker qube A sends 5 small (`1x1`) icon updates for 5 nonexistent window IDs -> `IconReceiver.handle_client` (`icon-receiver:369-372`) catches `KeyError` from `search_for_window` and calls `IconReceiver.cache_icon` (`icon-receiver:323-332`), filling all 5 slots of the global `self.icon_cache` list (evicting any pending icons of other qubes).
  2. Attacker qube A creates windows via `qubes-guid` (`gui-daemon/xside.c:2995-3053` `handle_create` -> `XCreateWindow(root)` at `xside.c:372`, which imposes no window count limit). Because `icon-receiver` selects `SubstructureNotify` on `self.root` (`icon-receiver:102-104`), Xorg emits a `CreateNotifyEvent` for every created window (and every WM reparenting frame).
  3. `IconReceiver.handle_pending_events` (`icon-receiver:261-276`) pops `CreateNotifyEvent` #1 -> loops over `list(self.icon_cache)` -> calls `IconReceiver.search_for_window(remote_winid)` (`icon-receiver:272`).
  4. `search_for_window` (`icon-receiver:244`) unconditionally calls `self.handle_pending_events()`, which pops `CreateNotifyEvent` #2 -> calls `search_for_window()` -> calls `handle_pending_events()`, adding 2 Python stack frames per queued `CreateNotifyEvent` until Python hits `sys.getrecursionlimit()` (`1000`) and raises `RecursionError` (not caught by `except (KeyError, ValueError):` at `icon-receiver:275`).
  5. Even below the recursion limit, on unwind every `CreateNotifyEvent` frame iterates all 5 missing entries in `self.icon_cache` and invokes `self.refresh_windows_mapping()` (`icon-receiver:246`) **5 times synchronously per `CreateNotifyEvent`**, blocking the asyncio loop with 5x `_NET_CLIENT_LIST` + uncached-window `GetProperty` scans.
- **Attacker control, vulnerable code, and failure mechanism:**
  Attacker qube A controls the 5 entries stored in global `self.icon_cache` (via fake window IDs on `qubes.WindowIconUpdater`), can hold up to `5 * 16 MiB = 80 MiB` permanently in `self.icon_cache`, and controls `CreateNotifyEvent` bursts on `self.root` via `qubes-guid` `MSG_CREATE` (optionally timed right behind a synchronous `2048x2047` `icon.tint()` call to ensure ~500 `CreateNotifyEvent`s queue together before `handle_pending_events` runs).

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:236-248
    def search_for_window(self, remote_id):
        # first handle events - remove outdated IDs
        self.handle_pending_events()
        if remote_id not in self.remote2local_window_map:
            self.refresh_windows_mapping()
        # may raise KeyError
        return self.remote2local_window_map[remote_id]

  # qubes-gui-daemon/window-icon-updater/icon-receiver:261-276
        for ev in iter(self.conn.poll_for_event, None):
            ...
            elif isinstance(ev, xproto.CreateNotifyEvent):
                for remote_winid, icon_property_data in list(self.icon_cache):
                    try:
                        local_winid = self.search_for_window(remote_winid)
                        self.set_icon_for_window(local_winid, icon_property_data)
                        self.icon_cache.remove((remote_winid, icon_property_data))
                    except (KeyError, ValueError):
                        pass

  # qubes-gui-daemon/window-icon-updater/icon-receiver:323-332
    def cache_icon(self, remote_winid, icon_property_data):
        cache_dict = dict(self.icon_cache)
        if remote_winid in cache_dict:
            self.icon_cache.remove((remote_winid, cache_dict[remote_winid]))
        self.icon_cache.insert(0, (remote_winid, icon_property_data))
        self.icon_cache = self.icon_cache[:5]
  ```

  Because `handle_pending_events` and `search_for_window` recurse into each other, ~495 queued `CreateNotifyEvent`s trigger an uncaught `RecursionError` (aborting event draining or crashing an innocent VM's `handle_client()` task if entered from `search_for_window()`). Even for normal window activity across the desktop, pinning 5 nonexistent entries in the shared `self.icon_cache` both evicts legitimate VMs' cached startup icons and forces 5 synchronous `refresh_windows_mapping()` X11 scans (including re-querying all dom0 windows, which lack `_QUBES_VMNAME` and are never cached) on every single `CreateNotifyEvent`.
- **Preconditions under Qubes OS defaults:** None beyond a compromised GUI qube A able to create X11 windows and send icon updates over `qubes.WindowIconUpdater` (default policy allows `@anyvm -> dom0`).
- **Decisive observation for verification:** Have qube A send 5 icons for nonexistent window IDs, then create ~500 windows in a single burst (or while `icon-receiver` processes one large `2048x2047` icon so events queue together); observe `RecursionError` raised inside `handle_pending_events` / `search_for_window`, 5 `refresh_windows_mapping()` cycles executed per `CreateNotifyEvent` even for windows of other qubes, and pending cached icons from a benign qube B evicted before B's window maps.
- **Duplicate check:**
  - `history.tsv`: **new** (not present).
  - `/srv/lanes/qubeswave/ref/tracker/`: **new** (not mentioned in tracker docs, advisories, or patches).
- **r44 comparison:** **Still vulnerable in `r44`** (`r44/qubes-gui-daemon/window-icon-updater/icon-receiver:248-288,335-344` is identical).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.handle_pending_events` and `qubesidx.py query --tree r43 "CreateNotifyEvent search_for_window recursive handle_pending_events cache eviction"`: top non-self hits are `qubes-gui-daemon/gui-daemon/xside.c` (`process_xevent_mapnotify:2562`, `process_xevent_propertynotify:2616`, `check_window_references:3059`). Checked: `xside.c` uses a non-recursive X11 event loop and per-VM process isolation; no sibling recursive X11 handler exists in `r43`/`r44`.
- **Confidence:** `high` — mutual recursion (`272 -> 244 -> 261 -> 272`), uncaught `RecursionError` at line 275, global 5-slot cache at line 332, and absence of window count limit in `xside.c:handle_create` are directly verified in source.

---

## LEAD Q43-D-0011-05 | qubes-gui-daemon/window-icon-updater/icon-receiver:184 | Split _NET_CLIENT_LIST read raises TypeError on tuple/list mismatch and leaks uncollected XCB reply/error cookies

- **Trust boundary:** `guest (AppVM A) -> dom0 / GuiVM -> peer guest (AppVM B)` (cross-qube `handle_client` disconnect via `TypeError` and slow `libxcb` pending-reply/error memory leak in dom0/GuiVM `icon-receiver`).
- **Exact call chain:**
  1. `IconReceiver.handle_client` (`icon-receiver:369`) or `IconReceiver.handle_pending_events` (`icon-receiver:272`) -> `IconReceiver.search_for_window` (`icon-receiver:246`) -> `IconReceiver.refresh_windows_mapping` (`icon-receiver:152-234`).
  2. `refresh_windows_mapping` calls `_unpack_int32_array` (`icon-receiver:130-143`) on the first `GetProperty(_NET_CLIENT_LIST, 0, 512)` reply (`icon-receiver:174`) and again on the continuation `GetProperty` reply when `bytes_after > 0` (`icon-receiver:184`).
  3. On lines `194-222` and `145-150`, `refresh_windows_mapping` and `watch_window` issue `GetProperty` and `ChangeWindowAttributesChecked` cookies that are abandoned without `.reply()`, `.check()`, or `.discard_reply()` on `WindowError` or duplicate window entries.
- **Attacker control, vulnerable code, and failure mechanism:**
  An untrusted GUI qube controls the number of mapped windows in `_NET_CLIENT_LIST` (via `xside.c:handle_create`, which has no cap on window count) and controls window destruction timing.

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:138-143
        if data.value_len == 0:
            return []
        if data.format == X_FORMAT_32:
            return struct.unpack("I" * data.value_len, data.value.buf())
        else:
            raise TypeError("Expected format 32")

  # qubes-gui-daemon/window-icon-updater/icon-receiver:173-184
        client_list_reply = cookie.reply()
        client_list = self._unpack_int32_array(client_list_reply)
        if client_list_reply.bytes_after:
            cookie = self.conn.core.GetProperty(
                False,  # do not delete property
                self.root,  # window
                self.atom_net_client_list,  # property
                xproto.Atom.WINDOW,  # type
                client_list_reply.value_len,  # offset
                client_list_reply.bytes_after)  # length
            client_list_reply = cookie.reply()
            client_list += self._unpack_int32_array(client_list_reply)

  # qubes-gui-daemon/window-icon-updater/icon-receiver:199-222
            name_queries[w] = self.conn.core.GetProperty(...)
            remote_id_queries[w] = self.conn.core.GetProperty(...)

        # ... then retrieve results
        for w in name_queries.keys():
            try:
                vmname = name_queries[w].reply()
                remote_id_reply = remote_id_queries[w].reply()
            except xproto.WindowError:
                continue
  ```

  Three distinct resource/exception defects occur here:
  1. **Tuple + list `TypeError`:** When >512 windows exist in `_NET_CLIENT_LIST`, the first `_unpack_int32_array()` returns a `tuple` of 512 ints and `bytes_after > 0`. If the attacker closes >= 1 window before the second `GetProperty` so `_NET_CLIENT_LIST` has <= 512 entries, the second `GetProperty` at `offset=512` returns `value_len == 0`, `_unpack_int32_array()` returns a `list` (`[]`), and `client_list += []` raises `TypeError: can only concatenate tuple (not "list") to tuple`. Neither `handle_pending_events` (`except (KeyError, ValueError):`) nor `handle_client` catches `TypeError`, so any victim qube whose `search_for_window()` triggers `refresh_windows_mapping()` has its `qubes.WindowIconUpdater` connection killed.
  2. **Leaked `remote_id_queries[w]` cookie on `WindowError`:** If window `w` is destroyed before `name_queries[w].reply()`, the `except xproto.WindowError: continue` skips `remote_id_queries[w].reply()`. Because `xcffib.Cookie` (`xcffib/__init__.py:323-349`) defines no `__del__` calling `xcb_discard_reply()`, the second `GetProperty` reply/error remains buffered inside `libxcb`'s internal pending-reply queue indefinitely.
  3. **Leaked cookies on duplicate `w` and uncollected `watch_window()`:** If `_NET_CLIENT_LIST` shifts between the split reads so `w` appears twice in `client_list`, `name_queries[w]` and `remote_id_queries[w]` overwrite the earlier cookies without discarding them; similarly `watch_window()` (`icon-receiver:146`) never calls `.check()` or `.discard_reply()` on its checked `VoidCookie`, leaking `BadWindow` error nodes inside `libxcb` whenever a window dies before `watch_window` runs.
- **Preconditions under Qubes OS defaults:** For the `TypeError`, an untrusted GUI qube maps > 512 windows (allowed by `xside.c:handle_create`) and destroys windows across the 512-window boundary while `refresh_windows_mapping()` runs (narrow per-iteration race, repeatable in a loop). For the `libxcb` cookie leaks, no 512-window precondition is required — rapidly creating and destroying a single window while triggering `refresh_windows_mapping()` leaks cookies continuously. Assumption not yet verified at runtime: exact RSS growth rate per leaked `xcb_generic_error_t`/reply node in Fedora 41 `libxcb` 1.17.
- **Decisive observation for verification:** (1) With 513 mapped windows, trigger `refresh_windows_mapping()` while closing a window so the second `GetProperty` returns `value_len == 0` and observe `TypeError: can only concatenate tuple (not "list") to tuple` propagating out of `refresh_windows_mapping()`. (2) Repeatedly create/destroy a window while triggering `refresh_windows_mapping()` so `name_queries[w].reply()` raises `WindowError`, and observe monotonic heap growth in `icon-receiver` from uncollected `libxcb` reply/error entries.
- **Duplicate check:**
  - `history.tsv`: **new** (not present).
  - `/srv/lanes/qubeswave/ref/tracker/`: **new** (not mentioned in tracker).
- **r44 comparison:** **Still vulnerable in `r44`** (`r44/qubes-gui-daemon/window-icon-updater/icon-receiver:136-156,164-246` is identical).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.refresh_windows_mapping` and `qubesidx.py query --tree r43 "GetProperty bytes_after unpack tuple list TypeError cookie reply leak"`: top hits outside `icon-receiver` are `qubes-core-admin/qubes/device_protocol.py:79-144` (`DeviceSerializer.unpack_properties`) and `qubes-core-admin/qubes/api/__init__.py:296-338`; neither uses XCB `GetProperty` cookies or split list/tuple unpacking. Note that the guest-side `icon-sender` (in `qubes-gui-agent-linux`, outside `r43`) uses `icon_data = icon.value.buf()` followed by `icon_data += icon_cont.value.buf()` (both `bytes`/`memoryview`, not tuple+list).
- **Confidence:** `medium` — the `TypeError` and uncollected-cookie bugs are 100% certain by source inspection (`_unpack_int32_array` + `xcffib.Cookie`), while practical security impact is rated medium because the `TypeError` requires mapping > 512 windows plus winning a timing window and the `libxcb` cookie leak is slow per iteration.

---

## LEAD Q43-D-0011-06 | qubes-gui-daemon/window-icon-updater/icon-receiver:122 | Unthrottled reconnects and max-size icon streams block the single asyncio event loop via synchronous qubesd refresh_cache, numpy tinting, and unthrottled logging

- **Trust boundary:** `guest (any AppVM/DispVM/TemplateVM) -> dom0 / GuiVM` (cross-boundary CPU, `qubesd` IPC, event-loop starvation, and log-flooding DoS; persists even after `r44`'s `MAX_CONNECTIONS_PER_DOMAIN = 2` fix).
- **Exact call chain:**
  1. Untrusted qube connects to `qubes.WindowIconUpdater` (allowed by default via `qubes-gui-daemon/common/90-default-gui-daemon.policy:14`) -> `IconReceiver.handle_client` (`icon-receiver:341-377`).
  2. On every connection, `handle_client` (`icon-receiver:355`) calls `IconReceiver.get_color(domain)` (`icon-receiver:120-128`), which executes `self.app.domains.refresh_cache(force=True)` (`admin.vm.List`) and `vm.label.color` (`admin.vm.property.Get+label`) **synchronously** on the asyncio event loop, then emits `log.info('connected: %s', domain)` and `log.info('disconnected: %s', domain)` (`icon-receiver:357,374`) to stderr (`~/.xsession-errors`).
  3. On an open connection, `handle_client` (`icon-receiver:366-367`) loops calling `IconReceiver.retrieve_icon_for_window` (`icon-receiver:291-310`), which executes CPU- and memory-heavy `icon.tint(color)` (`qubesimgconverter/__init__.py:96-158`, allocating ~10 intermediate `uint32` numpy arrays totaling ~160-200 MiB transiently for a `2048x2047` icon) and `_convert_rgba_to_argb()` **synchronously** on the single asyncio event loop before pushing the 16.77 MiB `_NET_WM_ICON` property to Xorg.
- **Attacker control, vulnerable code, and failure mechanism:**
  An untrusted qube controls both the connection open/close frequency (which stays at 1 concurrent connection at a time, bypassing `r44`'s `MAX_CONNECTIONS_PER_DOMAIN = 2` and `self.refused` log-dedup guard!) and the continuous stream of `2048x2047` icons on a single open connection.

  ```python
  # qubes-gui-daemon/window-icon-updater/icon-receiver:120-128
    def get_color(self, domain):
        # Load the VM properties - we need this only to get VM color
        self.app.domains.refresh_cache(force=True)
        try:
            vm = self.app.domains[domain]
        except KeyError:
            raise QubesException("VM '{}' doesn't exist in qubes.xml".format(
                domain))
        return vm.label.color

  # qubes-gui-daemon/window-icon-updater/icon-receiver:354-374
            domain = header_parts[1]
            color = self.get_color(domain)

            log.info('connected: %s', domain)

            while True:
                ...
                icon_property_data = await self.retrieve_icon_for_window(
                    reader, color)
                ...
            log.info('disconnected: %s', domain)
  ```

  1. **Reconnect-loop amplification (`qubesd` + event loop + log flood):** Because `get_color()` unconditionally calls `self.app.domains.refresh_cache(force=True)` synchronously on every connection with no caching/TTL or per-domain rate limit, a compromised qube opening and immediately closing `qubes.WindowIconUpdater` in a loop forces dom0's `icon-receiver` to synchronously block its event loop on full `qubesd` domain-list queries (or Admin API qrexec calls in a GuiVM setup!) and continuously append `connected`/`disconnected` log entries to stderr (which under Xorg/Xfce session autostart typically lands in `~/.xsession-errors` with no rotation). Even in `r44`, `MAX_CONNECTIONS_PER_DOMAIN = 2` and `self.refused` only throttle *simultaneous* open connections; sequential connect-and-EOF cycles are never refused.
  2. **Single-connection CPU/RAM/Xorg starvation:** Even with a single connection and even if `2048x2048` is rejected (Lead 01), streaming back-to-back `2048x2047` icons (`16.77 MiB` each) runs `icon.tint(color)` and `_convert_rgba_to_argb()` synchronously on the event loop (~200 MiB transient numpy allocation per frame) and continuously writes 16.77 MiB `_NET_WM_ICON` properties into Xorg/xfwm4/libwnck/xfce4-panel without rate limiting or a sensible icon dimension ceiling (legitimate `icon-sender` caps icons at `1024`, and typical icons are `32`-`256` px).
- **Preconditions under Qubes OS defaults:** None beyond a compromised qube allowed to invoke `qubes.WindowIconUpdater` (`90-default-gui-daemon.policy:14`). Assumptions not yet verified at runtime: maximum per-second qrexec connection rate attainable by one qube with `wait-for-session=1` in dom0, and exact `~/.xsession-errors` size limit / log destination on Fedora 41 dom0.
- **Decisive observation for verification:** (1) From one qube, repeatedly connect to `qubes.WindowIconUpdater` and immediately close stdin (1 connection at a time); measure `qubesd` `admin.vm.List` call rate, `icon-receiver` event-loop latency for a second benign qube, and stderr log growth (verifying `r44`'s `MAX_CONNECTIONS_PER_DOMAIN = 2` does not throttle it). (2) Over one persistent connection, stream consecutive `2048x2047` icons and measure `icon-receiver` peak RSS, dom0 CPU, and Xorg/xfwm4 responsiveness.
- **Duplicate check:**
  - `history.tsv`: **new** (not present).
  - `/srv/lanes/qubeswave/ref/tracker/`: **new** (tracker `U5-03` / `qubes-issues#11202` addressed only *concurrent* connection memory exhaustion, not sequential `refresh_cache(force=True)` reconnect amplification or synchronous `2048x2047` tinting/logging).
- **r44 comparison:** **Still vulnerable in `r44`** (`r44/qubes-gui-daemon/window-icon-updater/icon-receiver:132-140,303-322,374-396` still calls synchronous `refresh_cache(force=True)`, logs `connected`/`disconnected` on every accepted connection, and tints `2048x2047` synchronously on the event loop).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.get_color` and `qubesidx.py query --tree r43 "domains.refresh_cache force True synchronous qubesd blocking asyncio event loop"`: checked hits (`qubes-core-admin/qubes/api/admin.py:876`, `qubes-core-admin/qubes/tools/qmemmand.py:82`, `qubes-core-admin/qubes/storage/lvm.py:1024`). Those run inside `qubesd`/`qmemmand` on trusted dom0 admin/XenStore events rather than on every unprivileged `@anyvm` qrexec connection; no sibling pattern in `r43`/`r44` lets an untrusted qube synchronously invoke `qubesadmin` `domains.refresh_cache(force=True)` per connection.
- **Confidence:** `medium` — the synchronous `refresh_cache(force=True)`, unbounded `INFO` logging on sequential reconnects, and synchronous `2048x2047` numpy tinting are verified in source, while real-world severity depends on qrexec spawn overhead and dom0 stderr/xsession-errors handling.
