## Headline (fresh)

| property | fedora-44-xfce | debian-13-xfce | debian-13 | debian-13-minimal | fedora-44-minimal |
|---|---|---|---|---|---|
| os | Fedora Linux 44 (Forty Four) | Debian GNU/Linux 13 (trixie) | Debian GNU/Linux 13 (trixie) | Debian GNU/Linux 13 (trixie) | Fedora Linux 44 (Forty Four) |
| agent | 4.3.48-1.fc44 | 4.3.48-1+deb13u1 | 4.3.46-1+deb13u1 | 4.3.46-1+deb13u1 | 4.3.46-1.fc44 |
| lsm | SELinux enforcing | AppArmor, 16 enforcing profiles | AppArmor, 21 enforcing profiles | lockdown,capability,landlock,yama,ima,evm | lockdown,capability,landlock,yama,ima,evm |
| nft | 1.1.6 | 1.1.3 | 1.1.3 | 1.1.3 | bash: line 73: nft: command not found |
| iptables | yes | no | no | no | no |
| resolved | enabled | absent/disabled | absent/disabled | absent/disabled | enabled |
| sudo NOPASSWD | yes | yes | yes | no | no |
| polkit allow-all | yes | yes | yes | no | no |
| flatpak | no | no | no | no | no |
| gnome-software | no | no | yes | no | no |
| Qubes security-testing repo | off | on | off | off | off |
| setuid/setgid files | 26 | 25 | 26 | 17 | 20 |
| listening sockets | 5 | 1 | 1 | 1 | 0 |
| ptrace_scope | 0 | 1 | 1 | 1 | NA |
| suid_dumpable | 2 | 0 | 0 | 0 | NA |
| third-party repo files | google-chrome, rpmfusion-free, rpmfusion-free-updates, rpmfusion-free-updates-testing, rpmfusion-nonfree, rpmfusion-nonfree-updates, rpmfusion-nonfree-updates-testing | - | - | - | - |

## MIME handlers (fresh; GIO default, used by exo-open and gio open)

| file | fedora-44-xfce | debian-13-xfce | debian-13 | debian-13-minimal | fedora-44-minimal |
|---|---|---|---|---|---|
| C.DESKTOP | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.AppImage | xarchiver.desktop | xarchiver.desktop | gnome-disk-image-mounter.desktop | ? | NONE |
| a.deb | xarchiver.desktop | xarchiver.desktop | gnome-software-local-file-packagekit.desktop | ? | NONE |
| a.desktop | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.eml | geany.desktop | thunderbird.desktop | org.gnome.Evolution.desktop | ? | qvm-open-in-dvm.desktop |
| a.exe | NONE | NONE | org.gnome.FileRoller.desktop | ? | NONE |
| a.flatpakref | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.flatpakrepo | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.gif | org.xfce.ristretto.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop |
| a.html | org.mozilla.firefox.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop |
| a.ics | geany.desktop | thunderbird.desktop | org.gnome.Calendar.desktop | ? | qvm-open-in-dvm.desktop |
| a.img | NONE | NONE | gnome-disk-image-mounter.desktop | ? | NONE |
| a.iso | xarchiver.desktop | xarchiver.desktop | gnome-disk-image-mounter.desktop | ? | NONE |
| a.jar | xarchiver.desktop | xarchiver.desktop | org.gnome.FileRoller.desktop | ? | NONE |
| a.mp3 | pragha.desktop | io.github.quodlibet.QuodLibet.desktop | NONE | ? | NONE |
| a.mp4 | org.xfce.Parole.desktop | org.xfce.Parole.desktop | org.gnome.Totem.desktop | ? | NONE |
| a.pdf | atril.desktop | atril.desktop | libreoffice-draw.desktop | ? | qvm-open-in-dvm.desktop |
| a.pl | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.png | org.xfce.ristretto.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop |
| a.ps | atril.desktop | atril.desktop | org.gnome.Evince.desktop | ? | qvm-open-in-dvm.desktop |
| a.py | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.rpm | xarchiver.desktop | xarchiver.desktop | gnome-software-local-file-packagekit.desktop | ? | NONE |
| a.sh | geany.desktop | vim.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.so | NONE | NONE | NONE | ? | NONE |
| a.svg | org.xfce.ristretto.desktop | org.xfce.ristretto.desktop | org.gnome.Loupe.desktop | ? | qvm-open-in-dvm.desktop |
| a.tar.gz | xarchiver.desktop | xarchiver.desktop | org.gnome.FileRoller.desktop | ? | NONE |
| a.theme | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.txt | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.url | geany.desktop | org.xfce.mousepad.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| a.vcf | geany.desktop | thunderbird.desktop | org.gnome.Evolution.desktop | ? | qvm-open-in-dvm.desktop |
| a.wasm | NONE | NONE | NONE | ? | NONE |
| a.xbel | geany.desktop | firefox-esr.desktop | firefox-esr.desktop | ? | qvm-open-in-dvm.desktop |
| a.zip | xarchiver.desktop | xarchiver.desktop | org.gnome.FileRoller.desktop | ? | NONE |
| b.kdelnk | panel-desktop-handler.desktop | panel-desktop-handler.desktop | org.gnome.TextEditor.desktop | ? | qvm-open-in-dvm.desktop |
| scheme:file | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” | No default applications for “x-scheme-handler/file” |  | No default applications for “x-scheme-handler/file” |
| scheme:ftp | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” | No default applications for “x-scheme-handler/ftp” |  | No default applications for “x-scheme-handler/ftp” |
| scheme:http | org.mozilla.firefox.desktop | firefox-esr.desktop | firefox-esr.desktop |  | qvm-open-in-dvm.desktop |
| scheme:https | org.mozilla.firefox.desktop | firefox-esr.desktop | firefox-esr.desktop |  | qvm-open-in-dvm.desktop |
| scheme:mailto | claws-mail.desktop | thunderbird.desktop | org.gnome.Evolution.desktop |  | No default applications for “x-scheme-handler/mailto” |

## Qubes packages installed (fresh)

| package | fedora-44-xfce | debian-13-xfce | debian-13 | debian-13-minimal | fedora-44-minimal |
|---|---|---|---|---|---|
| libqubes-pure0 | - | yes | yes | yes | - |
| libqubes-rpc-filecopy2 | - | yes | yes | yes | - |
| libqubesdb | - | yes | yes | yes | - |
| libvchan-xen1 | - | yes | yes | yes | - |
| python3-qubesadmin | yes | - | - | - | - |
| python3-qubesdb | yes | yes | yes | yes | yes |
| python3-qubesimgconverter | yes | yes | yes | - | yes |
| qubes-artwork | yes | - | - | - | - |
| qubes-core-admin-client | yes | - | - | - | - |
| qubes-core-agent | yes | yes | yes | yes | yes |
| qubes-core-agent-dom0-updates | yes | yes | yes | - | - |
| qubes-core-agent-nautilus | - | yes | yes | - | - |
| qubes-core-agent-network-manager | yes | yes | yes | - | - |
| qubes-core-agent-networking | yes | yes | yes | - | - |
| qubes-core-agent-passwordless-root | yes | yes | yes | - | - |
| qubes-core-agent-selinux | yes | - | - | - | yes |
| qubes-core-agent-systemd | yes | - | - | - | yes |
| qubes-core-agent-thunar | yes | yes | - | - | - |
| qubes-core-qrexec | yes | yes | yes | yes | yes |
| qubes-core-qrexec-libs | yes | - | - | - | yes |
| qubes-core-qrexec-vm | yes | - | - | - | yes |
| qubes-core-qrexec-vm-selinux | yes | - | - | - | yes |
| qubes-db | yes | - | - | - | yes |
| qubes-db-libs | yes | - | - | - | yes |
| qubes-db-vm | yes | - | - | - | yes |
| qubes-db-vm-selinux | yes | - | - | - | yes |
| qubes-desktop-linux-common | yes | - | - | - | - |
| qubes-gpg-split | yes | yes | yes | - | - |
| qubes-gui-agent | yes | yes | yes | yes | yes |
| qubes-gui-agent-selinux | yes | - | - | - | yes |
| qubes-gui-agent-xfce | yes | yes | - | - | - |
| qubes-img-converter | yes | yes | yes | - | - |
| qubes-input-proxy-sender | yes | yes | yes | - | - |
| qubes-kernel-vm-support | yes | yes | yes | - | - |
| qubes-libvchan-xen | yes | - | - | - | yes |
| qubes-menus | yes | - | - | - | - |
| qubes-mgmt-salt-vm-connector | yes | yes | yes | - | - |
| qubes-notification-agent | yes | yes | yes | - | - |
| qubes-pdf-converter | yes | yes | yes | - | - |
| qubes-repo-templates | yes | yes | yes | - | - |
| qubes-rpm-oxide | yes | - | - | - | - |
| qubes-usb-proxy | yes | yes | yes | - | - |
| qubes-utils | yes | yes | yes | yes | yes |
| qubes-utils-libs | yes | - | - | - | yes |
| qubes-utils-selinux | yes | - | - | - | yes |
| qubes-vm-dependencies | yes | yes | yes | yes | yes |
| qubes-vm-recommended | yes | yes | yes | - | - |
| qubesdb | - | yes | yes | yes | - |
| qubesdb-vm | - | yes | yes | yes | - |

## libqubes-pure file name allow-list (fresh)

| template | package | code points | set sha256 | probes |
|---|---|---|---|---|
| fedora-44-xfce | qubes-utils-libs-4.3.19-1.fc44.x86_64 | 115608 | 28cd05d6e766bfc1 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-13-xfce | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-13 | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| debian-13-minimal | libqubes-pure0: /usr/lib/libqubes-pure.so.0 | 116248 | eeec44077f392cf5 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
| fedora-44-minimal | qubes-utils-libs-4.3.18-1.fc44.x86_64 | 115608 | 28cd05d6e766bfc1 | rlo=reject, zwj=reject, hangul_filler=ok, garay_letter_u16=reject, kirat_rai_u16=reject |
