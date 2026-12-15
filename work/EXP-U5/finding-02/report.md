# Finding 02: Unhandled `asyncio.LimitOverrunError` in `qubesadmin.events.EventsDispatcher` crashes `qvm-start-daemon` permanently and wedges dom0 desktop widgets via `qubes.FeaturesRequest`

Any unprivileged process inside any running qube (`@anyvm`) can write 23–24 QubesDB keys (~3 KiB each, ~72 KiB total) under `/features-request/` and invoke `qubes.FeaturesRequest` (allowed by default policy). When `qubesd` broadcasts the `"features-request"` event over `admin.Events`, its serialized `untrusted_features` dictionary exceeds `asyncio.StreamReader`'s 64 KiB `readuntil(b'\0')` limit in `qubesadmin.events.EventsDispatcher`, raising an unhandled `asyncio.LimitOverrunError` that permanently terminates `qvm-start-daemon --all --watch` and wedges dom0 tray widgets (`qui-domains`, `qui-devices`, `qui-clipboard`, `qui-updates`) inside modal error dialogs.

## Affected components and versions

- `qubes-core-admin-client-4.3.36-1.fc41` (`qubesadmin/events/__init__.py`, identical `readuntil(b'\0')` logic on `release4.3` `57a4b6c` and `main` `9bd168a`)
- `qubes-desktop-linux-manager-4.3.26-1.fc41` (`qui/utils.py:49-90` `run_asyncio_and_show_errors`, `qui-domains`, `qui-devices`, `qui-clipboard`, `qui-updates`)
- `qubes-core-dom0-4.3.53-1.fc41` (`qubes/api/admin.py:68-85` `QubesMgmtEventsDispatcher.vm_handler`, `qubes/api/misc.py:35-70`)
- Configuration: default (`/etc/qubes/policy.d/90-default.policy:25` has `qubes.FeaturesRequest * @anyvm dom0 allow`; also affects opt-in `sys-gui` and `sys-audio` `admin.Events` listeners)

## Root cause

1. Any unprivileged user inside a qube can write keys into that qube's QubesDB under `/features-request/` (up to `QDB_MAX_DATA = 3072` bytes per value) and call `qrexec-client-vm dom0 qubes.FeaturesRequest`.
2. `QubesMiscAPI.qubes_features_request()` (`qubes/api/misc.py:53-68`) reads all `/features-request/*` keys into `untrusted_features` (validating ASCII `[A-Za-z0-9-.,_= ]`) and fires `self.src.fire_event_async("features-request", untrusted_features=untrusted_features)`.
3. Even if `qubes_features_request()` caps key count at `1024` (as proposed in `EXP-U7-01` for `qubesd` CPU stall), just **23 keys** of 3,000 bytes each (`23 <= 1024`, taking <15 ms in `qubesd`) produce `len(str(untrusted_features)) > 65,536` bytes.
4. `QubesMgmtEventsDispatcher.vm_handler()` (`qubes/api/admin.py:68-85`) forwards `"features-request"` to every `admin.Events` subscriber, even though no external client outside `qubesd` handles `"features-request"`. `QubesDaemonProtocol.send_event()` (`qubes/api/__init__.py:440`) writes `untrusted_features\0<str(dict)>\0` with no 64 KiB field cap.
5. In `qubesadmin/events/__init__.py:98,177-194`, `EventsDispatcher._get_events_reader()` creates an `asyncio.StreamReader` with the default `limit = 65536` (64 KiB), and `_listen_for_events()` reads fields via `await reader.readuntil(b'\0')`. Any single token > 64 KiB raises `asyncio.LimitOverrunError` (a subclass of `Exception`, not `OSError`).
6. `EventsDispatcher.listen_for_events()` (`qubesadmin/events/__init__.py:145`) catches only `(OSError, qubesadmin.exc.QubesDaemonCommunicationError)` and `asyncio.CancelledError`, so `LimitOverrunError` escapes without reconnecting:
   - **`qvm-start-daemon --all --watch`** (started once per login session via `/etc/xdg/autostart/qvm-start-daemon.desktop`, with no systemd `Restart=`) exits permanently; newly started qubes no longer get `qubes-guid` (GUI) or `pacat-simple-vchan` (audio) in dom0.
   - **Desktop tray widgets (`qui-domains`, `qui-devices`, `qui-clipboard`, `qui-updates`)** catch the exception in `qui/utils.py:75-89` (`run_asyncio_and_show_errors`) and block inside `dialog.run()` showing modal `"Houston, we have a problem..."` GTK error windows, preventing `qubes-widget@*.service` (`Restart=on-failure`) from restarting them until the user manually dismisses every modal dialog.
   - **`qubes-app-menu` and `qubes-qube-manager`** lose their background `EventsDispatcher` tasks permanently, freezing VM state updates in the menu and manager.

## Threat-model placement and severity

- Attacker: unprivileged user in any running AppVM or DisposableVM (`@anyvm`).
- Boundary crossed: untrusted guest qube -> dom0 desktop session daemons (`qvm-start-daemon`, `qui-*`, `qubes-app-menu`, `qubes-qube-manager`) and opt-in `sys-gui` / `sys-audio`.
- Impact: persistent dom0 desktop management/GUI-launcher availability failure (no confidentiality or integrity breach across qubes).
- Severity: **LOW** (`[bug:low]`, outside the QSB bar because Qubes classifies availability/DoS issues outside security bulletins, though high user-visible disruption).

## Minimal maintainer-view fix

1. **Client fix (`QubesOS/qubes-core-admin-client`, `patch/qubes-core-admin-client-events-overrun-{main,release4.3}.patch`):**
   Add `EventsDispatcher._read_token(reader)` around `reader.readuntil(b'\0')` to accumulate chunks on `asyncio.LimitOverrunError` via `reader.readexactly(err.consumed)` up to `MAX_EVENT_TOKEN_LEN = 16 * 1024 * 1024` (16 MiB), raising `QubesDaemonCommunicationError` if exceeded so `listen_for_events()` closes and reconnects cleanly instead of crashing. Keep `asyncio.open_unix_connection(path)` signature unchanged so existing callers and tests remain compatible.
2. **Server defense-in-depth (`QubesOS/qubes-core-admin`, `patch/qubes-core-admin-skip-features-request-{main,release4.3}.patch`):**
   Add `"features-request"` alongside `"domain-is-fully-usable"` in `QubesMgmtEventsDispatcher.vm_handler()` (`qubes/api/admin.py:78`) so `qubesd` does not serialize internal `untrusted_features` dictionaries onto external `admin.Events` connections.

## Verification

1. **Observed live on bare-metal Qubes OS 4.3.2 (`poc/live-perf3bm-atspi-wedged-widgets.txt`):**
   AT-SPI inspection of dom0 `:0` confirmed `qui-updates` and `qui-devices` wedged in `dialog.run()` displaying:
   `LimitOverrunError: Separator is not found, and chunk exceed the limit` at `qubesadmin/events/__init__.py`, line 192 (`value = (await reader.readuntil(b'\0'))[:-1]`).
2. **Standalone AF_UNIX socket before/after verification (`poc/verify_events_overrun.py`, `poc/verify_events_overrun.log`):**
   With a 24-entry `features-request` dictionary (`72,672` bytes, 42x below a 1,024-key cap) followed by `domain-start`:
   - Unpatched `release4.3` and `main`: `RESULT=CRASH exc_type=LimitOverrunError`.
   - Patched `release4.3` and `main`: `RESULT=CLEAN_EXIT events_delivered=['connection-established', 'features-request', 'domain-start']`.
   - Server filter (`qubes-core-admin` `release4.3` and `main`): `SERVER_FORWARDED_EVENTS=['features-request', 'domain-start']` before -> `['domain-start']` after.
3. **Upstream unit test suite (`poc/unit-test-before-after.log`, `qubesadmin.tests.events`):**
   - Unpatched `release4.3` and `main` with `TC_20_LargeEventTokens`: `FAILED (errors=3)`.
   - Patched `release4.3` (`18/18` tests) and `main` (`21/21` tests): `OK` (`exit=0`).

## Duplicate check

- Tracker advisories `01..65`: grep across `/srv/qubes-lab/tracker/` for `LimitOverrunError` and `qubesadmin/events` shows zero matches (only `qubes-app-linux-pdf-converter` had a `LimitOverrunError` note).
- Sibling lane `EXP-U7-01`: covers `qubesd` CPU stall at 20,000–60,000 keys in `qubes/api/misc.py` (`MAX_FEATURES_REQUEST = 1024`); it does not cover `qubesadmin/events/__init__.py` `readuntil(b'\0')` `LimitOverrunError`, which triggers at just 23 keys (`<= 1024`) and crashes dom0 desktop event clients.
