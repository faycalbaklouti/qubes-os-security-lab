# Saturation Audit Lane S4 — Full Repository Coverage Ledger

- **Lane:** S4 (`dom0` & VM Window Managers, Lockscreens, X11 Stack, and Desktop GUI)
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/lane-s4/`
- **Date:** 2026-12-04
- **Assigned Repositories:** 23 / 23 audited (100% file and branch coverage on top of verified patch baseline)
- **Outcome:** 12 repositories confirmed clean on top of baseline; 11 repositories patched with 22 `git format-patch` deliverables (`patches/*.patch`) and 11 deterministic pre-fix FAIL -> post-fix PASS unit QA logs (`logs/*.log`).

---

## 1. Baseline Patches Accounted For (Zero Duplicate Findings)

All repositories were audited **on top of** the verified patch baseline in `/srv/qubes-lab/tracker/patches/` so previously fixed issues were excluded:

| Repository | Baseline Patch(es) Applied Before Audit |
|---|---|
| `qubes-gui-daemon` | `verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-{main,r43}.patch`, `11330a-qubes-gui-daemon-cmdline-prop-{main,r43}.patch`, `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch`, `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch`, `w2-5-05-qubes-gui-daemon-clipboard-clear-{main,r43}.patch`, `verified/xen-qemu/11326e-qubes-gui-daemon-double-buffer.patch` |
| `qubes-gui-agent-linux` | `verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-{main,r43}.patch`, `verified/frontiers/qubes-gui-agent-linux-pipewire-{main,r43}.patch` |
| `qubes-desktop-linux-common` | `verified/core-python/11324-qubes-desktop-linux-common-portal-vmname-escape-{main,r43}.patch` |
| `qubes-desktop-linux-manager` | `qubes-desktop-linux-manager.patch` (device widget / attachment `long_name` / decorator / device agent escaping) |
| `qubes-manager` | `verified/frontiers/qubes-manager-{main,r43}.patch` (`backup.py`, `firewall.py`, `qvm_template_gui.py`, `restore.py`, `settings.py`, `utils.py` rich-text helpers) |
| `qubes-notification-proxy` | `verified/frontiers/qubes-notification-proxy-{main,r43}.patch` |
| `qubes-app-linux-input-proxy` | `verified/frontiers/qubes-app-linux-input-proxy-main.patch` |
| `qubes-video-companion` | `verified/frontiers/qubes-video-companion-main.patch` (`core3ext`, `sender/webcam.py`, `receiver/receiver.py`) |

---

## 2. Complete 23-Repository Audit Ledger

| # | Repository | Branches & Commit SHAs Audited | Files | Key Surfaces / Patches / Tarballs Inspected | Status |
|---:|---|---|---:|---|---|
| 1 | `qubes-desktop-linux-i3` | `main`: `40bb085eec2b`<br>`release4.3`: `40bb085eec2b` | 30 | `0001-Show-qubes-domain-in-configurable-colored-borders.patch` applied to SHA-512-verified `i3-4.25.1.tar.xz` (`src/window.c`, `src/x.c`, `src/config_directives.c`, `parser-specs/config.spec`, `include/config_directives.h`), `i3.spec.in`, `series-debian.conf` | **PATCHED (`S4-01`)** |
| 2 | `qubes-desktop-linux-i3-settings-qubes` | `main`: `b05cbb7ca34e`<br>`release4.3`: `b05cbb7ca34e` | 26 | `qubes-i3-sensible-terminal`, `qubes-i3status.py`, `i3-qubes.conf`, `qubes-i3-xdg-autostart`, spec/debian packaging | **PATCHED (`S4-02`)** |
| 3 | `qubes-desktop-linux-xfce4-xfwm4` | `main`: `4ff19c6e6061`<br>`release4.3`: `490878588017`<br>`xfce-4.20`: `d8394054dec5`<br>`xfce-4.16`: `e9017756a683` | 37 | All Qubes patches (`0001`..`0009`, including `0003-qubes-decoration.patch`) applied to SHA-512-verified `xfwm4-4.18.0.tar.bz2` & `xfwm4-4.20.0.tar.bz2` (`src/client.c`, `src/frame.c`, `src/settings.c`, `src/screen.c`, `src/display.c`, `src/events.c`), `xfwm4.spec.in`, `series-debian.conf` | **PATCHED (`S4-03`)** |
| 4 | `qubes-desktop-linux-awesome` | `main`: `8a1a7933c844`<br>`release4.3`: `8a1a7933c844` | 17 | `qubes.lua.in`, `rc.lua.qubes`, `0001`..`0003` patches against SHA-512-verified `awesome-4.3.tar.xz`, `awesome.spec.in` | **PATCHED (`S4-04`)** |
| 5 | `qubes-desktop-linux-kde` | `main`: `1d5bd00adbcf`<br>`release4.3`: `444b1e1ee2f6` | 33 | `kwin` decoration scripts/configs, Breeze/Qubes color schemes, X11 session wrappers, RPM/Debian packaging | **CLEAN** |
| 6 | `qubes-desktop-linux-xfce4` | `main`: `ca3b66e8c793`<br>`release4.3`: `fea83abac3fb` | 32 | XFCE4 dom0 session settings, xinitrc/autostart scripts, panel/xfconf defaults, RPM/Debian packaging | **CLEAN** |
| 7 | `qubes-xfce4-screensaver` | `main`: `adabecf721d9`<br>`release4.3`: `adabecf721d9` | 10 | Qubes patches against SHA-512-verified `xfce4-screensaver-4.18.4.tar.bz2` (`src/gs-window-x11.c`, `src/gs-manager.c`, `src/gs-grab-x11.c`), PAM/spec files | **CLEAN** |
| 8 | `qubes-xscreensaver` | `main`: `e34e81348ea6`<br>`release4.3`: `e34e81348ea6` | 38 | `0001` DPMS blanking patches, `0002-Bring-xscreensaver-gfx-above-other-applications-when.patch` (verified against `libX11` `XGetClassHint` allocation guarantees), `xscreensaver-autostart`, `xscreensaver-newlogin-wrapper`, `update-xscreensaver-hacks`, `xscreensaver.spec.in` | **CLEAN** |
| 9 | `qubes-xfdesktop` | `main`: `4f22c589b49c`<br>`release4.3`: `4f22c589b49c` | 9 | Qubes patches, desktop menu/background integration, `xfdesktop.spec.in` | **CLEAN** |
| 10 | `qubes-xorg-x11-server` | `main`: `4578e5786206`<br>`release4.3`: `4578e5786206` | 19 | All Qubes Xserver patches, `shmoverride`/MIT-SHM hooks, input/Composite patches, `xorg-x11-server.spec.in` | **CLEAN** |
| 11 | `qubes-xorg-x11-drv-libinput` | `main`: `1f442e1baaee`<br>`release4.3`: `1f442e1baaee` | 9 | Qubes libinput Xorg driver patches and RPM spec | **CLEAN** |
| 12 | `qubes-screenshot-helper` | `main`: `994f218bc41a`<br>`release4.3`: `994f218bc41a` | 8 | `qubes-screenshot-helper.sh`, Zenity/KDialog upload/copy flows, temporary file handling (`mktemp -d`), qrexec calls | **CLEAN** |
| 13 | `qubes-artwork` | `main`: `d916574d8468`<br>`release4.3`: `7ed30c8ce3af` | 228 | Makefile icon tinting/generation scripts, ImageMagick/rsvg build pipeline, Plymouth/wallpaper assets | **CLEAN** |
| 14 | `qubes-gui-common` | `main`: `f8237f662f1b`<br>`release4.3`: `66b879e36d6c` | 18 | `include/qubes-gui-protocol.h`, `gui-common/txrx-vchan.c`, `gui-common/double-buffer.c`, `gui-common/error.c` | **CLEAN** |
| 15 | `qubes-gui-daemon` | `main`: `9d1dc9648e7f`<br>`release4.3`: `1fec627cf125` | 77 | `gui-daemon/xside.c`, `gui-daemon/trayicon.c`, `gui-daemon/png.c`, `shmoverride/shmoverride.c`, `pulse/pacat-simple-vchan.c`, `screen-layout-handler/`, `window-icon-updater/` (audited on top of 6 verified baseline patches) | **PATCHED (`S4-05`)** |
| 16 | `qubes-gui-agent-linux` | `main`: `2ff799ab8542`<br>`release4.3`: `a7528d157abe` | 3631 | `gui-agent/vmside.c`, `xf86-input-mfndev/src/qubes.c`, `xf86-video-dummy/src/`, `xf86-qubes-common/`, `pulse/`, `pipewire/`, `appvm-scripts/` (audited on top of 2 verified baseline patches) | **PATCHED (`S4-06`)** |
| 17 | `qubes-desktop-linux-common` | `main`: `992d022cd39b`<br>`release4.3`: `3667bff4eddc` | 110 | `qubes-AutoStart`, `xdg-open` / portal wrappers, `qvm-open-in-*` UI dialogs, udev/systemd units (audited on top of `11324` patch) | **CLEAN** |
| 18 | `qubes-desktop-linux-manager` | `main`: `61f1abeab488`<br>`release4.3`: `abed786495fb` | 312 | `qui/devices/*`, `qui/tray/*`, `qui/updater/*`, `qui/clipboard.py`, `qubes_config/*` (audited on top of `qubes-desktop-linux-manager.patch`) | **PATCHED (`S4-08`)** |
| 19 | `qubes-desktop-linux-menu` | `main`: `621a77340678`<br>`release4.3`: `bc5aaa8e13b2` | 101 | `qubes_menu/*`, `qubes_menu_settings/menu_settings.py`, desktop entry parsing, Pango label usage | **PATCHED (`S4-09`)** |
| 20 | `qubes-manager` | `main`: `d7d1016f4cfc`<br>`release4.3`: `15f8d8e19309` | 153 | `qubesmanager/qube_manager.py`, `template_manager.py`, `settings.py`, `firewall.py`, `backup.py`, `restore.py`, `create_new_vm.py`, `global_settings.py`, `log_dialog.py`, `utils.py` (audited on top of `qubes-manager-{main,r43}.patch`) | **PATCHED (`S4-10`)** |
| 21 | `qubes-notification-proxy` | `main`: `b8c3dd971f21`<br>`release4.3`: `3000dbc0f3df` | 30 | D-Bus proxy server/client, icon/markup sanitization, qrexec framing (audited on top of frontier patches) | **CLEAN** |
| 22 | `qubes-app-linux-input-proxy` | `main`: `6a517c4c7dff` | 58 | `src/common.{c,h}`, `src/input-proxy-sender.c`, `src/input-proxy-receiver.c`, `qubes-rpc/qubes-input-trigger`, `qubes-rpc/qubes-input-trigger.sudoers`, udev rules (audited on top of frontier patch) | **PATCHED (`S4-07`)** |
| 23 | `qubes-video-companion` | `main`: `b9a06e94a758`<br>`release4.3`: `59c77ad47812` | 66 | `sender/`, `receiver/`, `core3ext/`, `scripts/webcam-formats/webcam_formats.py`, qrexec RPC scripts (audited on top of frontier patch) | **PATCHED (`S4-11`)** |
