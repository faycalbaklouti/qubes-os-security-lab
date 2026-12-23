# Whole-Chunk Security Sweep Checklist — Q44-G-0160

Files reviewed (`r44`, identical in `r43`):
- `qubes-core-agent-linux/qubesagent/vmexec.py` (lines 1-59, 4 functions)
- `qubes-core-agent-linux/qubesagent/xdg.py` (lines 1-148, 8 functions)

## a. C memory & integer safety
- **Checked:** `vmexec.py:1-59`, `xdg.py:1-148`.
- **Findings:** Both modules are pure Python 3 calling standard library (`os`, `re`, `io`, `functools`) and C-backed bindings (`gi.repository.Gio`, `gi.repository.GLib`, `dbus-python`). No manual buffer allocation, pointer arithmetic, integer overflow/truncation, format-string calls, or raw vchan/socket I/O occur in this chunk. Clean.

## b. Shared memory & double-fetch
- **Checked:** `vmexec.py:1-59`, `xdg.py:1-148`.
- **Findings:** Neither file maps Xen grant pages, vchan rings, or X11 SHM segments, nor reads QubesDB/XenStore directly (QubesDB reads happen in caller `qubes-rpc/qubes.StartApp:16-31`, outside this chunk). `xdg.py:19-22` (`find_dropins`) checks `os.path.isdir` then calls `os.listdir` on `/etc/qubes/applications/<basename>.d` (or `/etc/qubes/autostart/<basename>.d`), which are root-owned local directories with no untrusted peer writer. Clean.

## c. Path, filename & filesystem safety
- **Checked:** `vmexec.py:55`, `xdg.py:14-23` (`find_dropins`), `xdg.py:26-32` (`load_desktop_entry_with_dropins`), `xdg.py:35-41` (`make_launcher`), `xdg.py:85-88` (`launch`).
- **Findings:**
  - `xdg.py:16-18`: `os.path.join(dropins_dir, os.path.basename(filename) + '.d')` strips all directory components via `os.path.basename` and appends `'.d'`, preventing `.` or `..` traversal outside root-owned `dropins_dir`. Note (non-security): `xdg.py:20` lists all entries without filtering for regular files/`*.conf`, so a root-placed subdirectory or non-INI file inside a dropin directory causes `DesktopEntry(dropin)` to fail.
  - `xdg.py:38`: `Gio.DesktopAppInfo.new_from_filename(filename)` receives paths already matched by `qubes.StartApp:39-50` against existing `.desktop` files under `xdg_data_dirs/applications` (or local CLI `qubes-desktop-run`).
  - `vmexec.py:55`: `os.execvp(command[0], command)` executes caller-chosen binary/path by design for `qubes.VMExec`, gated by dom0 qrexec policy (`90-default.policy:131-136`).
  - No cross-boundary path traversal or symlink abuse found. Clean.

## d. Protocol framing & escaping
- **Checked:** `vmexec.py:10,13-43` (`ESCAPE_RE`, `decode_part`, `decode_part.convert`, `decode`), `xdg.py:51-67` (`ini_to_string`), `xdg.py:100-109` (D-Bus service name and object path derivation).
- **Findings:**
  - `vmexec.py:14`: `re.match(r'^[a-zA-Z0-9._-]*$', part)` uses `$` instead of `\Z`, so a trailing `\n` passes (`decode('echo\n') == [b'echo\n']`). However, `qrexec-daemon.c:1442` (`sanitize_name(untrusted_service_name, "+")`) and `qrexec/policy/parser.py:173` (`RPCNAME_ALLOWED_CHARSET`) reject/sanitize `\n` before `vmexec.py` runs, and `-0A` already intentionally decodes to `\n` (`test_vmexec.py:15`). Non-security regex precision quirk.
  - `vmexec.py:20-29`: `ESCAPE_RE = re.compile(br'--|-([A-F0-9]{2})')` validates single-pass left-to-right escapes in O(n) time; stray `-` raises `DecodeError`; `-00` decodes to `b'\x00'`, which Python 3's `os.execvp` rejects with `ValueError: embedded null byte` rather than truncating arguments. Non-canonical `-HH` encoding of `[a-zA-Z0-9._]` is explicitly intended (`test_vmexec.py:21`) and deterministic per encoded string, so it cannot bypass exact-match allowlists or spoof one command as another in `qrexec-policy-agent` (which displays raw escaped ASCII).
  - `xdg.py:51-67`: `ini_to_string` uses single-pass `"%s=%s\n" % (key, value)` over `pyxdg`-parsed local `.desktop` entries (line-by-line parser, no raw newlines); `%` placeholders like `%u`/`%f` are preserved literally without double-formatting.
  - `xdg.py:100-108`: `bus.get_object(service_id, object_path)` validates D-Bus name/path syntax (catching `ValueError`). Clean for cross-boundary security (functional `None` crash noted under `h`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** `vmexec.py:46-55` (`main`) and callers `qubes.VMExec`/`qubes.VMRootExec`, `xdg.py:83-145` (`launch`) and callers `qubes.StartApp`/`qubes-desktop-run`/`qubes-session-autostart`.
- **Findings:**
  - `vmexec.py:55` calls `os.execvp(command[0], command)` directly (no shell); callers use `exec /usr/bin/qubes-vmexec "$@"` and `main()` does not parse `-` options so leading `-` arguments (`-2Fbin-2Fls`) are not misinterpreted as options.
  - `xdg.py:116-120,137-138,145` uses D-Bus methods or GLib `Gio.DesktopAppInfo` spawn APIs (never `shell=True`, `os.system`, or `eval`).
  - **Environment drop / isolation bypass:** See `LEAD Q44-G-0160-01` (`xdg.py:95-129` and fallback `xdg.py:137`) — D-Bus activation drops `qubes.StartApp`'s `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` and unset `XDG_DATA_HOME`/`GNOME_DESKTOP_SESSION_ID`.

## f. Policy, authorization & state machine
- **Checked:** `90-default.policy:59-60,105-136`, `qubes.VMRootExec.config`, `qubes.VMExecGUI.config`, `qubes.StartApp.config`, `qubes.StartApp:16-50`, `xdg.py:83-145`.
- **Findings:**
  - `qubes.VMExec` / `qubes.VMExecGUI`: default policy allows `@anyvm -> @dispvm` (fresh disposable owned by caller) and denies `@anyvm -> @anyvm`. `qubes.VMRootExec` (`force-user='root'`) has no allow rule in default policy (default deny). Clean.
  - **LEAD Q44-G-0160-01 (`xdg.py:95-129`, fallback `xdg.py:137`):** `qubes.StartApp` enforces dom0's `service.app-dispvm.<app>` DisposableVM file-opening policy solely via process environment overrides (`XDG_DATA_DIRS='/usr/share/qubes/xdg-override'`, deleting `XDG_DATA_HOME` and `GNOME_DESKTOP_SESSION_ID`), then calls `xdg.launch()`. For every `DBusActivatable=true` application without a dropin, `xdg.launch()` activates the app over `dbus.SessionBus()` (`proxy.Activate`), causing `dbus-daemon`/`systemd --user` to spawn the app with the unmodified session environment. Even on fallback to `launcher.launch_uris_as_manager` (`xdg.py:137`), GIO still D-Bus-activates `new_from_filename` launchers with `DBusActivatable=true`. Thus `service.app-dispvm.<app>` silently fails open for `DBusActivatable=true` apps.

## g. Network & firewall
- **Checked:** `vmexec.py:1-59`, `xdg.py:1-148`.
- **Findings:** Neither file touches networking, interfaces, nftables/iptables, conntrack, DNS, or proxies. Not applicable.

## h. Error paths & resource exhaustion
- **Checked:** `vmexec.py:46-55`, `xdg.py:70-145`.
- **Findings:**
  - `vmexec.py:46-55`: linear regexes, bounded by qrexec `MAX_SERVICE_NAME_LEN`; empty `command[0]` (`qubes.VMExec++foo`), NUL bytes (`-00`), or missing binary exit cleanly with nonzero status. Clean.
  - Non-security functional/reliability defects observed in `xdg.py` (no cross-boundary security impact):
    1. `xdg.py:100-102`: when `make_launcher_from_entry()` is used (any `DBusActivatable=true` `.desktop` file with a dropin under `/etc/qubes/applications/*.desktop.d/`, or any `DBusActivatable=true` entry passed as a `DesktopEntry` by `qubes-session-autostart:101`), `Gio.DesktopAppInfo.new_from_keyfile()` produces `launcher.get_id() == None`, causing an uncaught `TypeError: 'NoneType' object is not subscriptable` at `service_id[:-len('.desktop')]`.
    2. `xdg.py:99`: `bus = dbus.SessionBus()` sits outside the `try ... except dbus.DBusException` block (`xdg.py:111-124`), crashing instead of falling back to `launch_uris_as_manager` if no session bus is running.
    3. `xdg.py:121-124`: on `dbus.DBusException`, the signal receiver `match` registered at `xdg.py:112` is not removed before fallback.
    4. `xdg.py:112-127`: if the D-Bus service exits before `loop.run()` starts, `NameOwnerChanged` may be missed and `loop.run()` can hang.
    5. `xdg.py:145`: `launcher.launch(files, None)` expects `Gio.File` objects rather than URI strings (unlike lines 116 and 137); benign today because `qubes-session-autostart` passes `files=()`.
    6. `xdg.py:70-73`: `pid_callback` calls `loop.quit()` when the first child exits even if multiple children were spawned for multiple `*files`.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings:**
  - `QSB-104` (2024): file opened in local VM instead of intended target/DispVM (related security impact class, different mechanism).
  - `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` (`XSW-05`): documented `qubes.StartApp:24` `bytes == str` bug bypassing `service.app-dispvm.<app>` for app IDs > 37 characters. Did **not** report the `DBusActivatable=true` D-Bus activation bypass in `qubesagent/xdg.py:launch()`, which affects `DBusActivatable=true` apps of **any** ID length (including default-template apps like `org.gnome.Nautilus`).
  - `AUDIT:exp-u62-2026-12-15`: audited `qubes.VMExec` for dom0 terminal escape injection in update tools (unrelated).
  - No existing QSB, tracker advisory, or open PR covers `LEAD Q44-G-0160-01`.
