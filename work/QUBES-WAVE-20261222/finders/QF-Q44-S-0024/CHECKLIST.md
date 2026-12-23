# Bug-Class Security Sweep Checklist — Chunk Q44-S-0024

Chunk: `Q44-S-0024` (`r44`, class `S`, 188 lines, 12 functions)
Files:
- `qubes-core-agent-linux/app-menu/qubes-run-alacritty` (lines 1-4)
- `qubes-core-agent-linux/app-menu/qubes-run-gnome-console` (lines 1-11)
- `qubes-core-agent-linux/app-menu/qubes-run-gnome-terminal` (lines 1-11)
- `qubes-core-agent-linux/app-menu/qubes-run-terminal` (lines 1-41)
- `qubes-core-agent-linux/app-menu/qubes-session-autostart` (lines 1-112)
- `qubes-core-agent-linux/app-menu/qubes-trigger-sync-appmenus.sh` (lines 1-9)

All six files are byte-for-byte identical between `r43` and `r44` (`diff -u` returned 0 on all six; confirmed in `r43-delta.tsv`). All six are installed in guest VMs by `qubes-core-agent-linux/app-menu/Makefile:11-19`, `rpm_spec/core-agent.spec.in:1031-1046`, and `debian/qubes-core-agent.install:151-191`.

---

## a. C memory & integer safety
- **Checked:** All 6 chunk files (`qubes-run-alacritty:1-4`, `qubes-run-gnome-console:1-11`, `qubes-run-gnome-terminal:1-11`, `qubes-run-terminal:1-41`, `qubes-session-autostart:1-112`, `qubes-trigger-sync-appmenus.sh:1-9`).
- **Result:** Clean (not applicable — five POSIX/Bash shell scripts and one Python 3 script; no C code, manual memory management, pointer arithmetic, or vchan/socket partial I/O in this chunk).

## b. Shared memory & double-fetch
- **Checked:** QubesDB reads triggered by this chunk:
  - `qubes-trigger-sync-appmenus.sh:5,7` -> `init/functions:120-122` (`is_updateable` reads `/qubes-vm-updateable` once via `qubesdb-read`).
  - `qubes-session-autostart:108-109` receives `environments` on `sys.argv[1:]` from `/usr/bin/qubes-session:65` (which reads dom0-written `/qubes-vm-type` and `/qubes-vm-updateable`).
  - No X11 SHM, Xen grant pages, or guest-writable shared memory reads exist in any of the 6 files.
- **Result:** Clean. All QubesDB keys read here are written by higher-trust dom0 (`qubes-core-admin/qubes/vm/qubesvm.py:3285`, `qubes/ext/r3compatibility.py:59`) and consumed inside the lower-trust guest VM.

## c. Path, filename & filesystem safety
- **Checked:**
  - `qubes-session-autostart:34,37-41` (`check_file_existence`): inspects `os.path.isabs(path)` and checks `os.path.exists(path)` or `os.path.exists(os.path.join(xdg.BaseDirectory.xdg_config_home, path))` for `AutostartCondition=(if|unless)-exists <path>`.
  - `qubes-session-autostart:73-101` (`process_autostart`): iterates `xdg.BaseDirectory.load_config_paths('autostart')`, joins `os.path.join(path, entry_name)`, checks `if not path.startswith(xdg.BaseDirectory.xdg_config_home):`, and loads drop-ins from `QUBES_XDG_CONFIG_DROPINS = '/etc/qubes/autostart'` via `qubesagent.xdg.find_dropins` (which uses `os.path.basename(filename) + '.d'` at `qubesagent/xdg.py:16-18`).
  - `qubes-trigger-sync-appmenus.sh:5,8`: uses hardcoded root-owned absolute paths (`/usr/lib/qubes/init/functions`, `/usr/lib/qubes/qrexec-client-vm`, `/etc/qubes-rpc/qubes.GetAppmenus`).
  - `qubes-run-alacritty:4`, `qubes-run-gnome-console:8-10`, `qubes-run-gnome-terminal:8-10`, `qubes-run-terminal:5-38`: create no temporary files and touch no attacker-controlled paths.
- **Result:** Clean against the Qubes cross-boundary threat model. No untrusted peer qube, USBVM, NetVM, or stubdom can write into a victim VM's `/etc/xdg/autostart`, `/etc/qubes/autostart`, or `~/.config/autostart` (`qubes.Filecopy` unpacks to `~/QubesIncoming/<vm>/`, `qubes.OpenInVM` unpacks to `/tmp/dispXXXX/`).
- **Non-security intra-VM observations:**
  - `qubes-session-autostart:93` uses string prefix `path.startswith(xdg.BaseDirectory.xdg_config_home)` instead of a path-boundary check (`os.path.commonpath` or equality with `os.path.join(xdg_config_home, 'autostart')`), which could misclassify a sibling directory sharing a prefix if added locally to `XDG_CONFIG_DIRS`.
  - `qubes-session-autostart:37-41,57` does not `.strip()` `search.group(2)`, so trailing whitespace in an `AutostartCondition` entry would fail `os.path.exists`.

## d. Protocol framing & escaping
- **Checked:**
  - `qubes-session-autostart:56-61`: parses `AutostartCondition` via `pyxdg` `entry.get('AutostartCondition', list=True)` and regex `^\s*(if|unless)-exists (.*)`; desktop entries are then serialized via `qubesagent.xdg.ini_to_string()` -> `GLib.KeyFile.load_from_bytes()` inside `launch(entry, wait=False)` (`qubes-session-autostart:101`). Only local VM autostart `.desktop` files and `/etc/qubes/autostart` drop-ins are parsed.
  - `qubes-trigger-sync-appmenus.sh:8`: launches `qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus`. The VM-side script formats no protocol lines itself; dom0's parser and sanitizer live in `qubes-desktop-linux-common/qubesappmenus/receive.py` (outside this chunk).
  - `qubes-run-gnome-console:8` and `qubes-run-gnome-terminal:8`: match `--help` / `--help-terminal-options` stdout in POSIX `case` against glob `*--wait\ *` (no regex/eval/shell injection).
- **Result:** Clean. No cross-boundary untrusted data enters any parser, formatter, or escaping routine in this chunk.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `qubes-run-alacritty:4`: `alacritty msg create-window || exec alacritty` — zero variable expansions, zero `$@` usage, no `eval`.
  - `qubes-run-gnome-console:8-11`: `case "$(kgx --help)" in *--wait\ *) exec kgx --wait "$@" ;; *) exec kgx "$@" ;; esac` — command substitution and `"$@"` are double-quoted; called with zero args from `qubes-run-terminal:21,28,37` (and `qubes.StartApp+qubes-run-terminal` passes zero args).
  - `qubes-run-gnome-terminal:8-11`: `case "$(gnome-terminal --help-terminal-options)" in *--wait\ *) exec gnome-terminal --wait "$@" ;; *) exec gnome-terminal "$@" ;; esac` — command substitution and `"$@"` are double-quoted; called with zero args from `applications-dropins/org.gnome.Terminal.desktop:2` and `qubes-run-terminal:20,28,37`.
  - `qubes-run-terminal:3-41`: `set -eu` at `:3`; all parameter expansions quoted (`"$1"` at `:6,10,11,16,19,20`, `"${TERMINAL:-}"` at `:25`, `"${TERMINAL}"` at `:26`, `"$terminal"` at `:27,28,36,37`); positional arguments and stdin ignored; `reassign_term` uses exact literal `case` matching (`gnome-terminal|alacritty`, `kgx`). Verified in `qubes-core-qrexec/agent/qrexec-agent.c:258-281` and `qubes-core-qrexec/libqrexec/exec.c:139-214` that qrexec only sets `QREXEC_*` plus target PAM env (`HOME`, `SHELL`, `USER`, `LOGNAME`, `QREXEC_AGENT_PID`) and never forwards `TERMINAL` or `PATH` from a peer qube.
  - `qubes-trigger-sync-appmenus.sh:5-9`: sources fixed path `/usr/lib/qubes/init/functions`, calls `is_updateable` (`[ "$(qubesdb-read /qubes-vm-updateable)" = "True" ]` at `init/functions:121`), and calls `qrexec-client-vm` with three literal arguments; verified in `qubes-core-qrexec/agent/qrexec-client-vm.c:323-330` that `qrexec-client-vm` redirects child fds 0/1 to the qrexec channel and uses `execv` (not shell).
  - `qubes-session-autostart:101`: launches local `.desktop` entries via `qubesagent.xdg.launch(entry, wait=False)` (`Gio.DesktopAppInfo.launch`, no `shell=True`).
- **Result:** Clean against the cross-boundary threat model.
- **Non-security intra-VM observation:** `qubes-run-terminal:6` (`command -v "$1"`) and `:11` (`exec "$1"`) lack `--` option terminators, so a locally set `TERMINAL` starting with `-` (e.g., `-c` or `-x`) is parsed as an option to `command`/`exec`; this is strictly intra-VM because `TERMINAL` is never attacker-controlled across a trust boundary.

## f. Policy, authorization & state machine
- **Checked:**
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy:59-60`: `qubes.StartApp * @anyvm @dispvm allow` (creating VM already has `qubes.VMShell`/`qubes.VMExec` allow on its own DispVM) and `qubes.StartApp * @anyvm @anyvm ask` (requires dom0 user approval); `qubes.StartApp` passes zero file args to `qubesagent.xdg.launch`.
  - `90-default.policy:64`: `qubes.SyncAppMenus * @anyvm dom0 allow`; `qubes-trigger-sync-appmenus.sh:7-8` runs inside the guest and is only a client-side trigger (`is_updateable` is a convenience gate, not a security boundary; dom0 validation happens in `qubes-desktop-linux-common/qubesappmenus/receive.py`).
  - `qubes.PostInstall` has no allow rule in `90-default.policy` (default deny for peer qubes; invoked locally by package manager hooks or from dom0).
  - `qubes-session-autostart:44-67` (`entry_should_be_started`) & `:70-106` (`process_autostart`): evaluates `Hidden`, `AutostartCondition`, `OnlyShowIn`, and `NotShowIn` during guest session start. In GuiVMs (`qsvc guivm-gui-agent`), `/usr/bin/qubes-session:28-36` exits early via `$XSESSION` without invoking `qubes-session-autostart`.
- **Result:** Clean against the cross-boundary threat model.
- **Non-security intra-VM observations:**
  - `qubes-session-autostart:63-66`: `if entry.getOnlyShowIn(): return ...` returns before checking `if entry.getNotShowIn():`. If a desktop entry + drop-in merge ends up with both `OnlyShowIn` (matching `environments`) and `NotShowIn` (also matching `environments`), `NotShowIn` is ignored.
  - `qubes-session-autostart:83-88`: `os.listdir(path)` does not filter for `.desktop` files, and `processed_entries[entry_name] = True` runs before `DesktopEntry(entry_path)` parsing, so an invalid or unreadable file in `~/.config/autostart` shadows `/etc/xdg/autostart/<entry_name>`.

## g. Network & firewall
- **Checked:** All 6 files in `Q44-S-0024`.
- **Result:** Clean (not applicable — no network sockets, nftables/iptables rules, routing, DNS, or proxy logic in this chunk).

## h. Error paths & resource exhaustion
- **Checked:**
  - `qubes-run-alacritty:4`: if `alacritty msg create-window` fails, falls back to `exec alacritty`; no loops or leaks.
  - `qubes-run-gnome-console:8-11` and `qubes-run-gnome-terminal:8-11`: bounded single probe (`--help` / `--help-terminal-options`) followed by `exec`.
  - `qubes-run-terminal:3,25-41`: `set -eu`; bounded loop over 22 hardcoded terminal names, exits 1 with message on stderr if none found.
  - `qubes-session-autostart:74-81,90-106`: wraps `os.listdir` and per-entry loading/launching in `try/except Exception` so one malformed local autostart entry does not abort the session autostart loop. (Intra-VM note: `launch(entry, wait=False)` passes a `DesktopEntry` object whose `Gio.DesktopAppInfo.new_from_keyfile` has `get_id() == None`, causing `qubesagent/xdg.py:101` to raise `TypeError` for `DBusActivatable=true` autostart entries, which is caught at `qubes-session-autostart:102`; root cause is in `qubesagent/xdg.py`, outside this chunk, and is functional/intra-VM.)
  - `qubes-trigger-sync-appmenus.sh:5-9`: single conditional `qrexec-client-vm` call, no loops or unbounded state.
- **Result:** Clean. No cross-boundary DoS, leak, or partial-state corruption path.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for all 6 filenames, `app-menu/`, `qubes.SyncAppMenus`, `qubes.GetAppmenus`, `qubes.StartApp`, `autostart-dropins`, and `applications-dropins`, plus ran `qubesidx.py similar` and `qubesidx.py query`.
- **Findings from history:**
  - No historical QSB or advisory targets any of the 6 files in `Q44-S-0024`.
  - Related entries in `history.tsv` all concern adjacent components outside this chunk:
    - `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` (long app IDs in `qubes-rpc/qubes.StartApp` and preloaded DispVM firewall, not `app-menu/*`).
    - `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling` (`qubes.GetAppmenus` / dom0 update error handling, not `qubes-trigger-sync-appmenus.sh`).
    - `ADV:21-LOW-dom0-appicons-path-traversal` (dom0 `qubes-desktop-linux-common` icon handling, not `app-menu/*`).
    - `AUDIT:entry-points-2026-12-17` (entry-point inventory noting `qubes.SyncAppMenus` on the dom0 side).
    - Prior tracker PR `QubesOS/qubes-core-agent-linux#707` added a test invoking `app-menu/qubes-session-autostart` for a `print-applet.desktop` autostart drop-in (`[perf:low]`, non-security).
- **Result:** Clean; no unfixed QSB sibling variants exist in `Q44-S-0024`.
