# Bug-Class Sweep Checklist — Chunk Q43-D-0011

- **Chunk:** `Q43-D-0011` (`r43`, class `R43D`)
- **File:** `qubes-gui-daemon/window-icon-updater/icon-receiver` (lines 1-422, 17 functions)
- **Trust boundary:** `guest (AppVM/DispVM/TemplateVM) -> dom0 / GuiVM` via qrexec service `qubes.WindowIconUpdater` (`90-default-gui-daemon.policy:14`: `qubes.WindowIconUpdater * @anyvm dom0 allow`) and via guest X11 window creation/destruction relayed by `qubes-guid` (`gui-daemon/xside.c`).

---

## (a) C memory & integer safety (and Python/numpy/struct/libxcb buffer & integer boundaries)
- **Checked:**
  - `icon-receiver:41-47`: constants `BYTES_PER_PIXEL = 4`, `BITS_PER_PIXEL = 32`, `MAX_HEADER_LENGTH = 2 * len(str(2 << 32)) + 1 + 1` (= 22; `2 << 32` is `2^33` rather than `2^32`, still 10 digits, and the constant is unused).
  - `icon-receiver:130-143` (`_unpack_int32_array`): `struct.unpack("I" * data.value_len, data.value.buf())` on X11 `GetPropertyReply` when `data.format == 32`. Local Xorg guarantees `len(buf) == value_len * 4`; however, returning `[]` (`list`) for `value_len == 0` vs `tuple` for `value_len > 0` breaks concatenation at `icon-receiver:184` (**LEAD Q43-D-0011-05**).
  - `icon-receiver:175-184` (`refresh_windows_mapping`): second `GetProperty` passes `long_offset = client_list_reply.value_len` (32-bit units, correct for format 32) and `long_length = client_list_reply.bytes_after` (bytes passed where 32-bit words are expected; Xorg clamps to remaining property length, so no overflow, though 4x wider than needed).
  - `icon-receiver:278-289` (`_convert_rgba_to_argb`): `numpy.frombuffer(rgba_image, dtype='>u4')`, `(pixels >> 8) | ((pixels & 0xff) << 24)`, `argb.astype('=u4').tobytes()`. Input comes from `qubesimgconverter.Image.get_from_stream_async` + `Image.tint`, which enforces `0 < width <= 2048`, `0 < height <= 2048`, and `len(rgba) == width * height * 4` (always non-empty multiple of 4). Verified `qubesimgconverter/__init__.py:96-158` (`Image.tint`): max `uint32` intermediate `m2_c2d_tdn + trn * c2_m2d <= 464,278,500 < 2^32`, divisor `m2d_c2d_tdn >= 4` (no integer overflow or division by zero).
  - `icon-receiver:306-321` (`retrieve_icon_for_window`, `set_icon_for_window`): `struct.pack("II", icon_tinted.width, icon_tinted.height)` (8 bytes) + `icon_tinted_data` (`width * height * 4` bytes). For `2048x2048`, `len(icon_property_data) = 16,777,224` bytes (`4,194,306` 32-bit units); adding the X11 `ChangeProperty` header (6 units) and BIG-REQUESTS extended length field (1 unit) produces `4,194,313` 32-bit units, exceeding Xorg's `MAX_BIG_REQUEST_SIZE` (`4,194,303` units) and causing `libxcb` to close the X11 connection with `XCB_CONN_CLOSED_REQ_LEN_EXCEED` (**LEAD Q43-D-0011-01**).
  - `icon-receiver:363-365` (`handle_client`): `len(untrusted_w) > 32` bounds input before `int(untrusted_w)` (prevents CPython int-string DoS; negative/huge integers within 32 bytes only serve as dict keys `(domain, int)`).
- **Result:** 2 leads (`Q43-D-0011-01`, `Q43-D-0011-05`); pixel arithmetic and numpy conversion clean.

## (b) Shared memory & double-fetch (TOCTOU races on X11 properties & window lifecycle)
- **Checked:**
  - `icon-receiver:166-184` (`refresh_windows_mapping`): `_NET_CLIENT_LIST` is fetched in two separate X11 `GetProperty` round-trips when window count exceeds `INITIAL_CLIENT_LIST_RETRIEVAL_COUNT` (512). A concurrent window destroy/reorder between the two reads causes either `value_len == 0` on the second read (`tuple += list` -> `TypeError`) or duplicate window IDs in `client_list` (overwriting and leaking `name_queries[w]`/`remote_id_queries[w]` cookies) (**LEAD Q43-D-0011-05**).
  - `icon-receiver:194-234` and `145-150` (`refresh_windows_mapping`, `watch_window`): `_QUBES_VMNAME` and `_QUBES_VMWINDOWID` are queried and cached in `remote2local_window_map` / `local2remote_window_map` before `ChangeWindowAttributesChecked(w, CW.EventMask, [StructureNotify])` takes effect (and `watch_window` does not call `self.conn.flush()`). If the guest destroys window `w` before `StructureNotify` is applied, `DestroyNotifyEvent` is never delivered and `(domain, remote_winid) -> w` remains permanently stale, allowing on-demand `BadWindow` injection via unchecked `ChangeProperty` (**LEAD Q43-D-0011-03**).
  - `icon-receiver:369-370` (`handle_client`) and `272-273` (`handle_pending_events`): TOCTOU between `search_for_window()` and `set_icon_for_window()` allows guest window destruction before `ChangeProperty` executes on Xorg, injecting `BadWindow` into `poll_for_event()` (**LEAD Q43-D-0011-03**).
  - No Xen grant pages or X11 SHM segments are mapped directly by `icon-receiver`.
- **Result:** 2 leads (`Q43-D-0011-03`, `Q43-D-0011-05`).

## (c) Path, filename & filesystem safety
- **Checked:**
  - `icon-receiver:65,334-339` (`SOCKET_PATH`, `handle_clients`): `/var/run/qubes/icon-receiver.sock`. `if os.path.exists(socket_path): os.unlink(socket_path)` followed by `asyncio.start_unix_server(self.handle_client, socket_path)`.
  - Verified directory ownership/trust: `/var/run/qubes` is owned by `root:qubes` in dom0/GuiVM and `icon-receiver` runs as the dom0/GuiVM desktop user via `/etc/xdg/autostart/qubes-icon-receiver.desktop`; untrusted VMs have no filesystem access to `/var/run/qubes` and can only connect via `qrexec-daemon` / `/etc/qubes-rpc/qubes.WindowIconUpdater`. (Minor local hardening note: unlike `qubes/api/__init__.py:513-534`, `handle_clients` does not explicitly set `umask` around socket creation and uses `os.path.exists` rather than catching `FileNotFoundError`, which does not follow a dangling symlink — non-security in single-user dom0/GuiVM.)
  - `icon-receiver:391-392` (`main`): read-only existence checks on `/var/run/qubes-service/guivm` and `/etc/qubes-release`; no guest-controlled paths anywhere in the file.
- **Result:** Clean under Qubes cross-boundary threat model.

## (d) Protocol framing & escaping
- **Checked:**
  - `icon-receiver:344-354` (`handle_client`): reads NUL-terminated qrexec service descriptor header (`await reader.readuntil(b'\0')`), decodes ASCII, strips NUL, splits on `' '`. Verified in `qubes-core-qrexec/libqrexec/exec.c:568-636,823-827` that `qrexec` validates the service descriptor before space/NUL and builds `<service_descriptor> <source_domain>\0` itself before forwarding guest stdin, so a guest cannot inject spaces or NULs to spoof `header_parts[1]` (`domain`).
  - `icon-receiver:349-352`: `assert arg == '', arg` and `assert service_name == 'qubes.WindowIconUpdater'`. Because `90-default-gui-daemon.policy:14` uses wildcard `*` (`qubes.WindowIconUpdater * @anyvm dom0 allow`), a guest calling `qubes.WindowIconUpdater+foo` reaches `handle_client` and triggers `AssertionError` (or bypasses the check if run under `python3 -O`, though `domain` is still authentic and no argument is used).
  - `icon-receiver:357,374`: `log.info('connected: %s', domain)` / `log.info('disconnected: %s', domain)`. `domain` is authenticated by qrexec and validated against `self.app.domains` in `get_color()` before logging, so no guest log injection (unlike QSB-087 which affected qrexec's own logging of service arguments).
  - `icon-receiver:360-367` + `qubesimgconverter/__init__.py:226-271`: window ID line read with `reader.readline()` (capped by asyncio `StreamReader` default 64 KiB limit -> `ValueError`, then checked `len(untrusted_w) <= 32`), then `Image.get_from_stream_async` checks `len(untrusted_header) <= 10`, regex `^\d+ \d+\n$`, `0 < w, h <= 2048`, and `readexactly(w * h * 4)`. Framing cannot desync or allocate unbounded single-line headers.
  - `icon-receiver:298-310`: raw RGBA pixels only (no SVG/PNG/GIF/XML decoder in dom0); tinting forces every non-transparent pixel to the VM label hue (`Tn/Td = 1/4`, `qubesimgconverter/__init__.py:128-158`), preventing color/label spoofing via icon pixels.
- **Result:** Clean for framing/escaping/spoofing; note `assert` reliance on line 346/351/352 is minor hardening only.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - Entire file `icon-receiver:1-422`: zero calls to `subprocess`, `os.system`, `os.popen`, `eval`, `exec`, `pickle`, or shell commands.
  - `qubesimgconverter` methods called by `icon-receiver`: only `Image.get_from_stream_async` and `Image.tint` (pure Python + `numpy`; `Image.save`/`load_from_file` invoking `gm` are NOT called by `icon-receiver`).
- **Result:** Clean.

## (f) Policy, authorization & state machine
- **Checked:**
  - `qubes-gui-daemon/common/90-default-gui-daemon.policy:14`: `qubes.WindowIconUpdater * @anyvm dom0 allow` grants every VM direct unprompted access to `icon-receiver` with any `+arg` (though `icon-receiver:351` rejects non-empty `arg`).
  - Domain authorization (`icon-receiver:223-234,354-365`): `remote_winid` is keyed as `(domain, int(untrusted_w))` where `domain` comes from the qrexec-authenticated header and is matched against `_QUBES_VMNAME` + `_QUBES_VMWINDOWID` set exclusively by `qubes-guid` (`gui-daemon/xside.c:432-442`). One VM cannot set `_NET_WM_ICON` on another VM's window or on a dom0 window.
  - Shared state machine defects:
    - `self.icon_cache` (`icon-receiver:116,269-276,323-332`): global 5-slot list shared across all VMs, allowing any compromised VM to evict other VMs' pending icons and pin 5 missing entries (**LEAD Q43-D-0011-04**).
    - `handle_pending_events` <-> `search_for_window` (`icon-receiver:236-276`): re-entrant mutual recursion on `CreateNotifyEvent` (**LEAD Q43-D-0011-04**).
    - `self.remote2local_window_map` / `self.local2remote_window_map` (`icon-receiver:232-234,262-268`): stale window mapping when `w` dies before `watch_window(w)` takes effect; `DestroyNotifyEvent` never fires, permanently pinning stale `w` (**LEAD Q43-D-0011-03**).
    - `self.conn` (`icon-receiver:80,313,261`): single shared X11 connection for all VMs without error isolation; one VM's `BadWindow` or oversized request disrupts/kills service for all other VMs (**LEAD Q43-D-0011-01**, **LEAD Q43-D-0011-03**).
- **Result:** 3 leads (`Q43-D-0011-01`, `Q43-D-0011-03`, `Q43-D-0011-04`); cross-VM window icon spoofing itself is prevented by `(domain, remote_winid)` keying.

## (g) Network & firewall
- **Checked:**
  - `icon-receiver:1-422`: uses only a local Unix domain socket (`SOCKET_PATH = '/var/run/qubes/icon-receiver.sock'`) and the local X11 display connection (`xcb.connect()`). No network sockets, NetVM routing, conntrack, nftables, or DNS handling.
- **Result:** Not applicable / clean.

## (h) Error paths & resource exhaustion
- **Checked:**
  - `icon-receiver:291-321,405-409`: single `2048x2048` icon exceeds Xorg BIG-REQUESTS limit -> `libxcb` `XCB_CONN_CLOSED_REQ_LEN_EXCEED` -> `xcb.ConnectionException` -> `main.handle_exception` calls `sys.exit(1)` -> permanent loss of `icon-receiver` (autostarted once via `.desktop`, no restart supervision) (**LEAD Q43-D-0011-01**).
  - `icon-receiver:334-377`: on `r43`, zero concurrency cap (`MAX_CONNECTIONS_PER_DOMAIN` missing); a single qube can open ~250 concurrent connections (up to qrexec `MAX_FDS=256`), each buffering up to 16 MiB in `readexactly`, consuming up to ~4 GiB RAM in dom0/GuiVM (**LEAD Q43-D-0011-02**).
  - `icon-receiver:312-321,254-276,341-377`: unchecked `ChangeProperty` injects `BadWindow` error events into `libxcb`'s shared event queue; `poll_for_event()` raises unhandled `xproto.WindowError` inside other VMs' `handle_client()` (causing their `icon-sender` to hit `restart_tries=5` and exit permanently) and aborts `add_reader` draining (**LEAD Q43-D-0011-03**).
  - `icon-receiver:236-276,323-332`: mutual recursion `handle_pending_events -> search_for_window -> handle_pending_events` hits Python `RecursionError` on ~500 queued `CreateNotifyEvent`s and amplifies every `CreateNotifyEvent` into 5 synchronous `refresh_windows_mapping()` X11 scans when 5 fake entries are pinned in `icon_cache` (**LEAD Q43-D-0011-04**).
  - `icon-receiver:138-143,145-150,175-184,194-222`: `tuple += list` `TypeError` when `_NET_CLIENT_LIST` shrinks across 512 windows between split reads; uncollected `GetProperty` cookies (`remote_id_queries[w]` skipped on `WindowError` and duplicate-window dict overwrites) and uncollected `ChangeWindowAttributesChecked` cookies leak pending reply/error state in `libxcb` (**LEAD Q43-D-0011-05**).
  - `icon-receiver:120-128,295-309,355-374`: synchronous `self.app.domains.refresh_cache(force=True)` + `vm.label.color` IPC to `qubesd` and 2 `INFO` log writes on every connection (bypassing even `r44`'s `MAX_CONNECTIONS_PER_DOMAIN = 2` via rapid connect/close loops), plus synchronous CPU/memory-heavy `icon.tint(color)` (~200 MiB transient numpy arrays for `2048x2047`) blocking the single asyncio event loop (**LEAD Q43-D-0011-06**).
  - `icon-receiver:405-409`: `main.handle_exception` replaces asyncio's default exception handler and silently swallows all non-`ConnectionException` failures with zero logging, masking cross-qube crashes and event-drain aborts.
- **Result:** 6 leads (`Q43-D-0011-01` through `Q43-D-0011-06`).

## (i) Historical QSB & duplicate check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-087-2022.txt`: `QSB-087` referenced `qubes.WindowIconUpdater` only as an example of an `@anyvm dom0 allow` service used to inject unsanitized arguments into qrexec's own `/var/log/qubes/qrexec.*.log`; no QSB covers `icon-receiver` itself.
  - `/srv/lanes/qubeswave/ref/tracker/patches/qubes-gui-daemon.patch` (PATCH 11/15) & `patches/gui-daemon-evidence.md` & `work/FINDINGS-ENTRY-POINTS-20261217/docs.patch:293`: documents **LEAD Q43-D-0011-01** (`2048x2048` > `get_maximum_request_length()`), NOT yet merged upstream in `r43` or `r44` (and note the tracker patch's `+ 8` threshold omits the 1-word BIG-REQUESTS extended length field, so `+ 9` is the exact worst-case bound).
  - `/srv/lanes/qubeswave/ref/tracker/docs/uncovered-territories-coverage-2026-12-12.md:39` (`U5-03`) & `work/FINDINGS-ENTRY-POINTS-20261217/docs.patch:293` & `QubesOS/qubes-issues#11202`: documents **LEAD Q43-D-0011-02** (missing backport of commit `7ca6dd713b5a` `MAX_CONNECTIONS_PER_DOMAIN = 2` to `release4.3`); fixed in `r44`, still unfixed in `r43`.
  - **LEAD Q43-D-0011-03**, **LEAD Q43-D-0011-04**, **LEAD Q43-D-0011-05**, and **LEAD Q43-D-0011-06**: **NEW** — absent from `history.tsv`, `ref/qubes-secpack`, and `ref/tracker/`, and present in both `r43` and `r44`.
- **Result:** 2 previously documented (unfixed in `r43`; 1 also unfixed in `r44`), 4 new leads affecting both `r43` and `r44`.
