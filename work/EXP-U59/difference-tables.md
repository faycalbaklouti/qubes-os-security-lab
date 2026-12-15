## Headline (fresh)

| property | fedora-44-xfce | debian-13-xfce | debian-13 | debian-13-minimal | fedora-44-minimal | whonix-gateway-18 | whonix-workstation-18 | debian-12-xfce | fedora-44-gnome |
|---|---|---|---|---|---|---|---|---|---|
| os | Fedora Linux 44 (Forty Four) | Debian GNU/Linux 13 (trixie) | Debian GNU/Linux 13 (trixie) | Debian GNU/Linux 13 (trixie) | Fedora Linux 44 (Forty Four) | Debian GNU/Linux 13 (trixie) | Debian GNU/Linux 13 (trixie) | Debian GNU/Linux 12 (bookworm) | Fedora Linux 44 (Forty Four) |
| agent | 4.3.48-1.fc44 | 4.3.48-1+deb13u1 | 4.3.46-1+deb13u1 | 4.3.46-1+deb13u1 | 4.3.46-1.fc44 | 4.3.46-1+deb13u1 | 4.3.46-1+deb13u1 | 4.3.37-1+deb12u1 | 4.3.46-1.fc44 |
| lsm | SELinux enforcing | AppArmor, 16 enforcing profiles | AppArmor, 21 enforcing profiles | lockdown,capability,landlock,yama,ima,evm | lockdown,capability,landlock,yama,ima,evm | AppArmor, 28 enforcing profiles | AppArmor, 26 enforcing profiles | AppArmor, 20 enforcing profiles | SELinux enforcing |
| nft | 1.1.6 | 1.1.3 | 1.1.3 | 1.1.3 | bash: line 73: nft: command not found | 1.1.3 | 1.1.3 | 1.0.6 | 1.1.6 |
| iptables | yes | no | no | no | no | no | no | no | yes |
| resolved | enabled | absent/disabled | absent/disabled | absent/disabled | enabled | absent/disabled | absent/disabled | absent/disabled | enabled |
| sudo NOPASSWD | yes | yes | yes | no | no | scoped only (sudo 4750 root:sysmaint) | scoped only (sudo 4750 root:sysmaint) | yes | yes |
| polkit allow-all | yes | yes | yes | no | no | no | no | yes | yes |
| flatpak | no | no | no | no | no | no | yes | no | yes |
| gnome-software | no | no | yes (48.3-2) | no | no | no | no | no | yes (50.3-1.fc44) |
| Qubes security-testing repo | off | on | off | off | off | on | off | off | off |
| setuid/setgid files | 26 | 25 | 26 | 17 | 20 | 10 | 10 | 25 | 25 |
| listening sockets | 5 | 1 | 1 | 1 | 0 | 2 | 2 | 1 | 5 |
| ptrace_scope | 0 | 1 | 1 | 1 | NA | 3 | 3 | 1 | 0 |
| suid_dumpable | 2 | 0 | 0 | 0 | NA | 0 | 0 | 0 | 2 |
| third-party repo files | google-chrome, rpmfusion-free, rpmfusion-free-updates, rpmfusion-free-updates-testing, rpmfusion-nonfree, rpmfusion-nonfree-updates, rpmfusion-nonfree-updates-testing | - | - | - | - | - | - | - | google-chrome, rpmfusion-free, rpmfusion-free-updates, rpmfusion-free-updates-testing, rpmfusion-nonfree, rpmfusion-nonfree-updates, rpmfusion-nonfree-updates-testing |

## MIME handlers (fresh; GIO default, used by exo-open and gio open)

| file | fedora-44-xfce | debian-13-xfce | debian-13 | debian-13-minimal | fedora-44-minimal | whonix-gateway-18 | whonix-workstation-18 | debian-12-xfce | fedora-44-gnome |
|---|---|---|---|---|---|---|---|---|---|
| C.DESKTOP | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop |
| a.AppImage | xarchiver.desktop | xarchiver.desktop | gnome-disk-image-mounter.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | gnome-disk-image-writer.desktop |
| a.deb | xarchiver.desktop | xarchiver.desktop | gnome-software-local-file-packagekit.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | gnome-software-local-file-packagekit.desktop |
| a.desktop | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop |
| a.eml | geany.desktop | thunderbird.desktop | org.gnome.Evolution.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | thunderbird.desktop | org.gnome.TextEditor.desktop |
| a.exe | NONE | NONE | org.gnome.FileRoller.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | NONE | NONE |
| a.flatpakref | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | org.xfce.mousepad.desktop | gnome-software-local-file-flatpak.desktop |
| a.flatpakrepo | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | org.xfce.mousepad.desktop | gnome-software-local-file-flatpak.desktop |
| a.gif | org.xfce.ristretto.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop | qvm-open-in-dvm.desktop | org.gnome.Loupe.desktop | firefox-esr.desktop | org.gnome.Loupe.desktop |
| a.html | org.mozilla.firefox.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop | x-www-browser.desktop | x-www-browser.desktop | firefox-esr.desktop | qvm-open-in-dvm.desktop |
| a.ics | geany.desktop | thunderbird.desktop | org.gnome.Calendar.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | thunderbird.desktop | org.gnome.Calendar.desktop |
| a.img | NONE | NONE | gnome-disk-image-mounter.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | NONE | gnome-disk-image-writer.desktop |
| a.iso | xarchiver.desktop | xarchiver.desktop | gnome-disk-image-mounter.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | gnome-disk-image-mounter.desktop |
| a.jar | xarchiver.desktop | xarchiver.desktop | org.gnome.FileRoller.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | org.gnome.Nautilus.desktop |
| a.mp3 | pragha.desktop | io.github.quodlibet.QuodLibet.desktop | NONE | ? | NONE | NONE | vlc.desktop | io.github.quodlibet.QuodLibet.desktop | org.gnome.Decibels.desktop |
| a.mp4 | org.xfce.Parole.desktop | org.xfce.Parole.desktop | org.gnome.Totem.desktop | ? | NONE | NONE | vlc.desktop | org.xfce.Parole.desktop | org.gnome.Showtime.desktop |
| a.pdf | atril.desktop | atril.desktop | libreoffice-draw.desktop | ? | qvm-open-in-dvm.desktop | qvm-open-in-dvm.desktop | qvm-open-in-dvm.desktop | atril.desktop | org.gnome.Papers.desktop |
| a.pl | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop |
| a.png | org.xfce.ristretto.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop | qvm-open-in-dvm.desktop | org.gnome.Loupe.desktop | firefox-esr.desktop | org.gnome.Loupe.desktop |
| a.ps | atril.desktop | atril.desktop | org.gnome.Evince.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | atril.desktop | org.gnome.TextEditor.desktop |
| a.py | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop |
| a.rpm | xarchiver.desktop | xarchiver.desktop | gnome-software-local-file-packagekit.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | gnome-software-local-file-packagekit.desktop |
| a.sh | geany.desktop | vim.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | vim.desktop | vim.desktop | vim.desktop | org.gnome.TextEditor.desktop |
| a.so | NONE | NONE | NONE | ? | NONE | NONE | NONE | NONE | NONE |
| a.svg | org.xfce.ristretto.desktop | org.xfce.ristretto.desktop | org.gnome.Loupe.desktop | ? | qvm-open-in-dvm.desktop | qvm-open-in-dvm.desktop | org.gnome.Loupe.desktop | org.xfce.ristretto.desktop | org.gnome.Loupe.desktop |
| a.tar.gz | xarchiver.desktop | xarchiver.desktop | org.gnome.FileRoller.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | org.gnome.Nautilus.desktop |
| a.theme | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop |
| a.txt | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop |
| a.url | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop |
| a.vcf | geany.desktop | thunderbird.desktop | org.gnome.Evolution.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | thunderbird.desktop | org.gnome.TextEditor.desktop |
| a.wasm | NONE | NONE | NONE | ? | NONE | NONE | NONE | qvm-open-in-dvm.desktop | NONE |
| a.xbel | geany.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop | x-www-browser.desktop | x-www-browser.desktop | firefox-esr.desktop | qvm-open-in-dvm.desktop |
| a.zip | xarchiver.desktop | xarchiver.desktop | org.gnome.FileRoller.desktop | ? | NONE | lxqt-archiver.desktop | lxqt-archiver.desktop | xarchiver.desktop | org.gnome.Nautilus.desktop |
| b.kdelnk | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop | featherpad.desktop | featherpad.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop |
| scheme:file | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” |  | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” |
| scheme:ftp | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” |  | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” |
| scheme:http | org.mozilla.firefox.desktop | firefox-esr.desktop | firefox-esr.desktop |  | qvm-open-in-dvm.desktop | x-www-browser.desktop | x-www-browser.desktop | firefox-esr.desktop | qvm-open-in-dvm.desktop |
| scheme:https | org.mozilla.firefox.desktop | firefox-esr.desktop | firefox-esr.desktop |  | qvm-open-in-dvm.desktop | x-www-browser.desktop | x-www-browser.desktop | firefox-esr.desktop | qvm-open-in-dvm.desktop |
| scheme:mailto | claws-mail.desktop | thunderbird.desktop | org.gnome.Evolution.desktop |  | No default applications for “x-scheme-handler/mailto” | No default applications for “x-scheme-handler/mailto” | No default applications for “x-scheme-handler/mailto” | thunderbird.desktop | No default applications for “x-scheme-handler/mailto” |

## Qubes packages installed (fresh)

| package | fedora-44-xfce | debian-13-xfce | debian-13 | debian-13-minimal | fedora-44-minimal | whonix-gateway-18 | whonix-workstation-18 | debian-12-xfce | fedora-44-gnome |
|---|---|---|---|---|---|---|---|---|---|
| libqubes-pure0 | - | yes | yes | yes | - | yes | yes | yes | - |
| libqubes-rpc-filecopy2 | - | yes | yes | yes | - | yes | yes | yes | - |
| libqubesdb | - | yes | yes | yes | - | yes | yes | yes | - |
| libvchan-xen1 | - | yes | yes | yes | - | yes | yes | yes | - |
| python3-qubesadmin | yes | - | - | - | - | - | - | - | - |
| python3-qubesdb | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| python3-qubesimgconverter | yes | yes | yes | - | yes | - | yes | yes | yes |
| qubes-artwork | yes | - | - | - | - | - | - | - | - |
| qubes-core-admin-client | yes | - | - | - | - | - | - | - | - |
| qubes-core-agent | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| qubes-core-agent-dom0-updates | yes | yes | yes | - | - | yes | yes | yes | yes |
| qubes-core-agent-nautilus | - | yes | yes | - | - | yes | yes | yes | yes |
| qubes-core-agent-network-manager | yes | yes | yes | - | - | - | - | yes | yes |
| qubes-core-agent-networking | yes | yes | yes | - | - | yes | yes | yes | yes |
| qubes-core-agent-passwordless-root | yes | yes | yes | - | - | - | - | yes | yes |
| qubes-core-agent-pcmanfm-qt | - | - | - | - | - | yes | yes | - | - |
| qubes-core-agent-selinux | yes | - | - | - | yes | - | - | - | yes |
| qubes-core-agent-systemd | yes | - | - | - | yes | - | - | - | yes |
| qubes-core-agent-thunar | yes | yes | - | - | - | - | - | yes | - |
| qubes-core-qrexec | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| qubes-core-qrexec-libs | yes | - | - | - | yes | - | - | - | yes |
| qubes-core-qrexec-vm | yes | - | - | - | yes | - | - | - | yes |
| qubes-core-qrexec-vm-selinux | yes | - | - | - | yes | - | - | - | yes |
| qubes-db | yes | - | - | - | yes | - | - | - | yes |
| qubes-db-libs | yes | - | - | - | yes | - | - | - | yes |
| qubes-db-vm | yes | - | - | - | yes | - | - | - | yes |
| qubes-db-vm-selinux | yes | - | - | - | yes | - | - | - | yes |
| qubes-desktop-linux-common | yes | - | - | - | - | - | - | - | - |
| qubes-gpg-split | yes | yes | yes | - | - | - | - | yes | yes |
| qubes-gui-agent | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| qubes-gui-agent-selinux | yes | - | - | - | yes | - | - | - | yes |
| qubes-gui-agent-xfce | yes | yes | - | - | - | - | - | yes | - |
| qubes-img-converter | yes | yes | yes | - | - | - | yes | yes | yes |
| qubes-input-proxy-sender | yes | yes | yes | - | - | yes | yes | yes | yes |
| qubes-kernel-vm-support | yes | yes | yes | - | - | yes | yes | yes | yes |
| qubes-libvchan-xen | yes | - | - | - | yes | - | - | - | yes |
| qubes-menus | yes | - | - | - | - | - | - | - | yes |
| qubes-mgmt-salt-vm-connector | yes | yes | yes | - | - | - | - | yes | yes |
| qubes-notification-agent | yes | yes | yes | - | - | yes | yes | - | yes |
| qubes-pdf-converter | yes | yes | yes | - | - | - | yes | yes | yes |
| qubes-repo-templates | yes | yes | yes | - | - | yes | yes | yes | yes |
| qubes-rpm-oxide | yes | - | - | - | - | - | - | - | - |
| qubes-usb-proxy | yes | yes | yes | - | - | yes | yes | yes | yes |
| qubes-utils | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| qubes-utils-libs | yes | - | - | - | yes | - | - | - | yes |
| qubes-utils-selinux | yes | - | - | - | yes | - | - | - | yes |
| qubes-vm-dependencies | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| qubes-vm-recommended | yes | yes | yes | - | - | - | - | yes | yes |
| qubes-whonix | - | - | - | - | - | yes | yes | - | - |
| qubesdb | - | yes | yes | yes | - | yes | yes | yes | - |
| qubesdb-vm | - | yes | yes | yes | - | yes | yes | yes | - |

## libqubes-pure file name allow-list (fresh)

| template | package | code points | set sha256 | probes |
|---|---|---|---|---|
| fedora-44-xfce | qubes-utils-libs-4.3.19-1.fc44.x86_64 | 115608 | 28cd05d6e766bfc1 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-13-xfce | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-13 | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-13-minimal | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| fedora-44-minimal | qubes-utils-libs-4.3.18-1.fc44.x86_64 | 115608 | 28cd05d6e766bfc1 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| whonix-gateway-18 | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| whonix-workstation-18 | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-12-xfce | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 115608 | 28cd05d6e766bfc1 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| fedora-44-gnome | qubes-utils-libs-4.3.18-1.fc44.x86_64 | 115608 | 28cd05d6e766bfc1 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
