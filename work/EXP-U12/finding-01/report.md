# Finding 01: `qubes.OpenInVM` / `qubes-open` Executes `.desktop` Launchers in Default Xfce AppVMs

On default Qubes OS 4.3 Xfce qubes (`fedora-44-xfce` and `debian-13-xfce`), `qubes.OpenInVM` (and `/usr/bin/qubes-open`) executes `.desktop` launcher files directly instead of opening a document viewer, even when the caller passes `--view-only` (`chmod 0400`). Uppercase `.DESKTOP`, `.kdelnk`, and `.theme` files are classified as `application/x-desktop` and passed to `panel-desktop-handler.desktop` (`xfce4-panel --add=launcher %u`).

## Metadata

| Field | Value |
|---|---|
| **ID** | `EXP-U12-01` |
| **Severity** | `MEDIUM` (cross-qube execution across `qubes.OpenInVM` when allowed by user approval or policy) |
| **Component** | `QubesOS/qubes-core-agent-linux` (`qubes-rpc/qubes-open`, `qubesagent/xdg.py`) |
| **Shipped Version / Upstream Commits** | `qubes-core-agent-4.3.48-1.fc44.x86_64`, `exo-4.20.0-4.fc44.x86_64`, `xdg-utils-1.2.1-5.fc44.noarch`, `xfce4-panel-4.20.7-2.fc44.x86_64`; upstream `main` `573c5c057134b6966c2d507e671d7f55dfbd5e1b`, `release4.3` `e1cf5585c03149ec9e331983515b0431779f2da0` |
| **Affected Configuration** | **Default** Qubes OS 4.3.2 (`fedora-44-xfce` and `debian-13-xfce` AppVMs and DisposableVMs). `whonix-workstation-18` (LXQt `qtxdg-mat`) is not affected. |
| **Trust Boundary** | Untrusted sender AppVM -> target Linux AppVM (when user approves `qubes.OpenInVM * @anyvm @anyvm ask` expecting a document viewer, or under custom `allow` policy; note `qubes.VMShell` and `qubes.VMExec` are `@anyvm @anyvm deny` by default, and dom0 prompts for `qubes.OpenInVM` *before* the sender transmits the 256-byte filename header). |
| **Evidence Tier** | **Live bare-metal Qubes OS 4.3.2** (`Xen 4.19.6`, `KSM=0`, booted `fedora-44-xfce` AppVM graphical session) + `pytest` (`3/3`) & `shellcheck`. |
| **Duplicate Check** | New. Advisory 40 (`#11364` / `qubes-core-agent-windows#21`) covered Windows `ShellExecuteExW` only; `#11269` covers `pidwait -A -f "$1"` URL regex metacharacters only. |

## Root Cause

1. `/usr/bin/qubes-open` (`qubes-rpc/qubes-open:21-22`) sets `export DE=generic` before calling `xdg-open "$@"`. However, `qubes.OpenInVM.config` specifies `wait-for-session=1`, so `qrexec-fork-server` runs inside the Xfce session with `XDG_CURRENT_DESKTOP=XFCE`. In `/usr/bin/xdg-open` (`xdg-utils` 1.2.1), `detectDE()` checks `XDG_CURRENT_DESKTOP` *before* checking `$DE`, overwriting `DE=generic` with `DE=xfce` and invoking `/usr/bin/exo-open`.
2. In `/usr/bin/exo-open` (`exo-4.20.0`), any local path ending in `.desktop` enters `exo_open_launch_desktop_file()`, which calls `g_desktop_app_info_new_from_keyfile()` and `g_app_info_launch()` without checking executable permission bits (`0600` or `--view-only` `0400`) and without Xfce's untrusted-launcher checksum dialog.
3. Files with `.DESKTOP`, `.kdelnk`, or `.theme` suffixes bypass `exo-open`'s case-sensitive `.desktop` suffix check and fall through to GIO content-type dispatch (`application/x-desktop`), whose default handler in `fedora-44-xfce` and `debian-13-xfce` `/usr/share/applications/mimeinfo.cache` is `panel-desktop-handler.desktop` (`Exec=xfce4-panel --add=launcher %u`).

## Live Bare-Metal Verification (Before, After, and Regression Check)

Tested inside a live `fedora-44-xfce` AppVM (`qubes-core-agent-4.3.48-1.fc44.x86_64`, `KSM=0`, `XDG_CURRENT_DESKTOP=XFCE`, `DISPLAY=:0`) on bare-metal Qubes OS 4.3.2:

```text
[pre-f01] gio_info: uri: file:///tmp/u12-gio-_h10ybgc/report.kdelnk | ... | standard::content-type: application/x-desktop
[pre-f01] gio_mime: Default application for “application/x-desktop”: panel-desktop-handler.desktop
[pre-f01] OpenInVM(view-only-report.desktop) rc=0 marker_created=True
[post-f01] error_dialog_shown: 962 sh -c -- /usr/bin/zenity --error --text 'Unable to handle mimetype of the requested file (exit status: 256)!' > /dev/null 2>&1 </dev/null
[post-f01] OpenInVM(view-only-report.desktop) marker_created=False zenity_error_dialog=True
[post-f01] qubes-open(TEST.DESKTOP) rc=1 stderr='qubes-open: refusing to open desktop launcher: /tmp/u12-post-fmb9kdos/TEST.DESKTOP'
[post-f01] qubes-open(panel.kdelnk) rc=1 stderr='qubes-open: refusing to open desktop launcher: /tmp/u12-post-fmb9kdos/panel.kdelnk'
[post-f01-regression] viewer_process: 1029 /usr/bin/geany /tmp/untrusted-5W587W/hello.txt
```

## Minimal Maintainer-View Fix

Add `is_desktop_launcher()` to `qubesagent/xdg.py` (using `Gio.File.new_for_commandline_arg`, `os.path.realpath`, case-insensitive `.desktop`/`.kdelnk`/`.theme` suffix checks, and `Gio.content_type_is_a(..., 'application/x-desktop')`) and check arguments via `python3 -P -m qubesagent.xdg --refuse-desktop-launcher "$@"` in `qubes-rpc/qubes-open` before `xdg-open`, preserving `XDG_CURRENT_DESKTOP` so normal Xfce/KDE/GNOME document associations do not regress.
