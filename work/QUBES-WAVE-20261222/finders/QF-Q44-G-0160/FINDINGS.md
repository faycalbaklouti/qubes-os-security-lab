# Findings — Chunk Q44-G-0160

## LEAD Q44-G-0160-01 | qubes-core-agent-linux/qubesagent/xdg.py:96 | D-Bus activation silently bypasses `service.app-dispvm.<app>` DisposableVM file-opening isolation

### Trust boundary and call chain
- **Trust boundary:** `untrusted file/URL source (peer qube via qubes.Filecopy or external content in email/browser) -> trusted AppVM (e.g. work, personal, vault)` via silent fail-open of the user-configured Qubes DisposableVM isolation boundary (`service.app-dispvm.<app>`).
- **Exact call chain:**
  1. Dom0 exports `service.app-dispvm.<app>` into the AppVM's QubesDB (`/hash-app-dispvm/<sha256>` and `/qubes-service/app-dispvm.<app>`): `qubes-core-admin/qubes/ext/services.py:68-107` (`ServicesExtension.update_app_dispvm_entry`, `on_domain_qdb_create`).
  2. User starts the configured application from the Qubes app menu (or another caller invokes `qubes.StartApp+<app>`): `qubes-core-agent-linux/qubes-rpc/qubes.StartApp:10-50` (`main`).
  3. `qubes.StartApp:18-38` detects `app-dispvm.<arg>`, sets `force_open_dvm = True`, removes `XDG_DATA_HOME` and `GNOME_DESKTOP_SESSION_ID`, and sets `os.environ['XDG_DATA_DIRS'] = '/usr/share/qubes/xdg-override'` (where `/usr/share/qubes/xdg-override/applications/mimeapps.list` maps file and URL MIME types to `qvm-edit-in-dvm.desktop` -> `/usr/bin/qvm-open-in-dvm -- %u`).
  4. `qubes.StartApp:50` calls `qubesagent.xdg.launch(os.path.join(raw_volume, f))`.
  5. `qubes-core-agent-linux/qubesagent/xdg.py:86` calls `make_launcher(filename)` -> `xdg.py:38` `Gio.DesktopAppInfo.new_from_filename(filename)` (when no dropin exists under `/etc/qubes/applications/<basename>.d`).
  6. `qubes-core-agent-linux/qubesagent/xdg.py:96-120` checks `launcher.get_boolean('DBusActivatable')`; when `True`, it connects to `dbus.SessionBus()`, resolves `service_id = launcher.get_id()[:-len('.desktop')]`, and invokes `proxy.Activate({}, dbus_interface='org.freedesktop.Application')`.
  7. Even if the `dbus-python` block fails or is skipped and execution falls through to `qubes-core-agent-linux/qubesagent/xdg.py:137` (`launcher.launch_uris_as_manager(...)`), GLib's `Gio.DesktopAppInfo.launch_uris_as_manager()` also uses D-Bus activation whenever `DBusActivatable=true` and `new_from_filename()` populated `desktop_id` (`info->bus_name != NULL`).

### What the attacker controls, vulnerable code, and failure mode
- **Attacker-controlled data:** An untrusted file (for example, copied from an untrusted qube via `qubes.Filecopy` into `~/QubesIncoming/<untrusted>/`, or received as an email attachment / web download) or untrusted URL that the user opens from inside an application protected with `service.app-dispvm.<app>` (such as `org.gnome.Nautilus`, `org.gnome.Evolution`, `org.gnome.Geary`, `org.gnome.Epiphany`, or `org.gnome.Evince`).
- **Vulnerable code (`qubes-core-agent-linux/qubesagent/xdg.py:83-140`):**
```python
def launch(filename_or_entry, *files, **kwargs):
    wait = kwargs.pop('wait', True)
    if isinstance(filename_or_entry, str):
        launcher = make_launcher(filename_or_entry)
    else:
        launcher = make_launcher_from_entry(filename_or_entry)
    loop = None
    try:
        import dbus
        from dbus.mainloop.glib import DBusGMainLoop
        loop = GLib.MainLoop()
        DBusGMainLoop(set_as_default=True)
        if hasattr(launcher, 'get_boolean'):
            activatable = launcher.get_boolean('DBusActivatable')
            proxy = None
            if activatable:
                bus = dbus.SessionBus()
                service_id = launcher.get_id()
                # cut the .desktop suffix
                service_id = service_id[:-len('.desktop')]
                # see D-Bus Activation Desktop entry specification
                object_path = '/' + service_id.replace('.', '/').\
                    replace('-', '_')
                try:
                    proxy = bus.get_object(service_id, object_path)
                except ValueError as e:
                    print(e, file=sys.stderr)
            if proxy:
                try:
                    match = bus.add_signal_receiver(
                        functools.partial(dbus_name_change, loop, service_id),
                        'NameOwnerChanged')
                    if files:
                        proxy.Open(files, {},
                            dbus_interface='org.freedesktop.Application')
                    else:
                        proxy.Activate({},
                            dbus_interface='org.freedesktop.Application')
                except dbus.DBusException as e:
                    print(e)
                    # fallback to non-dbus version
                    pass
                else:
                    if wait:
                        loop.run()
                    match.remove()
                    return
    except ImportError:
        pass
    if wait:
        if loop is None:
            loop = GLib.MainLoop()
        pid_list = []
        flags = GLib.SpawnFlags.SEARCH_PATH | GLib.SpawnFlags.DO_NOT_REAP_CHILD
        launcher.launch_uris_as_manager(files, None, flags, None, None,
                pid_callback, (pid_list, loop))
```
- **What goes wrong:**
  1. `qubes.StartApp:32-38` implements `service.app-dispvm.<app>` entirely by modifying its own process environment (`XDG_DATA_DIRS='/usr/share/qubes/xdg-override'`, deleting `XDG_DATA_HOME` and `GNOME_DESKTOP_SESSION_ID`) so the launched application inherits those overrides and resolves MIME handlers to `qvm-open-in-dvm`.
  2. When the target application's `.desktop` file declares `DBusActivatable=true`, `xdg.py:96-120` sends `org.freedesktop.Application.Activate({})` over `dbus.SessionBus()`. D-Bus auto-activation spawns the application from `/usr/share/dbus-1/services/<service_id>.service` (or its `SystemdService=` unit) as a child of `dbus-daemon` / `systemd --user`, inheriting the **unmodified session environment** rather than `qubes.StartApp`'s `os.environ`.
  3. Even on fallback to `xdg.py:137` (`launcher.launch_uris_as_manager`), `Gio.DesktopAppInfo.new_from_filename()` still returns a non-`None` `get_id()` even after `XDG_DATA_DIRS` is changed to `/usr/share/qubes/xdg-override`, so GIO's `launch_uris_as_manager()` also activates via D-Bus instead of spawning `Exec=` with the overridden environment (confirmed via local `Gio.DesktopAppInfo` API inspection: `new_from_filename` with `DBusActivatable=true` took the D-Bus path with `pids=[]`, whereas a keyfile-loaded launcher with `get_id() == None` spawned `Exec=` directly with `XDG_DATA_DIRS=/usr/share/qubes/xdg-override`).
  4. Consequently, even on a cold start of a `DBusActivatable=true` application (such as `org.gnome.Nautilus`, `org.gnome.Evolution`, `org.gnome.Geary`, `org.gnome.Epiphany`, or `org.gnome.Evince`), `XDG_DATA_DIRS=/usr/share/qubes/xdg-override` is silently dropped with zero warning. Any untrusted file or link the user opens from that application opens locally in the trusted AppVM instead of in a DisposableVM.
  5. Note: A fix in `qubes.StartApp` + `xdg.py` must disable both `xdg.py`'s `dbus-python` branch (`xdg.py:96-129`) AND GIO's internal D-Bus activation (for example, by loading the desktop entry through `GLib.KeyFile` with `DBusActivatable=false` or without desktop ID when `force_open_dvm` / custom `XDG_DATA_DIRS` is active).

### Preconditions and unverified assumptions
- **Preconditions:**
  1. The user enables the opt-in Qubes feature `service.app-dispvm.<app_id>` (`qvm-features <vm> service.app-dispvm.<app_id> 1`) for an application whose `.desktop` file has `DBusActivatable=true` and a corresponding session D-Bus service file (and no `/etc/qubes/applications/<app>.desktop.d/` dropin). Note: unlike the earlier `XSW-05` bug (long app IDs > 37 chars only), this affects short app IDs (`<= 37` chars) shipped in standard Fedora/Debian templates (for example, `org.gnome.Nautilus.desktop` explicitly has `DBusActivatable=true` as seen in `qubes-desktop-linux-common/qubesappmenus/test-data/appmenus.input:224`).
  2. The user launches that application via `qubes.StartApp+<app_id>` (the standard Qubes app menu path) and opens an untrusted file or URL from within it, expecting it to open in a DisposableVM.
- **Unverified assumptions / caveats:**
  1. Not tested live on a Qubes OS VM in this source-only review; exact per-application behavior depends on whether the app's `.desktop` file ships `DBusActivatable=true` in the active Fedora/Debian template and whether the app opens files via local `XDG_DATA_DIRS`/`gio` vs `xdg-desktop-portal` (apps that delegate opening to `xdg-desktop-portal` would also escape `qubes.StartApp`'s process environment because the portal runs under `systemd --user`).
  2. If a single-instance `GApplication` was already running prior to `qubes.StartApp` (launched without `app-dispvm`), even spawning `Exec=` directly hands off to the existing primary instance; this lead specifically breaks the **cold-start** case where no instance is running yet and direct `Exec=` spawn would inherit `XDG_DATA_DIRS=/usr/share/qubes/xdg-override`.
  3. On `r44`, note that `qubes.StartApp:24` still contains the previously reported `XSW-05` `bytes == str` bug for app IDs > 37 chars, so for IDs > 37 chars both bugs apply; for IDs <= 37 chars (like `org.gnome.Nautilus`), `qubes.StartApp:28-31` sets `force_open_dvm = True`, and `xdg.py:launch()` alone causes the silent bypass.

### Decisive observation for verification
- In a clean Qubes AppVM (no prior instance of the test app running, e.g., `org.gnome.Nautilus` or a minimal `DBusActivatable=true` `.desktop` + session `.service` pair) with `qvm-features <vm> service.app-dispvm.<app_id> 1`:
  1. **Pre-fix:** Launch `qubes.StartApp+<app_id>` and inspect `/proc/<app_pid>/environ` of the resulting application process (and trigger opening a local `.txt`/`.pdf` file or `http://` link from inside the app). Expected defective observation: `XDG_DATA_DIRS` does **not** equal `/usr/share/qubes/xdg-override` (retains the session default, and `XDG_DATA_HOME` remains set), and opening a file from the app launches the local VM handler instead of `qvm-open-in-dvm` / DisposableVM.
  2. **Post-fix:** After disabling D-Bus activation when `force_open_dvm` is set (in both `xdg.py` and the `Gio.DesktopAppInfo` keyfile/launcher), repeat the cold-start `qubes.StartApp+<app_id>`. Expected fixed observation: `/proc/<app_pid>/environ` contains `XDG_DATA_DIRS=/usr/share/qubes/xdg-override` with `XDG_DATA_HOME` and `GNOME_DESKTOP_SESSION_ID` unset, and opening a file from the app launches it in a DisposableVM via `qvm-open-in-dvm`.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` (`XSW-05`) reported only the `qubes.StartApp:24` `bytes == str` mismatch for app IDs longer than 37 characters.
  - `QSB-104` (2024) covered a different mechanism (files opened locally instead of copied/opened in target VM).
  - **Status:** **New** — no QSB, tracker advisory, audit note, or open PR in `history.tsv` or `ref/tracker/` reports the `DBusActivatable=true` bypass in `qubesagent/xdg.py:launch()`.

### Presence in `r43`
- **Yes, identical in `r43`.** `diff -u /srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/xdg.py /srv/lanes/qubeswave/trees/r44/qubes-core-agent-linux/qubesagent/xdg.py` is empty (lines 1-148 are byte-for-byte identical).

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-agent-linux/qubesagent/xdg.py:launch` and `qubesidx.py query --tree r44 'D-Bus activation DesktopAppInfo XDG_DATA_DIRS environment lost'`, plus tree-wide grep for `DesktopAppInfo|SessionBus|org.freedesktop.Application|launch_uris`.
- Checked hits:
  - `qubes-core-agent-linux/qubes-rpc/qubes.StartApp:main` (lines 10-53): direct caller setting `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` before calling `xdg.launch()` without disabling D-Bus activation (partner to this lead; also still has previously reported `XSW-05` `bytes == str` at line 24).
  - `qubes-core-agent-linux/app-menu/qubes-desktop-run` (lines 6-7): forwards `*sys.argv[1:]` to `xdg.launch()`; inherits the same behavior if invoked with custom `XDG_DATA_DIRS`.
  - `qubes-core-agent-linux/app-menu/qubes-session-autostart:process_autostart` (lines 70-106): calls `xdg.launch(entry, wait=False)` with a `DesktopEntry` object (does not set `xdg-override`, but hits the non-security `service_id is None` `TypeError` at `xdg.py:102` for any `DBusActivatable=true` autostart entry).
  - `qubes-core-agent-linux/qubes-rpc/qubes-open` (lines 3-26): sets `DE=generic` and invokes `xdg-open "$@"` inside the destination VM; does not use `DesktopAppInfo` or `xdg-override`.
  - `qubes-desktop-linux-common/qubesappmenus/` (`Appmenus.*`, `receive.py`): generates dom0 `.desktop` menu files invoking `qubes.StartApp+<name>`; does not launch apps via `DesktopAppInfo` or D-Bus activation.
  - No other file in `r44` uses `Gio.DesktopAppInfo`, `dbus.SessionBus`, or `org.freedesktop.Application`.

### Confidence
- **Medium.** The mechanism in `xdg.py:96-120` (and GIO fallback at `xdg.py:137`) is directly verifiable from code and GIO API behavior (`new_from_filename` retains desktop ID and D-Bus-activates even with modified `XDG_DATA_DIRS`), and it completely defeats `qubes.StartApp`'s environment-based `service.app-dispvm.<app>` mechanism on cold start for `DBusActivatable=true` apps (including default-template apps like `org.gnome.Nautilus`). Rated `medium` rather than `high` because `service.app-dispvm.<app>` is an opt-in per-app feature (not enabled by default on fresh installs) and a live Qubes template test has not yet been run to enumerate which shipped apps also rely on `xdg-desktop-portal` vs local `XDG_DATA_DIRS`.
