# Security Sweep Checklist - Q44-G-0022

Chunk: `Q44-G-0022` | Tree: `r44` | File: `qubes-gui-daemon/window-icon-updater/icon-receiver:1-449` (17 functions)

## a. C memory & integer safety (and Python/FFI/struct/numpy equivalents)
- Checked `IconReceiver._unpack_int32_array` (`icon-receiver:142-155`): unpacks X11 `GetPropertyReply` format-32 buffers via `struct.unpack("I" * data.value_len, data.value.buf())` (safe buffer length under X11 protocol), but returns `[]` (`list`) when `value_len == 0` and a `tuple` when `value_len > 0`. This type mismatch causes `TypeError` in `refresh_windows_mapping:195` (`client_list += ...`) when `_NET_CLIENT_LIST` shrinks across 512 windows -> **LEAD Q44-G-0022-04**.
- Checked `IconReceiver._convert_rgba_to_argb` (`icon-receiver:290-301`): operates on `numpy.frombuffer(rgba_image, dtype='>u4')` after `qubesimgconverter.Image.get_from_stream_async` validates exact `width * height * 4` byte length (`1 <= width, height <= 2048`). Bit shifts `(pixels >> 8) | ((pixels & 0xff) << 24)` and `.astype('=u4').tobytes()` have no overflow or out-of-bounds access. Also verified `qubesimgconverter.Image.tint` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:90-149`): intermediate `uint32` math peaks below `4.7e8 < 2^32`, denominator `>= 4`. Clean.
- Checked `IconReceiver.retrieve_icon_for_window` (`icon-receiver:303-322`) and `IconReceiver.set_icon_for_window` (`icon-receiver:324-333`): `struct.pack("II", width, height)` fits unsigned 32-bit, but a `2048x2048` icon builds a `4,194,306`-unit payload whose `ChangeProperty` request (`6` header units + `1` BIG-REQUESTS extended length unit + `4,194,306` data units = `4,194,313` units) exceeds Xorg's `MAX_BIG_REQUEST_SIZE` (`4,194,303` units), shutting down libxcb with `XCB_CONN_CLOSED_REQ_LEN_EXCEED` and causing `sys.exit(1)` -> **LEAD Q44-G-0022-01**.
- Checked `IconReceiver.handle_client` (`icon-receiver:381-383`): `len(untrusted_w) <= 32` bounds `int(untrusted_w)`, which is used only as a Python dict/cache tuple element `(domain, int(untrusted_w))` and never packed into a C integer. Clean.
- Checked CFFI `libxcb` reply/cookie lifetime in `watch_window` (`icon-receiver:157-162`) and `refresh_windows_mapping` (`icon-receiver:206-229`): `xcffib.Cookie` / `VoidCookie` has no `__del__` calling `discard_reply()` (`xcffib/__init__.py:323-349`). Discarding the checked `VoidCookie` in `watch_window` and skipping `remote_id_queries[w].reply()` when `name_queries[w].reply()` raises `xproto.WindowError` leak `xcb_generic_error_t`/reply nodes in libxcb's internal `c->in.replies` table -> **LEAD Q44-G-0022-02**, **LEAD Q44-G-0022-04**.

## b. Shared memory & double-fetch / TOCTOU
- Checked for Xen grant / X11 SHM usage: none in `icon-receiver`.
- Checked TOCTOU between `GetProperty(w)` (`icon-receiver:207-220`) and `watch_window(w)` (`icon-receiver:245`): if a WM-reparented window `w` is destroyed in between, `ChangeWindowAttributesChecked` fails silently because its cookie is never checked, `StructureNotify` is never installed, root `SubstructureNotify` does not report destruction of reparented windows, and `(domain, remote_winid) -> w` stays permanently stale in `remote2local_window_map` -> **LEAD Q44-G-0022-02**.
- Checked TOCTOU between `search_for_window()` (`icon-receiver:284, 387`) and `set_icon_for_window()` (`icon-receiver:285, 388`): if the target window is destroyed before `ChangeProperty` executes on Xorg, unchecked `ChangeProperty` (`is_checked=False`) places `BadWindow` into the shared XCB event queue -> **LEAD Q44-G-0022-02**.
- Checked TOCTOU between the two `_NET_CLIENT_LIST` `GetProperty` calls (`icon-receiver:176-195`): shrinking from `> 512` to `<= 512` windows causes `tuple += list` `TypeError` -> **LEAD Q44-G-0022-04**.
- Checked remote window ID reuse race (`icon-receiver:238-245, 275-280`): if a guest reuses a remote XID on a new window `w2` before `DestroyNotifyEvent(w1)` arrives, `remote2local_window_map[(domain, R)]` is overwritten to `w2`, then `DestroyNotifyEvent(w1)` removes `remote2local_window_map[(domain, R)]` while `w2` remains in `local2remote_window_map` and is skipped by `refresh_windows_mapping:203`. Self-affecting for that guest only (non-security reliability note).

## c. Path, filename & filesystem safety
- Checked `SOCKET_PATH` (`icon-receiver:71`) and `handle_clients` (`icon-receiver:346-351`): `/var/run/qubes/icon-receiver.sock` is created in dom0/GuiVM `/var/run/qubes` (`root:qubes 2775`), inaccessible to untrusted guests.
- Checked `main` (`icon-receiver:418-419`): static existence checks on `/var/run/qubes-service/guivm` and `/etc/qubes-release`.
- No guest-controlled paths, filenames, symlinks, or temp files exist in `icon-receiver`. Clean.

## d. Protocol framing & escaping
- Checked qrexec socket header parsing (`icon-receiver:358-365`): `readuntil(b'\0')` (bounded by asyncio default 64 KiB `StreamReader` limit), ASCII decode, `rstrip('\x00').split(' ')`, asserts `len >= 2`, empty `+arg` if `+` present, and `service_name == 'qubes.WindowIconUpdater'`. Verified in `qubes-core-qrexec/libqrexec/exec.c:569-636, 823-827` that qrexec itself generates and sends `cmd->command + '\0'` before forwarding guest stdin and forbids spaces in service descriptors/domain names.
- Checked default policy (`qubes-gui-daemon/common/90-default-gui-daemon.policy:14`): `qubes.WindowIconUpdater * @anyvm dom0 allow` uses `*` (allowing non-empty arguments through policy), relying on `assert arg == ''` (`icon-receiver:364`). Shebang is `#!/usr/bin/python3` (no `-O`) and `arg` is never used even if `-O` were passed; no bypass.
- Checked guest icon framing (`icon-receiver:378-385`, `qubesimgconverter/__init__.py:234-271`): `readline()` uses 64 KiB `StreamReader` limit; `len(untrusted_w) <= 32`; `re_imghdr = br'^\d+ \d+\n$'` enforces ASCII digits only; `0 < w, h <= 2048`; `readexactly(w * h * 4)`. `MAX_HEADER_LENGTH` (`icon-receiver:47`) is an unused leftover constant.
- Checked logging (`icon-receiver:370-372, 378, 396, 435`): only qrexec-authenticated `domain` names and `ConnectionException` messages are logged; no guest-controlled bytes reach log output (no QSB-087-class terminal escape injection). Clean.

## e. Command & option injection (Shell/C/Python)
- Checked entire file (`icon-receiver:1-449`): no `subprocess`, `os.system`, `popen`, `eval`, `exec`, shell expansion, or untrusted environment variables. Clean.

## f. Policy, authorization & state machine
- Checked policy reachability: `qubes-gui-daemon/common/90-default-gui-daemon.policy:14` (`qubes.WindowIconUpdater * @anyvm dom0 allow`) allows any qube (including headless qubes) to connect to `icon-receiver` with zero user interaction.
- Checked cross-qube window isolation (`icon-receiver:231-244, 383`): window lookup keys are `(domain, int(untrusted_w))` matched against `(_QUBES_VMNAME, _QUBES_VMWINDOWID)` set by trusted `qubes-guid` (`gui-daemon/xside.c:431-442`), where `domain` comes from the qrexec header (`header_parts[1]`). A guest cannot directly set `_NET_WM_ICON` on another qube's or dom0's window.
- Checked icon tinting (`icon-receiver:310`, `qubesimgconverter/__init__.py:90-149`): chroma/lightness remapping forces every opaque pixel into the VM label's hue (`Tn/Td = 1/4` minimum saturation), preventing label-color spoofing via icons.
- Checked cross-qube state interference:
  - Shared X11 connection closed on one qube's `2048x2048` icon -> **LEAD Q44-G-0022-01**.
  - Shared XCB event queue poisoned by unchecked `ChangeProperty` `BadWindow` -> **LEAD Q44-G-0022-02**.
  - Global 5-slot `self.icon_cache` shared across all qubes and never purged on disconnect -> **LEAD Q44-G-0022-03**.

## g. Network & firewall
- Not applicable: `icon-receiver` has no network interfaces, sockets other than local `AF_UNIX`, routing, DNS, or firewall rules. Clean.

## h. Error paths & resource exhaustion
- Fatal error path (`icon-receiver:432-436`): `main.handle_exception` executes `sys.exit(1)` on any `xcb.ConnectionException` (including `XCB_CONN_CLOSED_REQ_LEN_EXCEED`), permanently killing the XDG-autostarted daemon (`/etc/xdg/autostart/qubes-icon-receiver.desktop`) for all qubes -> **LEAD Q44-G-0022-01**.
- Unhandled X11/recursion/type errors (`icon-receiver:248-288, 386-390, 432-436`): `handle_pending_events`, `search_for_window`, and `handle_client` do not catch `xcb.XError`, `RecursionError`, or `TypeError`; `main.handle_exception` silently swallows them without logging. Failures abort `handle_pending_events` mid-drain (stranding already-read events in libxcb's userspace queue while the socket fd is no longer readable) and disconnect unrelated qubes' `handle_client` sessions -> **LEAD Q44-G-0022-02**, **LEAD Q44-G-0022-03**, **LEAD Q44-G-0022-04**.
- Mutual recursion & X11 query amplification (`icon-receiver:248-288, 335-344`): `handle_pending_events` -> `search_for_window` -> `handle_pending_events` recurses 2 frames per queued `CreateNotifyEvent` when `self.icon_cache` is non-empty (`RecursionError` around ~495 queued events) and executes 5 full synchronous `refresh_windows_mapping()` scans per `CreateNotifyEvent` when 5 unmatched entries occupy `self.icon_cache` -> **LEAD Q44-G-0022-03**.
- Per-domain connection limit (`icon-receiver:56, 125-128, 367-375, 397-402`): `r44` caps concurrent connections at `MAX_CONNECTIONS_PER_DOMAIN = 2` with `finally:` cleanup and `self.refused` log deduplication (fixing `qubes-issues#11202`; `r43` lacks this limit, previously reported in tracker `work/EXP-U5/finding-03/report.md`).
- Non-lead residual resource notes:
  - `get_color(domain)` (`icon-receiver:132-140`, called at `:376`): calls `self.app.domains.refresh_cache(force=True)` (`admin.vm.List` querying power state of every VM in `qubes-core-admin/qubes/api/admin.py:152-164`) and `vm.label.color` synchronously inside the asyncio event loop on every connection, even for rapid sequential connect/disconnect loops (and crosses qrexec to dom0 in a GuiVM). Rate is constrained by `qrexec-client` + `qubes.WaitForSession` (`systemctl --user`) per-connection overhead; minor DoS/blocking inefficiency.
  - `retrieve_icon_for_window` (`icon-receiver:310-312`): synchronous `icon.tint(color)` + `_convert_rgba_to_argb()` allocates ~200 MiB transient numpy arrays and blocks the event loop for ~0.1-0.3 s per `2047x2047` icon (known limitation noted in upstream PR #183).
  - Memory footprint per attacker qube in `r44`: bounded to `2 * 16 MiB` active connection buffers + `5 * 16 MiB` global `icon_cache` (~112 MiB persistent + ~200 MiB transient).
  - `log.info('connected'/'disconnected')` (`icon-receiver:378, 396`): 2 lines per connect/close to stderr (`~/.xsession-errors`), constrained by qrexec fork rate.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-087` (`qubes-secpack/QSBs/qsb-087-2022.txt`): qrexec `MSG_DATA_STDERR` log injection citing `qubes.WindowIconUpdater` as an example open dom0 service; fixed in qrexec, no sibling log-injection defect in `icon-receiver`.
  - Tracker `audit/phase1/gui-daemon.md:56-67` (F4), `patches/qubes-gui-daemon.patch:2039` (patch 11/15), `work/ENTRY-QREXEC-20261217/FINDINGS.md:28-30` (N3): already documented **LEAD Q44-G-0022-01** (`2048x2048` `ChangeProperty` exceeding Xorg's `BIG-REQUESTS` limit); **still unfixed** in both `r44` and `r43`.
  - Upstream PR `QubesOS/qubes-gui-daemon#183` (commit `7ca6dd713b5a`, `qubes-issues#11202`) & tracker `work/EXP-U5/finding-03/report.md`: per-domain connection cap (`MAX_CONNECTIONS_PER_DOMAIN = 2`) present in `r44`, missing in `r43`.
  - Upstream PR `QubesOS/qubes-gui-daemon#192` (open, `qubes-issues#11100`): retries cached icons on map / `_NET_CLIENT_LIST`; does not fix **LEAD Q44-G-0022-02**, **LEAD Q44-G-0022-03**, or **LEAD Q44-G-0022-04**.
  - **LEAD Q44-G-0022-02**, **LEAD Q44-G-0022-03**, and **LEAD Q44-G-0022-04** have zero prior hits in `history.tsv` or `ref/tracker/` (**new**).
