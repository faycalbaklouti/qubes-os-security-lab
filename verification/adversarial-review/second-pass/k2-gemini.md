# Independent Adversarial Verification — Cluster K2 (`XSW-05`, `XSW-06`)

## Verdict Table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| XSW-05 | Y (`qubes-core-agent-linux`: `qubes-rpc/qubes.StartApp:24@573c5c0`; `qubes-core-qubesdb`: `python/qubesdb.c:104@0e21ba3`; `qubes-core-admin`: `qubes/ext/services.py:79,96-103@afb1946`) | Yes (`qubes-core-agent-4.3.48-1.fc44` / `v4.3.30+` (`v4.3.40@1d6523c`); `qubes-db-4.3.3-1` / `v4.3.3@dbe8693`; `qubes-core-dom0-4.3.53-1.fc41` / `v4.3.44@a5f6f33`) | Untrusted file/URL delivered to user in an AppVM where admin manually enabled experimental custom service `service.app-dispvm.<id>` on a non-default native (non-Flatpak, non-DBusActivatable) app with `.desktop` ID > 37 chars | No (off by default, no GUI preset, documented as experimental, and zero user-facing `.desktop` IDs in default Fedora/Debian templates exceed 37 chars; Flatpak apps ignore host `XDG_DATA_DIRS` anyway) | LIVE-PARTIAL (only `qubesdb.read` return type + static `sed` checked live; `pytest` mock harness) | CLEAN (`qubes-core-agent-linux.patch` `a36974c`: minimal 1-line `.encode()` fix, handles `None`, passes tests) | MOVE-OUT-OF-QSB (to `advisories/02-outside-threat-model-worth-fixing/`) | LOW | Real `bytes == str` bug silently skips `xdg-override` for >37-char app IDs, but requires a rare experimental custom configuration with non-default native software and was overstated as live-proven and Flatpak-applicable. |
| XSW-06 | Y (`qubes-core-admin`: `qubes/vm/dispvm.py:411,421,570-608@afb1946`; `qubes/vm/mix/dvmtemplate.py:162-180,357-372,757-800@afb1946`) | Yes (`qubes-core-dom0-4.3.53-1.fc41` / `R4.3.0@3237afe`..`v4.3.44@a5f6f33` at `dispvm.py:449-481`) | Untrusted payload executing inside one of the 1–2 already-preloaded DispVMs right after admin tightens `qvm-firewall` or edits `qvm-tags` in place on `default-dvm` (without changing `netvm` or restarting `default-dvm`) | Yes (Anaconda + `disposable-preload.sls` enable `dom0` `preload-dispvm-max=1..2` by default on >=15 GB RAM systems) | HARNESS (zero live commands despite advisory header claiming live verification; `SimpleNamespace` unit mock only) | PARTIAL / NEEDS-WORK (`qubes-core-admin.patch` `8a21666`: catches `firewall.rules` and common tags at `request_preload()`, but lacks `firewall-changed`/`domain-tag-*` refresh handlers, omits `relayvm-`/`tag-created-vm-with` auto-tags, misses `features` drift, and `WORKAROUNDS.md:436` is a no-op under global `dom0` preload) | DOWNGRADE | MEDIUM | Real default-enabled Qubes 4.3 firewall/tag sync gap on preloaded DispVMs, but bounded to at most 1–2 pre-existing preloaded instances after an in-place firewall/tag edit (`netvm=None` already invalidates preloads), unverified live, with an incomplete patch and broken workaround. |

## Per-Claim Notes

### XSW-05
- **Upstream HEAD & installed tags:** `qubes-core-agent-linux` `qubes-rpc/qubes.StartApp:24@573c5c0` (unchanged since `06fd5a0` / `v4.3.30`, `v4.3.40@1d6523c`, and installed `qubes-core-agent-4.3.48-1.fc44`): `if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:` — always `False` in Python 3 because `qubes-core-qubesdb` `python/qubesdb.c:104@0e21ba3` (`v4.3.3@dbe8693`, installed `4.3.3-1`) returns `PyBytes_FromStringAndSize(value, value_len)`.
- **No fallback for >37-char IDs:** `qubes-core-admin` `qubes/ext/services.py:79,96-103,169@afb1946` (`v4.3.44@a5f6f33`, installed `4.3.53-1`) writes `/hash-app-dispvm/{app_hash}` and skips `/qubes-service/app-dispvm.<app>` when `len(service) > 48` (`len(app) > 37`), while `qubes.StartApp:28@573c5c0` gates the legacy read on `len(arg) <= 37`.
- **Lost override & user experience:** `force_open_dvm` stays `False`, skipping `qubes.StartApp:33-38@573c5c0` (`del os.environ['XDG_DATA_HOME']`, `os.environ['XDG_DATA_DIRS'] = '/usr/share/qubes/xdg-override'`), where `misc/applications/qvm-edit-in-dvm.desktop:8` + `misc/mime/packages/qubes-os.org.xml:65-71` catch `?*` and `http(s)` via `qvm-open-in-dvm`. Files/URLs open locally inside the parent AppVM without error.
- **Why `MOVE-OUT-OF-QSB` (`LOW`):** (1) `service.app-dispvm.*` is off by default, has no dedicated GUI toggle (`qubesmanager/settings.py:1860,1894` requires typing a custom service name), and Qubes docs explicitly label it *"somewhat experimental ... may fail to work with some applications"*; (2) **zero** user-facing `.desktop` IDs in default `fedora-44-xfce` or Debian/Whonix templates exceed 37 chars (`org.mozilla.firefox`=19, `net.thunderbird.Thunderbird`=27, `io.element.Element`=18); (3) the advisory's Flatpak claim is false (`flatpak` is not installed in `fedora-44-xfce`, and Flatpak apps bypass host `XDG_DATA_DIRS` via `bwrap` + `xdg-desktop-portal` anyway).
- **Evidence & patch:** Published live output only checked `type(q.read("/name"))` and `sed` (`LIVE-PARTIAL` + `HARNESS` mock test, not `LIVE-E2E`). Patch `qubes-core-agent-linux.patch` (`a36974c`, `== arg.encode()`) is minimal, handles `None` safely, and passes `pytest` + `test_xdg.py`.

### XSW-06
- **Upstream HEAD & installed tags:** `qubes-core-admin` `qubes/vm/dispvm.py:411,421@afb1946` clones `template.firewall` and `template.tags` in `DispVM.__init__` at preload creation (`domain-pre-spawn` pushes QubesDB rules to `sys-firewall` at `qubes/vm/mix/net.py:765-774@afb1946`), while `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py:570-608@afb1946`, `449-481@a5f6f33` in `v4.3.44`, installed `qubes-core-dom0-4.3.53-1.fc41`) checks only `private` size, `ephemeral-storage`, `vol.is_outdated()`, and `property_dict()`.
- **No refresh or copy-on-use:** `DVMTemplateMixin` (`qubes/vm/mix/dvmtemplate.py:162-180,357-372,757-800@afb1946`) registers no handlers for `firewall-changed` (`qubes/firewall.py:552`) or `domain-tag-add/delete:*` (`qubes/vm/__init__.py:217,222`), and `use_preload()` (`qubes/vm/dispvm.py:1069-1103@afb1946`) never re-clones `firewall` or `tags`.
- **Default-on in 4.3, but bounded scope (`DOWNGRADE` `HIGH` -> `MEDIUM`):** `qubes-anaconda-addon` (`utils.py:185-194`, `gui/spokes/qubes_os.py:623`) and `disposable-preload.sls:27-53` enable `dom0` `preload-dispvm-max=1` (>=15 GB RAM) or `2` (>=32 GB RAM) by default. However, disconnecting `default-dvm` via `netvm=None` *already* invalidates preloads via `property_dict()` (`qubes/tests/vm/dispvm.py:994-999`); the bug affects at most the 1–2 pre-existing preloaded DispVMs after an in-place `qvm-firewall`/`qvm-tags` edit on an already-preloaded `dvm_template`.
- **Evidence & patch defects:** Published evidence is `HARNESS` only (zero live commands; `SimpleNamespace` mocks, despite header claiming live verification). Patch `qubes-core-admin.patch` (`8a21666`) detects `firewall.rules` and common tag drift at `request_preload()` (`32/32` `dispvm` tests pass), **but is incomplete**: (1) no `firewall-changed`/`domain-tag-*` handlers call `refresh_outdated_preload()`, leaving stale rules in `sys-firewall` while paused and forcing cold-boot fallback on next launch; (2) `ignored_prefixes` omits `"relayvm-"` (`qubes/ext/admin.py:39`) and `tag-created-vm-with` (`qubes/ext/admin.py:217`); (3) non-`ephemeral-storage` `features` drift (`dispvm.py:412-420`) remains unchecked; (4) `WORKAROUNDS.md:436` (`qvm-features default-dvm preload-dispvm-max 0`) is a **no-op** under default global `dom0` preload (`dvmtemplate.py:215,265`: `if self.is_global_preload_set(): return`).

## PoC recipes for the live lab

### Recipe 1: `XSW-05` (`qubes.StartApp` >37-char `.desktop` ID `xdg-override` bypass)

Note: In the current lab snapshot (`dom0-prefs-features.txt`), `default_dispvm` is `None`; set `personal`'s `default_dispvm` to `default-dvm` first so `qvm-open-in-dvm` has a valid target.

1. **Setup in `dom0`:**
   ```bash
   qvm-prefs personal default_dispvm default-dvm
   LONG_ID="org.example.longtest.application.viewer38"   # 41 chars (> 37)
   qvm-service personal "app-dispvm.$LONG_ID" -e
   ```
2. **Setup benign `.desktop` test app in `personal` (queries effective default handler for `text/plain` via GIO/XDG):**
   ```bash
   qvm-run -p personal 'cat > /tmp/check_handler.py << "EOF"
   #!/usr/bin/env python3
   import os, pathlib
   from gi.repository import Gio
   info = Gio.AppInfo.get_default_for_type("text/plain", False)
   lines = [
       "XDG_DATA_DIRS=" + str(os.environ.get("XDG_DATA_DIRS")),
       "HANDLER=" + str(info.get_id() if info else None),
   ]
   pathlib.Path("/tmp/xsw05-result.txt").write_text("\n".join(lines) + "\n")
   EOF
   chmod +x /tmp/check_handler.py
   sudo tee /usr/share/applications/org.example.longtest.application.viewer38.desktop >/dev/null << "EOF"
   [Desktop Entry]
   Type=Application
   Name=Long ID XDG Handler Probe
   Exec=/tmp/check_handler.py
   EOF'
   ```
3. **Trigger & observe binary outcome:**
   ```bash
   # In dom0:
   qvm-run -p --service personal qubes.StartApp+org.example.longtest.application.viewer38
   qvm-run -p personal 'cat /tmp/xsw05-result.txt'
   ```
   - **Before fix (vulnerable):** `XDG_DATA_DIRS` lacks `/usr/share/qubes/xdg-override` and `HANDLER=org.xfce.mousepad.desktop` (or local editor — opens inside `personal`).
   - **After applying `qubes.StartApp:24` `== arg.encode()` fix:** `XDG_DATA_DIRS=/usr/share/qubes/xdg-override` and `HANDLER=qvm-edit-in-dvm.desktop` (routes opens to a DisposableVM via `/usr/bin/qvm-open-in-dvm`).
4. **Cleanup in `personal` & `dom0`:**
   ```bash
   qvm-run -p -u root personal 'rm -f /usr/share/applications/org.example.longtest.application.viewer38.desktop /tmp/check_handler.py /tmp/xsw05-result.txt'
   qvm-service personal app-dispvm.org.example.longtest.application.viewer38 -D
   ```

### Recipe 2: `XSW-06` (Stale `qvm-firewall` rules & tags on preloaded `DispVM`s)

Note: Ensure `qubes-prefs default_dispvm default-dvm` and `qvm-prefs default-dvm netvm sys-firewall` are set so `dom0`'s `preload-dispvm-max=2` populates preloaded `dispXXXX` qubes attached to `sys-firewall`.

1. **Ensure at least one preloaded `DispVM` exists in `dom0`:**
   ```bash
   qubes-prefs default_dispvm default-dvm
   qvm-prefs default-dvm netvm sys-firewall
   qvm-firewall default-dvm reset   # default: accept all
   /usr/lib/qubes/preload-dispvm
   PRELOADED=$(qvm-features default-dvm preload-dispvm | awk '{print $1}')
   echo "Preloaded DispVM: $PRELOADED"
   ```
2. **Tighten `default-dvm` firewall to `drop` all traffic and add a policy tag in `dom0`:**
   ```bash
   qvm-firewall default-dvm del --rule-no 0
   qvm-firewall default-dvm add drop
   qvm-tags default-dvm add restricted-dvm-tag
   ```
3. **Consume a DisposableVM from `personal` (`@dispvm:default-dvm`) and inspect enforced firewall & tags:**
   ```bash
   qvm-run -p --dispvm=default-dvm -- 'sh -c "qubesdb-read /name; sleep 20"' &
   sleep 3
   ACTIVE_DISP=$(qvm-ls --running --raw-list | grep '^disp' | head -n1)
   qvm-firewall "$ACTIVE_DISP" list
   qvm-tags "$ACTIVE_DISP"
   DISP_IP=$(qvm-prefs "$ACTIVE_DISP" ip)
   qvm-run -p sys-firewall "qubesdb-multiread /qubes-firewall/$DISP_IP/"
   wait
   ```
   - **Before fix (vulnerable):** `ACTIVE_DISP` is `$PRELOADED`; `qvm-firewall "$ACTIVE_DISP" list` and `sys-firewall` QubesDB show `0000 = action=accept` (unrestricted) and `qvm-tags "$ACTIVE_DISP"` lacks `restricted-dvm-tag`.
   - **After fix (`qubes-core-admin.patch`):** `request_preload()` discards `$PRELOADED` as outdated (`firewall: rules`), spawns a fresh `dispYYYY` whose `qvm-firewall` and `sys-firewall` QubesDB enforce `0000 = action=drop` and whose tags include `restricted-dvm-tag`.
4. **Cleanup in `dom0`:**
   ```bash
   qvm-tags default-dvm del restricted-dvm-tag
   qvm-firewall default-dvm reset
   qvm-features dom0 preload-dispvm-max 0 && sleep 3 && qvm-features dom0 preload-dispvm-max 2
   ```

## New issues noticed

1. **Published Workaround #8 (`advisories/WORKAROUNDS.md:436`) is a complete no-op on default Qubes 4.3 installations (Source-PROVEN; live CLI `UNVERIFIED`):**
   Workaround #8 instructs admins to flush stale preloads via `qvm-features default-dvm preload-dispvm-max 0 && sleep 2 && qvm-features -D default-dvm preload-dispvm-max`. However, on default Qubes 4.3 installs (`qubes-prefs default_dispvm == default-dvm` and `dom0` feature `preload-dispvm-max` set globally), `DVMTemplateMixin.is_global_preload_set()` (`qubes-core-admin:qubes/vm/mix/dvmtemplate.py:686-699@afb1946`) returns `True`, causing both `on_feature_set_preload_dispvm_max` (`dvmtemplate.py:265-266`) and `on_feature_delete_preload_dispvm_max` (`dvmtemplate.py:215-216`) to `return` immediately without removing any preloaded DispVMs. Flushing global preloads requires toggling `qvm-features dom0 preload-dispvm-max 0` (not `default-dvm`).
2. **Preloaded `DispVM`s still ignore non-`ephemeral-storage` `features` drift and `relayvm-` / `tag-created-vm-with` auto-tags even after `qubes-core-admin.patch` (PROVEN in `TC_00_DispVM` scratch harness):**
   `DispVM.__init__` (`qubes/vm/dispvm.py:412-420@afb1946`) copies `template.features` (e.g. `service.*`, `service.app-dispvm.*`, `vm-config.*`, `net.fake-*`) at preload creation time, but `is_preload_outdated()` still checks only `ephemeral-storage` (`dispvm.py:585`). In addition, `qubes-core-admin.patch` sets `ignored_prefixes = ("created-by-", "guivm-", "audiovm-")`, omitting `"relayvm-"` (`qubes/ext/admin.py:39`) and tags injected by `dom0` `tag-created-vm-with` (`qubes/ext/admin.py:217-219`), and registers no `firewall-changed` / `domain-tag-*` handlers to call `refresh_outdated_preload()`.
3. **`DBusActivatable=true` native apps and Flatpak apps bypass `service.app-dispvm.*` (`XDG_DATA_DIRS`) even for short (`<= 37` char) app IDs (`UNVERIFIED` live; source-identified):**
   In `qubes-core-agent-linux:qubesagent/xdg.py:96-129@573c5c0`, when a `.desktop` file sets `DBusActivatable=true`, `launch()` invokes `org.freedesktop.Application.Activate` over `dbus.SessionBus()` rather than spawning a child process, so `dbus-daemon`/`systemd --user` starts the application with the session's normal `XDG_DATA_DIRS`, ignoring `qubes.StartApp:38`. Flatpak apps similarly override `XDG_DATA_DIRS` inside `bwrap` and route `OpenURI` via `xdg-desktop-portal.service`.
4. **Expiring firewall rules (`expire=...`) cloned onto `DispVM`s never arm `_expire_rules()` (`UNVERIFIED` live; source-identified):**
   `DispVM.__init__` (`qubes-core-admin:qubes/vm/dispvm.py:411@afb1946`) calls `self.firewall.clone(template.firewall)` without `self.firewall.save()`, so `loop.call_later(..., self._expire_rules)` (`qubes/firewall.py:554-560@afb1946`) is armed only on `template.firewall`. Any `DispVM` (or preloaded `DispVM` consumed before rule expiry) keeps the temporary allow rule active in `sys-firewall` after it expires on `default-dvm`.

VERDICT_FILE_COMPLETE
