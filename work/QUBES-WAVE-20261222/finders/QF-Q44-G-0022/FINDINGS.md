# Findings - Q44-G-0022

Chunk: `Q44-G-0022` | Tree: `r44` | Target: `qubes-gui-daemon/window-icon-updater/icon-receiver:1-449`

---

## LEAD Q44-G-0022-01 | qubes-gui-daemon/window-icon-updater/icon-receiver:307 | 2048x2048 icon exceeds X11 BIG-REQUESTS limit and permanently terminates icon-receiver for all qubes

- **Trust boundary & call chain:** `guest -> GuiVM/dom0`. Any qube is allowed to call `qubes.WindowIconUpdater` on `dom0` without confirmation by default (`qubes-gui-daemon/common/90-default-gui-daemon.policy:14`: `qubes.WindowIconUpdater * @anyvm dom0 allow`), which connects through `/etc/qubes-rpc/qubes.WindowIconUpdater -> /var/run/qubes/icon-receiver.sock` to `IconReceiver.handle_clients` (`icon-receiver:346-351`) -> `IconReceiver.handle_client` (`icon-receiver:353-404`) -> `IconReceiver.retrieve_icon_for_window` (`icon-receiver:303-322`) -> `qubesimgconverter.Image.get_from_stream_async` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:225-271`) -> `IconReceiver.set_icon_for_window` (`icon-receiver:324-333`) -> `main.handle_exception` (`icon-receiver:432-436`).
- **Attacker control, vulnerable code, and failure:** The untrusted guest controls the icon dimensions (up to `ICON_MAXSIZE = 2048` in `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:44`) and pixel bytes sent on the `qubes.WindowIconUpdater` stream, and owns at least one local X11 proxy window created via `qubes-guid`.

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:303-333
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
        ...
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
# qubes-gui-daemon/window-icon-updater/icon-receiver:432-436
    def handle_exception(loop, context):
        e = context.get('exception')
        if isinstance(e, xcb.ConnectionException):
            logging.error("Connection error: %s", e)
            sys.exit(1)
```

  A `2048x2048` icon passes `get_from_stream_async` and produces `8 + 2048 * 2048 * 4 = 16,777,224` bytes (`4,194,306` 32-bit CARDINAL units). Wrapping this in a single `ChangeProperty` request adds 6 header units (24 bytes) plus 1 `BIG-REQUESTS` extended length unit (4 bytes), totaling `4,194,313` 32-bit units (`16,777,252` bytes), which exceeds Xorg's `MAX_BIG_REQUEST_SIZE` of `4,194,303` 32-bit units (`16,777,212` bytes). `libxcb` immediately shuts down the shared X11 connection with `XCB_CONN_CLOSED_REQ_LEN_EXCEED` (5), `xcffib`'s `@ensure_connected` wrapper raises `xcffib.ConnectionException`, and `main.handle_exception` terminates `icon-receiver` with `sys.exit(1)`. Because `icon-receiver` is started once per login via `/etc/xdg/autostart/qubes-icon-receiver.desktop` rather than a restarting service, `/var/run/qubes/icon-receiver.sock` remains dead (`ECONNREFUSED`) and window-icon updates break permanently for every qube in the session (and every other qube's `icon-sender` gives up permanently after 5 failed reconnect attempts). On X servers without `BIG-REQUESTS` (65,535-unit limit), icons as small as `256x256` trigger the same crash.
- **Preconditions & unverified assumptions:** Default Qubes OS configuration with Xorg in dom0 or GuiVM; the attacking qube needs at least one mapped/discoverable proxy window in dom0 (standard for any GUI qube) so `search_for_window` succeeds and reaches `set_icon_for_window`. No user interaction is required.
- **Decisive verification observation:** Run `icon-receiver` against a real Xorg/Xvfb server (reporting `get_maximum_request_length() == 4194303`), have one test qube with an existing proxy window send a `2048x2047` icon (succeeds and updates `_NET_WM_ICON`) followed by a `2048x2048` icon, and observe `icon-receiver` log `Connection error: Connection closed, exceeding request length that server accepts.` and exit with status 1 while subsequent connections from a second qube fail with `ECONNREFUSED`.
- **Duplicate check:** **Already reported in tracker (still unfixed upstream in `r44` and `r43`).** Documented in `/srv/lanes/qubeswave/ref/tracker/audit/phase1/gui-daemon.md:56-67` (F4), `/srv/lanes/qubeswave/ref/tracker/patches/qubes-gui-daemon.patch:2039` (patch 11/15), and `/srv/lanes/qubeswave/ref/tracker/work/ENTRY-QREXEC-20261217/FINDINGS.md:28-30` (N3). Not listed in `/srv/lanes/qubeswave/history.tsv` as a QSB.
- **Other tree (`r43`):** **Yes, vulnerable.** `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/window-icon-updater/icon-receiver:291-321` (`retrieve_icon_for_window`, `set_icon_for_window`) and `:405-409` (`main.handle_exception`) contain identical code.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.retrieve_icon_for_window` and `IconReceiver.set_icon_for_window`: checked `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py` (`Image.get_from_stream_async:225-271`, `Image.get_xdg_icon_from_vm:290-297`, which writes PNGs to disk rather than X11 `ChangeProperty`) and `qubes-core-admin/qubes/vm/adminvm.py:AdminVM.icon`.
  - `qubesidx.py query "X11 ChangeProperty maximum request length ICON_MAXSIZE _NET_WM_ICON"`: checked `qubes-gui-daemon/gui-daemon/xside.c:too_big_window_error:4055-4062` (enforces explicit window dimension limits), `xside.c:handle_wmhints:3548-3622`, `qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:2-57` (uses `ICON_MAXSIZE=512` for xdg icons), and `qubes-core-agent-linux/qubes-rpc/xdg-icon:6-21`. No other caller in `r44` pushes `ICON_MAXSIZE`-sized data into a single X11 `ChangeProperty` request.
- **Confidence:** `high` — arithmetic and libxcb/xcffib shutdown semantics are exact (`4,194,313 > 4,194,303`), verified directly against `icon-receiver`, `qubesimgconverter`, and `xcffib/__init__.py:193-195, 561-574, 697-699`, and corroborated by prior phase-1 evidence.

---

## LEAD Q44-G-0022-02 | qubes-gui-daemon/window-icon-updater/icon-receiver:274 | Uncaught xcb.XError in handle_pending_events from unchecked ChangeProperty and stale watch_window lets a qube disconnect other qubes' icon-sender sessions and stall event draining

- **Trust boundary & call chain:** `guest -> GuiVM/dom0` (cross-qube availability impact on unrelated qubes' `icon-sender` sessions and shared X11 event loop). Reached via default policy `qubes.WindowIconUpdater * @anyvm dom0 allow` (`qubes-gui-daemon/common/90-default-gui-daemon.policy:14`):
  1. Injection path: `IconReceiver.handle_client` (`icon-receiver:387-388`) -> `IconReceiver.search_for_window` (`icon-receiver:248-260`) -> `IconReceiver.refresh_windows_mapping` (`icon-receiver:164-246`) -> `IconReceiver.watch_window` (`icon-receiver:157-162`) and `IconReceiver.set_icon_for_window` (`icon-receiver:324-333`).
  2. Victim impact path: asyncio fd reader (`icon-receiver:263-264`) OR another qube's `IconReceiver.handle_client` (`icon-receiver:387`) -> `IconReceiver.search_for_window` (`icon-receiver:255`) -> `IconReceiver.handle_pending_events` (`icon-receiver:266-288`) -> `self.conn.poll_for_event()` (`xcffib/__init__.py:608-615, 644-649, 683-687`).
- **Attacker control, vulnerable code, and failure:** An untrusted GUI qube controls both the creation/destruction of its own proxy windows (via `qubes-guid` `MSG_CREATE`/`MSG_DESTROY`) and the timing/burst rate of icon frames on its `qubes.WindowIconUpdater` stream.

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:157-162
    def watch_window(self, w):
        self.conn.core.ChangeWindowAttributesChecked(
            w,
            xproto.CW.EventMask,
            [xproto.EventMask.StructureNotify]
        )
```

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:266-288
    def handle_pending_events(self):
        for ev in iter(self.conn.poll_for_event, None):
            if isinstance(ev, xproto.DestroyNotifyEvent):
                try:
                    remote_id = self.local2remote_window_map.pop(ev.window, None)
                    if remote_id is not None:
                        self.remote2local_window_map.pop(remote_id)
                except KeyError:
                    pass
            elif isinstance(ev, xproto.CreateNotifyEvent):
                ...
```

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:324-333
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
# qubes-gui-daemon/window-icon-updater/icon-receiver:386-391
                try:
                    local_winid = self.search_for_window(remote_winid)
                    self.set_icon_for_window(local_winid, icon_property_data)
                except KeyError:
                    self.cache_icon(remote_winid, icon_property_data)
```

  Three defects combine across the shared X11 connection:
  1. `set_icon_for_window` calls `self.conn.core.ChangeProperty` with default `is_checked=False` (`xcffib/xproto.py:2708`). In XCB, errors from unchecked void requests (such as `BadWindow` when `window` has been destroyed) are delivered directly into the connection's **event queue** (`response_type == 0`).
  2. An attacker qube can generate bursts of `BadWindow` error packets either transiently (buffering multiple tiny `1x1` icon frames on its Unix socket while sending `MSG_DESTROY` to `qubes-guid`, since `StreamReader` serves already-buffered frames without yielding until Xorg's `DestroyNotifyEvent` arrives) or **persistently** via `watch_window(w)` (`icon-receiver:157-162`, called at `:245`): `watch_window` calls `ChangeWindowAttributesChecked` and discards the `VoidCookie` without `.check()` or `discard_reply()` (also leaking the libxcb reply entry because `xcffib.Cookie` has no `__del__`). If a reparented window `w` (e.g., framed by `xfwm4`) is destroyed between `GetProperty(w)` (`:207-220`) and `watch_window(w)` (`:245`), `StructureNotify` registration fails silently, root `SubstructureNotify` does not report destruction of reparented windows, and `(attacker, remote_winid) -> w` remains permanently stale in `remote2local_window_map`. Every subsequent `1x1` icon sent for `remote_winid` then deterministically produces a `BadWindow` error in the shared XCB event queue.
  3. `handle_pending_events()` (`:274`) iterates `self.conn.poll_for_event` with no `try/except xcb.XError`. In `xcffib`, `poll_for_event()` -> `hoist_event()` -> `_process_error()` (`xcffib/__init__.py:608-615, 644-649, 683-687`) raises `xproto.WindowError` whenever it pops an error packet (`response_type == 0`). On the first `BadWindow` in a burst, the `add_reader` callback drains all pending bytes from the kernel X11 socket into libxcb's userspace queue, pops the first `BadWindow`, and immediately aborts with `xproto.WindowError`, leaving all remaining `BadWindow` errors and legitimate `CreateNotify`/`DestroyNotify` events stranded in libxcb's userspace queue (while the socket fd is empty, so `add_reader` does not re-fire). The next time **any unrelated victim qube** sends an icon update, its `handle_client()` calls `search_for_window()` -> `handle_pending_events()` -> `poll_for_event()`, which pops the attacker's queued `BadWindow` and raises `xproto.WindowError`. Because `handle_client` catches only `KeyError` (`:389`) and `main.handle_exception` silently ignores non-`ConnectionException` exceptions (`:432-436`), the victim qube's `handle_client` task silently terminates and closes its socket. In the victim qube, `icon-sender` (`qubes-gui-agent-linux` `IconSender.run`, `restart_tries = 5`, `fail_threshold_seconds = 5`) permanently exits (`giving up after 5 tries`) after 5 consecutive fast disconnects, disabling window-icon updates for victim qubes using only 1x1 icons even if Lead 1 (`2048x2048`) is patched.
- **Preconditions & unverified assumptions:** Default Qubes OS setup; attacker qube can create and destroy at least one GUI window and connect to `qubes.WindowIconUpdater`. Exact `xcffib` 1.11.x behavior on Fedora 41/44 is assumed to match the upstream `xcffib` API verified in local `/usr/lib/python3/dist-packages/xcffib/__init__.py` and `xproto.py` (`ChangeProperty` default `is_checked=False`, `poll_for_event` hoisting `response_type == 0` into `XError`, `Cookie` having no `__del__` `discard_reply`).
- **Decisive verification observation:** Run `icon-receiver` with two test qube clients (`attacker` and `victim`) against Xorg/Xvfb. Have `attacker` map a window `W`, record `(attacker, W)` in `icon-receiver`, destroy `W` while sending a burst of `1x1` icon frames for `W` so multiple `BadWindow` replies arrive in `icon-receiver`'s XCB event queue. Then have `victim` send a valid `1x1` icon update for its own live window and observe `victim`'s `qubes.WindowIconUpdater` connection unexpectedly closing (EOF / `xproto.WindowError` inside `victim`'s `handle_client` task) and queued `DestroyNotify`/`CreateNotify` events remaining unconsumed until further X11 traffic; repeating across 5 reconnects causes `victim`'s `icon-sender` to exit permanently.
- **Duplicate check:** **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`WindowError`, `poll_for_event`, `watch_window`, `ChangeWindowAttributesChecked`, `ChangeProperty` unchecked). Upstream PR `QubesOS/qubes-gui-daemon#192` does not wrap `poll_for_event()` in `xcb.XError` or switch `ChangeProperty` to checked error handling.
- **Other tree (`r43`):** **Yes, vulnerable.** `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/window-icon-updater/icon-receiver:145-150` (`watch_window`), `:226-234` (`refresh_windows_mapping`), `:254-276` (`handle_pending_events`), `:312-321` (`set_icon_for_window`), and `:365-370` (`handle_client`) have identical logic.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.handle_pending_events` and `IconReceiver.set_icon_for_window`: all top hits are internal to `icon-receiver` plus `qubes-core-admin/qubes/vm/qubesvm.py:on_property_set_label` (not X11).
  - `qubesidx.py query "xcffib poll_for_event WindowError XError ChangeProperty unchecked"`: checked `qubes-gui-daemon/gui-daemon/xside.c:qubes_xcb_handler:230-248` and `x11_error_handler:250-279` (explicitly installs an X11 error handler ignoring `BadWindow` on `DestroyWindow`/`UnmapWindow`/`ConfigureWindow`/`GetProperty`!), `qubes-gui-daemon/include/util.h:check_xcb_void:10-18`, and `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:FocusStealingHelper._window_state_event:324-336` (GTK, not raw xcffib). Notably, `icon-sender` in `qubes-gui-agent-linux` also calls `poll_for_event()` without catching `XError`, though `icon-sender` runs inside the untrusted guest rather than dom0.
- **Confidence:** `high` — every step of the mechanism is directly verified in `icon-receiver`, `xcffib/__init__.py`, `xcffib/xproto.py`, `xside.c`, and shipped `icon-sender`.

---

## LEAD Q44-G-0022-03 | qubes-gui-daemon/window-icon-updater/icon-receiver:281 | Unbounded mutual recursion (handle_pending_events <-> search_for_window) and shared 5-slot icon_cache enable RecursionError, cross-qube cache eviction, and 5x X11 query amplification

- **Trust boundary & call chain:** `guest -> GuiVM/dom0`. Any qube (even a headless qube with no GUI windows) can populate `self.icon_cache` via `qubes.WindowIconUpdater` (`qubes-gui-daemon/common/90-default-gui-daemon.policy:14`) -> `IconReceiver.handle_client` (`icon-receiver:386-391`) -> `IconReceiver.cache_icon` (`icon-receiver:335-344`). Any GUI qube (or normal desktop activity) then triggers `CreateNotifyEvent` on root -> `IconReceiver.handle_pending_events` (`icon-receiver:266-288`) -> `IconReceiver.search_for_window` (`icon-receiver:248-260`) -> `IconReceiver.handle_pending_events` (`icon-receiver:255`, mutual recursion) and `IconReceiver.refresh_windows_mapping` (`icon-receiver:257`).
- **Attacker control, vulnerable code, and failure:** An untrusted qube controls arbitrary unmatched `(domain, int(untrusted_w))` entries inserted into the global 5-slot `self.icon_cache`, controls synchronous CPU pauses in `icon-receiver`'s single-threaded event loop via `2047x2047` `icon.tint()` calls (`:310`), and (if GUI-enabled) controls `CreateNotifyEvent` bursts on dom0's root window via `qubes-guid` `handle_create` (`gui-daemon/xside.c:3249-3300`, which enforces no per-VM window count limit).

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:248-260
    def search_for_window(self, remote_id):
        # first handle events - remove outdated IDs
        self.handle_pending_events()
        if remote_id not in self.remote2local_window_map:
            self.refresh_windows_mapping()
        # may raise KeyError
        return self.remote2local_window_map[remote_id]
```

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:266-288
    def handle_pending_events(self):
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
```

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:335-344
    def cache_icon(self, remote_winid, icon_property_data):
        cache_dict = dict(self.icon_cache)
        if remote_winid in cache_dict:
            self.icon_cache.remove((remote_winid, cache_dict[remote_winid]))
        self.icon_cache.insert(0, (remote_winid, icon_property_data))
        self.icon_cache = self.icon_cache[:5]
```

  Three coupled flaws occur:
  1. **Mutual recursion (`RecursionError`):** When `self.icon_cache` holds at least 1 unmatched entry, each `CreateNotifyEvent` popped by `handle_pending_events()` calls `search_for_window()`, which unconditionally calls `handle_pending_events()` recursively. Because `poll_for_event()` pulls the next `CreateNotifyEvent` from the queue, a burst of ~495 queued `CreateNotifyEvent`s (e.g., created while `icon-receiver` is blocked in synchronous `icon.tint()` or `get_color()`) exhausts Python's default recursion limit (1000 frames, 2 frames per event) and raises `RecursionError`. `RecursionError` is not caught by `except (KeyError, ValueError):` (`:287`) or `except KeyError:` (`:389`), aborting event draining mid-batch (stranding remaining events in libxcb's userspace queue) and terminating any victim `handle_client()` task that called `search_for_window()`.
  2. **Global cross-qube eviction & persistence after disconnect:** `self.icon_cache` is a single 5-entry list shared across all qubes, and `handle_client`'s `finally:` block (`:397-404`) never removes entries belonging to a disconnected domain. Any single qube (even headless) can fill all 5 slots with non-existent window IDs, evicting legitimate early icons for all other qubes and pinning up to `5 * 16 MiB = 80 MiB` in dom0 RAM indefinitely.
  3. **5x synchronous X11 query amplification:** While those 5 permanently unmatched entries occupy `self.icon_cache`, every `CreateNotifyEvent` on dom0's root window executes 5 sequential `refresh_windows_mapping()` calls (each synchronously fetching `_NET_CLIENT_LIST` and issuing 2 `GetProperty` round-trips for every unmapped/dom0 window not in `local2remote_window_map`).
- **Preconditions & unverified assumptions:** Default Qubes OS configuration. Cache eviction, 80 MiB pinning, and 5x `refresh_windows_mapping()` amplification require only a `qubes.WindowIconUpdater` connection (any qube, no GUI needed). Hitting `RecursionError` requires queuing ~495 `CreateNotifyEvent`s inside `icon-receiver`'s XCB receive buffer before `poll_for_event()` drains them, which depends on the timing overlap between a synchronous `icon-receiver` stall (`icon.tint()` / `get_color()`) and `qubes-guid`/Xorg window creation throughput (not yet measured on live dom0).
- **Decisive verification observation:** Populate `self.icon_cache` with 5 non-existent `(attacker, id)` entries, close the attacker's `qubes.WindowIconUpdater` connection, verify all 5 entries remain in `self.icon_cache` and evict a victim qube's cached icon, and verify that (a) a single `CreateNotifyEvent` triggers 5 full `refresh_windows_mapping()` cycles, and (b) queuing >=500 `CreateNotifyEvent`s on the X11 connection before calling `handle_pending_events()` (or `search_for_window()` from a victim client) raises `RecursionError` and terminates the victim client connection.
- **Duplicate check:** **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. Open upstream PR `QubesOS/qubes-gui-daemon#192` keeps the global 5-entry cache and adds more retry triggers without fixing the mutual recursion or per-domain isolation.
- **Other tree (`r43`):** **Yes, vulnerable.** `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/window-icon-updater/icon-receiver:236-276` (`search_for_window`, `handle_pending_events`) and `:323-332` (`cache_icon`) are identical.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.handle_pending_events` and `IconReceiver.handle_client`: checked `qubes-core-qrexec/qrexec/server.py:SocketService._client_connected:54-77` (stateless per-request JSON handler; no shared event recursion or global cache).
  - `qubesidx.py query "CreateNotifyEvent search_for_window handle_pending_events recursion icon_cache"`: checked `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_propertynotify:2870-2939`, `process_xevent_mapnotify:2816-2853`, and `check_nonmanaged_window:814-824` (iterative event dispatch, no re-entrant `poll_for_event` recursion). No cross-repo sibling found.
- **Confidence:** `medium` — the mutual recursion, global cross-qube eviction, and 5x X11 scan amplification are 100% certain in source, while reaching ~495 simultaneously queued `CreateNotifyEvent`s on a real dom0 Xorg server depends on live scheduling/throughput not tested in this source-only pass.

---

## LEAD Q44-G-0022-04 | qubes-gui-daemon/window-icon-updater/icon-receiver:195 | Tuple-plus-list TypeError in refresh_windows_mapping when _NET_CLIENT_LIST shrinks across 512 windows, plus libxcb cookie leak on WindowError

- **Trust boundary & call chain:** `guest -> GuiVM/dom0`. Reached via any qube's `qubes.WindowIconUpdater` icon update or `CreateNotifyEvent`: `IconReceiver.handle_client` (`icon-receiver:387`) or `IconReceiver.handle_pending_events` (`icon-receiver:284`) -> `IconReceiver.search_for_window` (`icon-receiver:257`) -> `IconReceiver.refresh_windows_mapping` (`icon-receiver:164-246`) -> `IconReceiver._unpack_int32_array` (`icon-receiver:142-155`).
- **Attacker control, vulnerable code, and failure:** An untrusted GUI qube can create >512 mapped windows via `qubes-guid` (`gui-daemon/xside.c:handle_create:3249-3300` has no per-VM window count limit) and rapidly close windows concurrently with `refresh_windows_mapping()`.

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:142-155
    @staticmethod
    def _unpack_int32_array(data):
        if data.value_len == 0:
            return []
        if data.format == X_FORMAT_32:
            return struct.unpack("I" * data.value_len, data.value.buf())
        else:
            raise TypeError("Expected format 32")
```

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:176-196
        cookie = self.conn.core.GetProperty(
            False,  # do not delete property
            self.root,  # window
            self.atom_net_client_list,  # property
            xproto.Atom.WINDOW,  # type
            0,  # offset
            INITIAL_CLIENT_LIST_RETRIEVAL_COUNT)  # length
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
```

```python
# qubes-gui-daemon/window-icon-updater/icon-receiver:224-229
        for w in name_queries.keys():
            try:
                vmname = name_queries[w].reply()
                remote_id_reply = remote_id_queries[w].reply()
            except xproto.WindowError:
                continue
```

  1. `_unpack_int32_array` returns a `tuple` (from `struct.unpack`) when `data.value_len > 0`, but returns a `list` (`[]`) when `data.value_len == 0`. When `_NET_CLIENT_LIST` initially has `> 512` windows (`INITIAL_CLIENT_LIST_RETRIEVAL_COUNT`), the first call sets `client_list` to a 512-element `tuple` and `bytes_after > 0`. If windows close between the two `GetProperty` requests so the property now has `<= 512` entries, the second `GetProperty` at offset `512` returns `value_len == 0`, `_unpack_int32_array` returns `[]`, and line 195 executes `tuple += list`, raising `TypeError: can only concatenate tuple (not "list") to tuple`. This `TypeError` is uncaught in `search_for_window()`, `handle_pending_events()` (which catches only `(KeyError, ValueError)`), and `handle_client()` (which catches only `KeyError`), aborting event draining or disconnecting whichever qube's `handle_client` triggered the refresh.
  2. Separately, in lines 224-229, if `name_queries[w].reply()` raises `xproto.WindowError` because window `w` was destroyed in flight, `continue` skips `remote_id_queries[w].reply()` without calling `remote_id_queries[w].discard_reply()`. Because `xcffib.Cookie` (`xcffib/__init__.py:323-343`) has no `__del__` finalizer, each skipped `GetProperty` reply/error remains allocated in libxcb's internal `c->in.replies` map indefinitely (slow cross-boundary heap leak in dom0 `icon-receiver` if an attacker continuously creates/destroys windows during mapping refreshes).
- **Preconditions & unverified assumptions:** Default Qubes OS setup; the `TypeError` requires >512 mapped windows in `_NET_CLIENT_LIST` and a TOCTOU shrink to <=512 entries between the two sequential `GetProperty` round-trips. The cookie leak occurs whenever a window in `_NET_CLIENT_LIST` is destroyed before `name_queries[w].reply()` completes.
- **Decisive verification observation:** With a mock/real X11 connection returning `value_len = 512, bytes_after = 4` on the first `_NET_CLIENT_LIST` `GetProperty` and `value_len = 0` on the continuation `GetProperty`, call `refresh_windows_mapping()` and observe `TypeError: can only concatenate tuple (not "list") to tuple` at line 195. For the cookie leak, trigger `xproto.WindowError` on `name_queries[w].reply()` and verify `remote_id_queries[w]` is neither waited on nor discarded via `xcb_discard_reply`.
- **Duplicate check:** **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Other tree (`r43`):** **Yes, vulnerable.** `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/window-icon-updater/icon-receiver:131-143` (`_unpack_int32_array`) and `:164-184, 217-222` (`refresh_windows_mapping`) are identical.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver._unpack_int32_array` and `IconReceiver.refresh_windows_mapping`: checked `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py` (`hex_to_int`, `get_from_stream`, `get_from_stream_async`) and `qubes-core-agent-linux/qubesagent/vmexec.py:decode_part.convert`. None concatenate mixed `tuple`/`list` returns from `struct.unpack`.
  - `qubesidx.py query "GetProperty bytes_after unpack tuple list concatenate WindowError cookie"`: checked `qubes-gui-daemon/include/util.h:check_xcb_void:10-18` (C helper checking `cookie.sequence`), `qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.unpack_properties:79-144`, and `qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.eof_received:426-457`. Note that `icon-sender` (`qubes-gui-agent-linux`) uses `bytes` concatenation (`icon_data += icon_cont.value.buf()`) before `struct.unpack`, avoiding this bug.
- **Confidence:** `low` — the code defect (`tuple += list` `TypeError` and skipped `remote_id_queries` cookie discard) is certain by inspection, but practical cross-boundary impact is low because the `TypeError` requires holding >512 mapped windows and winning a narrow race between two sequential X11 `GetProperty` calls, and the cookie leak is slow (~32-64 bytes per raced window destruction).
