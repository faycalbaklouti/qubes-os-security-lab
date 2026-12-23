# Audit Summary — Chunk Q44-G-0160

- **Chunk:** `Q44-G-0160` (`r44`, class `G`, `G10 core-agent-linux`)
- **Files reviewed:**
  - `qubes-core-agent-linux/qubesagent/vmexec.py` (lines 1-59, 4 functions; identical in `r43`)
  - `qubes-core-agent-linux/qubesagent/xdg.py` (lines 1-148, 8 functions; identical in `r43`)
- **Exact model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0160 LEDGER.tsv` -> `OK Q44-G-0160 rows=12` (exit 0)

## Counts

| Metric | Count |
| --- | --- |
| Total functions | 12 |
| `clean` | 11 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High (0)
- None.

### Medium (1)
- **`LEAD Q44-G-0160-01`** (`qubes-core-agent-linux/qubesagent/xdg.py:96`): `launch()` activates `DBusActivatable=true` applications via `dbus.SessionBus()` (`proxy.Activate`) and, on fallback (`xdg.py:137`), via `Gio.DesktopAppInfo.launch_uris_as_manager()` on a `new_from_filename` launcher, which also activates over D-Bus. This causes `dbus-daemon`/`systemd --user` to spawn the application with the unmodified session environment, silently dropping `qubes.StartApp`'s `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` (and unset `XDG_DATA_HOME`/`GNOME_DESKTOP_SESSION_ID`) overrides for `service.app-dispvm.<app>` so untrusted files or URLs opened from that app open locally in the trusted AppVM instead of in a DisposableVM. New finding; present identically in `r43`.

### Low (0)
- None.

## Notable Non-Security Functional Bugs
- `xdg.py:100-102`: `service_id = launcher.get_id()[:-len('.desktop')]` raises `TypeError` when `make_launcher_from_entry()` creates a keyfile-backed `Gio.DesktopAppInfo` (`get_id() == None`) for any `DBusActivatable=true` desktop entry with an `/etc/qubes/applications/*.desktop.d/` dropin or launched by `qubes-session-autostart`.
- `xdg.py:99`: `dbus.SessionBus()` is outside the `try ... except dbus.DBusException` fallback block (`xdg.py:111-124`).
- `xdg.py:145`: `launcher.launch(files, None)` expects `Gio.File` objects rather than URI strings when `wait=False` (currently benign because `qubes-session-autostart` passes no files).
- `vmexec.py:14`: `re.match(r'^[a-zA-Z0-9._-]*$', part)` uses `$` instead of `\Z` (accepts trailing `\n` on direct CLI invocation, unreachable via qrexec).
