# EXP-U73 Covered Clean & Design-Behavior Ledger

Audited on 2026-12-17 by `ai-gateway/gemini/gemini-4-neon` (`xhigh`).

## 1. 67-Repository Whonix/Kicksecure Delta Check (2026-12-17T02:01:55Z)

Checked all 67 previously cloned Whonix/Kicksecure repositories in `/srv/qubes-lab/repos/` on `aws` (`boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) against `git ls-remote` live GitHub `HEAD` and against the previously audited commits in ledgers `s8`, `e1`, and `e2`.

- Result: **67/67 repositories unchanged (`0` diffs)** against both live upstream GitHub `HEAD` and audited commits.
- Raw per-repository log: `raw/delta-67-repos.txt`.

## 2. Newly Cloned Whonix 18 Packages (`Kicksecure/desktop-config-dist` and `Kicksecure/icon-pack-dist`)

Both repositories were shallow-cloned on `aws2`, every file read line by line (155 files total: 98 in `desktop-config-dist`, 57 in `icon-pack-dist`), and deleted from `aws2` at lane close.

### desktop-config-dist (3:19.2-1, commit `f56c393e97f952ad47b3ed4414dec19073fec047`, 98 tracked files)

| # | File | Category | Verdict | Notes |
|---:|---|---|---|---|
| 1 | `.github/workflows/consumer-bandit.yml` | CI workflow | CLEAN | Read-only CodeQL/bandit consumer workflow |
| 2 | `.github/workflows/consumer-codeql-actions.yml` | CI workflow | CLEAN | Read-only CodeQL/bandit consumer workflow |
| 3 | `.github/workflows/consumer-codeql-python.yml` | CI workflow | CLEAN | Read-only CodeQL/bandit consumer workflow |
| 4 | `AGENTS.md` | docs/license | CLEAN | Documentation/license text only |
| 5 | `CLAUDE.md` | docs/license | CLEAN | Documentation/license text only |
| 6 | `CONTRIBUTING.md` | docs/license | CLEAN | Documentation/license text only |
| 7 | `COPYING` | docs/license | CLEAN | Documentation/license text only |
| 8 | `README.md` | docs/license | CLEAN | Documentation/license text only |
| 9 | `backlight-tool-test/driver-test/actual_brightness` | test fixture | CLEAN | Static numeric/string fixture for manual backlight debugging |
| 10 | `backlight-tool-test/driver-test/brightness` | test fixture | CLEAN | Static numeric/string fixture for manual backlight debugging |
| 11 | `backlight-tool-test/driver-test/max_brightness` | test fixture | CLEAN | Static numeric/string fixture for manual backlight debugging |
| 12 | `backlight-tool-test/driver-test/type` | test fixture | CLEAN | Static numeric/string fixture for manual backlight debugging |
| 13 | `changelog.upstream` | docs/license | CLEAN | Documentation/license text only |
| 14 | `debian/changelog` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 15 | `debian/control` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 16 | `debian/copyright` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 17 | `debian/desktop-config-dist.gsettings-override` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 18 | `debian/desktop-config-dist.hide` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 19 | `debian/desktop-config-dist.install` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 20 | `debian/desktop-config-dist.links` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 21 | `debian/desktop-config-dist.maintscript` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 22 | `debian/desktop-config-dist.postinst` | maintainer script | CLEAN | Only runs mkdir --parents -- /var/lib/desktop-config-dist/livecheck (0755 root:root) and #DEBHELPER# |
| 23 | `debian/desktop-config-dist.undisplace` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 24 | `debian/rules` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 25 | `debian/source/format` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 26 | `debian/source/lintian-overrides` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 27 | `debian/watch` | Debian packaging | CLEAN | Static packaging metadata/conffile/hide/links/gsettings rules; no arbitrary shell execution |
| 28 | `etc/greetd/config.toml.d/30_desktop-config-dist.conf` | greetd config | CLEAN | Static non-Qubes Wayland greeter config |
| 29 | `etc/greetd/labwc-config/rc.xml` | greetd config | CLEAN | Static non-Qubes Wayland greeter config |
| 30 | `etc/greetd/wlgreet.toml.d/30_desktop-config-dist.conf` | greetd config | CLEAN | Static non-Qubes Wayland greeter config |
| 31 | `etc/profile.d/15_desktop-config-dist.sh` | profile.d | CLEAN | On Qubes only sets QT_QPA_PLATFORMTHEME=lxqt and prepends /usr/share/desktop-config-dist/ to XDG_CONFIG_DIRS; note non-Qubes sets GDK_BACKEND=wayland / QT_QPA_PLATFORM=wayland without x11/xcb fallback mentioned in AGENTS.md |
| 32 | `etc/skel/.config/xfce4/panel/launcher-5/15404745781.desktop` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 33 | `etc/skel/.config/xfce4/panel/launcher-6/15404746372.desktop` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 34 | `etc/skel/.config/xfce4/panel/launcher-7/15404746583.desktop` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 35 | `etc/skel/.config/xfce4/panel/whiskermenu-1.rc` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 36 | `etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 37 | `etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 38 | `etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 39 | `etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-session.xml` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 40 | `etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 41 | `etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 42 | `etc/skel/.zshrc` | skel config | CLEAN | Static Xfce default XML/desktop/rc/empty .zshrc templates |
| 43 | `etc/xdg/autostart/backlight-tool-dist-restore.desktop` | autostart | CLEAN (calls agent) | Runs /usr/bin/backlight-tool-dist-agent restore at login; triggers agent write path if ~/.config/backlight-tool-dist-last-bright-pct exists |
| 44 | `etc/xdg/autostart/livecheck.desktop` | autostart | CLEAN | Starts user livecheck.service (skipped on Qubes) |
| 45 | `usr/bin/backlight-tool-dist` | Python wrapper | CLEAN | Thin wrapper calling backlight_tool_dist.main() with -Bsu |
| 46 | `usr/bin/backlight-tool-dist-agent` | user script | DEFECT (non-sec, bug:low) | Writes bl_pct directly to /run/backlight-tool-dist/bl_pct in non-sticky 0777 dir via shell redirection |
| 47 | `usr/bin/backlight-tool-dist-handler` | privleap root helper | DEFECT (non-sec, bug:low) | Runs as root via privleap; reads /run/backlight-tool-dist/bl_pct via read_integer_file -> stcat without O_NOFOLLOW; requires /sys/class/backlight/* (absent in Qubes VMs) |
| 48 | `usr/bin/livecheck` | Python wrapper | CLEAN | Thin wrapper calling livecheck.livecheck.main() with -Bsu |
| 49 | `usr/lib/privleap/conf.d/desktop-config-dist.conf` | privleap policy | CLEAN (with handler note) | Authorizes user/sudo/privleap for fixed get/set/inc/dec backlight-tool-dist-handler args; no arbitrary arguments |
| 50 | `usr/lib/python3/dist-packages/backlight_tool_dist/__init__.py` | Python package | CLEAN | Empty 0-byte __init__.py |
| 51 | `usr/lib/python3/dist-packages/backlight_tool_dist/backlight_tool_dist.py` | Python GUI | DEFECT (non-sec, bug:low) | Imports PyQt5 while debian/control depends on python3-pyqt6 (breaks on pure PyQt6 install); unescaped stderr inside Qt <pre> |
| 52 | `usr/lib/python3/dist-packages/livecheck/__init__.py` | Python package | CLEAN | Empty 0-byte __init__.py |
| 53 | `usr/lib/python3/dist-packages/livecheck/livecheck.py` | Python GUI/CLI | DEFECT (non-sec, bug:low) | Line 898 greedy octal regex r'\\d+' corrupts mountpoint escapes followed by digits; lines 976-980 unescaped HTML in QLabel with openExternalLinks; line 1221 prints sys.argv[1] instead of arg; livecheck.service disabled in Qubes (ConditionPathExists=!/usr/share/qubes/marker-vm) |
| 54 | `usr/lib/systemd/system/greetd-config-build.service` | systemd system unit | CLEAN | Skipped on Qubes (!/usr/share/qubes/marker-vm) |
| 55 | `usr/lib/systemd/system/livecheck-lsblk.service` | systemd system unit | CLEAN | Runs before sysinit.target; uses safe-rm -r -f -- /run/desktop-config-dist in root-owned /run |
| 56 | `usr/lib/systemd/user/kanshi.service` | systemd user unit | CLEAN | Runs /usr/bin/kanshi only when ~/.config/kanshi/config is non-empty |
| 57 | `usr/lib/systemd/user/livecheck.service` | systemd user unit | CLEAN | Hardened (NoNewPrivileges, MemoryDenyWriteExecute, NoExecPaths); skipped on Qubes (!/usr/share/qubes/marker-vm) |
| 58 | `usr/lib/tmpfiles.d/desktop-config-dist.conf` | tmpfiles | DEFECT (non-sec, bug:low) | Creates /run/backlight-tool-dist mode 0777 without sticky bit (+t), bypassing fs.protected_symlinks=1 and allowing local symlink clobber/redirection |
| 59 | `usr/libexec/desktop-config-dist/greetd-config-build` | root boot helper | CLEAN | Runs build-config-file on /etc/greetd/*.toml.d; skipped on Qubes (ConditionPathExists=!/usr/share/qubes/marker-vm) |
| 60 | `usr/libexec/desktop-config-dist/open-kanshi-config` | user helper | CLEAN | Opens ~/.config/kanshi/config using xdg-mime text/plain default desktop file under /usr/share/applications/ via gio launch; same-user only |
| 61 | `usr/libexec/desktop-config-dist/restart-kanshi` | user helper | CLEAN | Restarts user kanshi.service; same-user HTML diagnostic popup |
| 62 | `usr/libexec/desktop-config-dist/start-lxqt-session` | session launcher | DEFECT (non-sec, bug:low) | Lines 92,102 use grep --fixed-strings with ^...$ anchors, making the broken-pcmanfm-qt config reset check dead code; non-Qubes Wayland session only |
| 63 | `usr/libexec/desktop-config-dist/start-wlgreet-with-labwc` | greeter script | CLEAN | Runs wlgreet then labwc --exit; non-Qubes greeter only |
| 64 | `usr/share/applications/backlight-tool-dist.desktop` | desktop entry | CLEAN | Static .desktop launcher invoking fixed binary path without %u/%f untrusted arg expansion |
| 65 | `usr/share/applications/livecheck.desktop` | desktop entry | CLEAN | Static .desktop launcher invoking fixed binary path without %u/%f untrusted arg expansion |
| 66 | `usr/share/applications/open-kanshi-config.desktop` | desktop entry | CLEAN | Static .desktop launcher invoking fixed binary path without %u/%f untrusted arg expansion |
| 67 | `usr/share/applications/restart-kanshi.desktop` | desktop entry | CLEAN | Static .desktop launcher invoking fixed binary path without %u/%f untrusted arg expansion |
| 68 | `usr/share/dbus-1/services/com.kicksecure.livecheck.service` | D-Bus service | CLEAN | Session D-Bus activation for com.kicksecure.livecheck |
| 69 | `usr/share/desktop-config-dist/kanshi-config-template` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 70 | `usr/share/desktop-config-dist/labwc/README` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 71 | `usr/share/desktop-config-dist/labwc/autostart` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 72 | `usr/share/desktop-config-dist/labwc/environment` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 73 | `usr/share/desktop-config-dist/labwc/menu.xml` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 74 | `usr/share/desktop-config-dist/labwc/rc.xml` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 75 | `usr/share/desktop-config-dist/labwc/themerc` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 76 | `usr/share/desktop-config-dist/labwc/themerc-override` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 77 | `usr/share/desktop-config-dist/lock-screen-background.png` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 78 | `usr/share/desktop-config-dist/lxqt/lxqt-powermanagement.conf` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 79 | `usr/share/desktop-config-dist/lxqt/lxqt.conf` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 80 | `usr/share/desktop-config-dist/lxqt/notifications.conf` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 81 | `usr/share/desktop-config-dist/lxqt/session.conf` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 82 | `usr/share/desktop-config-dist/qterminal.org/qterminal.ini` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 83 | `usr/share/desktop-config-dist/xdg-desktop-portal/sysmaint-session-wayland-portals.conf` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 84 | `usr/share/lintian/overrides/desktop-config-dist` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 85 | `usr/share/livecheck/livecheck-lsblk` | root boot helper | CLEAN | Creates /run/desktop-config-dist (0755 root:root) and writes lsblk RO column via overwrite |
| 86 | `usr/share/qtermwidget6/color-schemes/KicksecureRoot.colorscheme` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 87 | `usr/share/themes/Kicksecure/openbox-3/close.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 88 | `usr/share/themes/Kicksecure/openbox-3/close_pressed.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 89 | `usr/share/themes/Kicksecure/openbox-3/desk.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 90 | `usr/share/themes/Kicksecure/openbox-3/desk_toggled.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 91 | `usr/share/themes/Kicksecure/openbox-3/iconify.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 92 | `usr/share/themes/Kicksecure/openbox-3/iconify_pressed.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 93 | `usr/share/themes/Kicksecure/openbox-3/max.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 94 | `usr/share/themes/Kicksecure/openbox-3/max_pressed.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 95 | `usr/share/themes/Kicksecure/openbox-3/max_toggled.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 96 | `usr/share/themes/Kicksecure/openbox-3/shade.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 97 | `usr/share/themes/Kicksecure/openbox-3/shade_pressed.xbm` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |
| 98 | `usr/share/themes/Kicksecure/openbox-3/themerc` | desktop assets/config | CLEAN | Static theme/LXQt/labwc/qterminal/portal config or PNG/XBM bitmap asset |

### icon-pack-dist (3:5.4-1, commit `bf066ffb617b0334705d3ee03318ad7697cca60f`, 57 tracked files)

| # | File | Category | Verdict | Notes |
|---:|---|---|---|---|
| 1 | `CONTRIBUTING.md` | docs/license | CLEAN | Documentation/license/changelog text only |
| 2 | `COPYING` | docs/license | CLEAN | Documentation/license/changelog text only |
| 3 | `GPLv3` | docs/license | CLEAN | Documentation/license/changelog text only |
| 4 | `README.md` | docs/license | CLEAN | Documentation/license/changelog text only |
| 5 | `changelog.upstream` | docs/license | CLEAN | Documentation/license/changelog text only |
| 6 | `debian/changelog` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 7 | `debian/control` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 8 | `debian/copyright` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 9 | `debian/icon-pack-dist.install` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 10 | `debian/rules` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 11 | `debian/source/format` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 12 | `debian/source/lintian-overrides` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 13 | `debian/watch` | Debian packaging | CLEAN | Static debhelper packaging (no maintainer scripts, no systemd/sudoers/privleap) |
| 14 | `usr/share/icon-pack-dist/whonix_banners/Banners.ai` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 15 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Banner_600x321.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 16 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Facebook_Cover.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 17 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Facebook_Social_Share.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 18 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Portal.jpg` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 19 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Profile_Dark.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 20 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Profile_Light.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 21 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Twitter_Cover.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 22 | `usr/share/icon-pack-dist/whonix_banners/Whonix_Twitter_Social_Share.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 23 | `usr/share/icon-pack-dist/whonix_banners/Whonix_WordPress_Banner.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 24 | `usr/share/icons/icon-pack-dist/Kicksecure-basic-logo.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 25 | `usr/share/icons/icon-pack-dist/Kicksecure-icon-logo-rounded.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 26 | `usr/share/icons/icon-pack-dist/Kicksecure-icon-logo.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 27 | `usr/share/icons/icon-pack-dist/Kicksecure-logo-rectangle.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 28 | `usr/share/icons/icon-pack-dist/Kicksecure-text-logo.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 29 | `usr/share/icons/icon-pack-dist/Saki-NuoveXT-2-Actions-stop.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 30 | `usr/share/icons/icon-pack-dist/Whonix-logo-bimi.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 31 | `usr/share/icons/icon-pack-dist/Whonix-logo-icon.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 32 | `usr/share/icons/icon-pack-dist/Whonix-logo-rectangle.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 33 | `usr/share/icons/icon-pack-dist/Whonix-logo.svg` | SVG asset | CLEAN | Valid XML SVG; 0 script/event-handler/DOCTYPE/ENTITY/foreignObject/external-href elements |
| 34 | `usr/share/icons/icon-pack-dist/advancedsettings.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 35 | `usr/share/icons/icon-pack-dist/chat.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 36 | `usr/share/icons/icon-pack-dist/contribute.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 37 | `usr/share/icons/icon-pack-dist/donate.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 38 | `usr/share/icons/icon-pack-dist/featureblog.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 39 | `usr/share/icons/icon-pack-dist/firewall.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 40 | `usr/share/icons/icon-pack-dist/forum.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 41 | `usr/share/icons/icon-pack-dist/important.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 42 | `usr/share/icons/icon-pack-dist/importantblog.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 43 | `usr/share/icons/icon-pack-dist/mailinglist.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 44 | `usr/share/icons/icon-pack-dist/nerolinux.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 45 | `usr/share/icons/icon-pack-dist/nyx.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 46 | `usr/share/icons/icon-pack-dist/power_restart.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 47 | `usr/share/icons/icon-pack-dist/quick_restart.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 48 | `usr/share/icons/icon-pack-dist/readme.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 49 | `usr/share/icons/icon-pack-dist/restart.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 50 | `usr/share/icons/icon-pack-dist/secbrowser.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 51 | `usr/share/icons/icon-pack-dist/tbupdate.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 52 | `usr/share/icons/icon-pack-dist/text_x_makefile.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 53 | `usr/share/icons/icon-pack-dist/timesync.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 54 | `usr/share/icons/icon-pack-dist/torbrowser.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 55 | `usr/share/icons/icon-pack-dist/whonix.ico` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 56 | `usr/share/icons/icon-pack-dist/whonix.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |
| 57 | `usr/share/icons/icon-pack-dist/whonixlock.png` | binary image asset | CLEAN | Static PNG/JPEG/ICO/PDF-AI graphic asset; no executable code |


## 3. Time-Sync Components & Matrix Arms Verified Clean / Working as Designed

Environment: bare-metal Qubes OS 4.3.2 (`perf2bm`, dom0 `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM=0, `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-addon-whonix-4.3.7-1.fc41`, `whonix-gateway-18` `4.3.0-202607021547`, `whonix-workstation-18` `4.3.0-202607021744`, `sdwdate 3:28.5-1`, `whonix-firewall 3:18.9-1`, `helper-scripts 3:52.6-1`, `timesanitycheck 3:9.9-1`, `bootclockrandomization 3:8.1-1`, `tor <version>-1~d13.trixie+1`, `privleap 3:5.9-1`).

| Component / Arm | Scope | Result | Verdict |
|---|---|---|---|
| `qubes.GetDate` qrexec policy from Whonix qubes | `anon-whonix` / `sys-whonix` -> `dom0` | Live `qrexec-client-vm dom0 qubes.GetDate` denied (`rc=126`, tag `whonix-updatevm`/`no-updates` / `30-qubes-whonix.policy`) | CLEAN (expected) |
| `qubes.GetRandomizedTime` qrexec policy | `anon-whonix` -> `dom0` | Live `rc=0`, returns `dom0` wallclock +/- 60s randomized offset; `systemd-timesyncd` masked and Qubes `qubes-sync-time` disabled in Whonix templates | CLEAN (expected) |
| `bootclockrandomization` (`3:8.1-1`) | Boot-time clock offset on `gw` and `ws` | Applies +/- up to 180s random offset on boot; does not override large Xen initial wallclock skew (`+2h`/`-2h`/`+3d`) | CLEAN (by design) |
| `timesanitycheck` (`3:9.9-1`) | Lower/upper date bounds (`MIN_DATE=2025-11-19`, `MAX_DATE=2038-01-19`) | Rejects pre-release or post-2038 dates; cannot detect hours/days skew within `[2025-11-19, 2038-01-19]` without external trusted reference | CLEAN (by design) |
| `C0_baseline` | Normal UTC boot (`dom0` skew 0s) | Both `gw` and `ws` `sdwdate` converge within 9s (`gw +0.4s`, `ws -0.5s`); Tor `curl` succeeds (`rc=0`) | CLEAN |
| `C1_running_step` | Live `dom0` `date -s +7200` while PVH VMs running | Running PVH `gw` and `ws` keep independent clocks (`+0.3s`, `+0.2s` skew; Xen wallclock only read at boot/resume) | CLEAN |
| `M1_fwd_2h` | `dom0` steered `+2h` before boot | `gw` converges in 6.1s, `ws` in ~14s; early `ws` Tor `curl` succeeds at `+7123.5s` solely due to intentional default `firewall_mode=full` on boot | DESIGN (default `full` mode) |
| `M2_fwd_12h` | `dom0` steered `+12h` before boot | Tor bootstraps via `circuit_confirmed_backward_proceed`; `gw` converges in 12.1s, `ws` converges cleanly | CLEAN |
| `M3_fwd_3d` & `M4_fwd_2034` | `dom0` steered `+3d` / year `2034` before boot | Tor rejects consensus / Ed25519 link handshake at 14%; `anondate-set` deliberately refuses backward clock jumps (only jumps forward); DoS only, zero workstation Tor traffic leaked (`CURL_RC=7`) | DESIGN (DoS-only; not Qubes `sec`) |
| `probe_bwd_160s` & `probe_bwd_600s` | `dom0` steered `-160s` and `-600s` before boot | Under 1h `PredictedPortsRelevanceTime` threshold; Tor keeps `circuit-established=1`, `dormant=0`, both `gw` and `ws` sync cleanly | CLEAN |
| `M7_bwd_3d` & `M8_bwd_6mo` | `dom0` steered `-3d` and `-6mo` before boot | `anondate-set` jumps `gw` forward from `tor-consensus-valid-after` before Tor finishes bootstrap; both `gw` and `ws` recover in ~16.9s | CLEAN |
| `M9a..c` (`+3d`, `-3d`, `2034` late `ws` boot behind synced `gw`) | `gw` already synced; `dom0` steered before `ws` boot | `ws` `sdwdate` recovers in ~0.6s; an immediate early `ws` `curl` before `sdwdate` finishes succeeds on attacker clock only because default boot mode is `firewall_mode=full` | DESIGN (default `full` mode) |
| `M10_sysnet_restart` | Detach/stop/start/reattach `sys-net` | Both `gw` and `ws` keep `boot_id`, UTC clock (`+0.2s`, `-0.1s`), and Tor connectivity (`CURL_RC=0`) | CLEAN |
| `M11c_suspend_bwd_3d` & `M11d_suspend_bwd_2h` (clock aspect) | Xen suspend/resume with backward `dom0` skew | Linux `timekeeping_resume()` ignores negative sleep deltas; `gw` and `ws` retain UTC clock (note: `suspend-pre` firewall bug `EXP-U73-02` still triggered in these arms) | CLEAN (clock) / `EXP-U73-02` (firewall) |
