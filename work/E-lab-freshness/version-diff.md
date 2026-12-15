# Lab version diff, 2026-12-12 (lane E)

## dom0

`qubes-dom0-update --check-only --enablerepo=qubes-dom0-security-testing` (07:10 UTC) offered only:

| Package | Before | Offered / installed |
|---|---|---|
| kernel, kernel-modules, kernel-devel | 6.18.64-1 (+ 6.18.51-1 kept) | 6.18.66-2.qubes.fc41 (QSB-129: XSA-544, XSA-546) |
| kernel-qubes-vm | 6.18.64-1 | 6.18.66-2.qubes.fc41 |

Everything else in dom0 was already at the newest `current` + `security-testing` build, including
`xen-hypervisor-4.19.6-7` (installed 9 Dec, running: Xen build date "Fri Dec 4 04:44:15 UTC 2026" in `xl info`).

`current-testing` would additionally bring (not installed): `qubes-db`, `qubes-db-dom0`, `qubes-db-libs`,
`python3-qubesdb` 4.3.4-1; `qubes-utils`, `qubes-utils-libs`, `qubes-utils-selinux`, `qubes-kernel-vm-support`,
`python3-qubesimgconverter` 4.3.20-1; `qubes-gpg-split-dom0` 2.0.89-1; `qubes-pdf-converter-dom0` 2.2.2-1;
`qubes-usb-proxy-dom0` 4.3.8-1; `fwupd-qubes-dom0` 2.0.16-4.

Install result: `qubes-dom0-update` failed 3 times at the transfer step (sys-net -> dom0 `qubes.ReceiveUpdates`,
"vchan connection timeout / Data vchan connection failed", dom0 qrexec-daemon "vchan connection error";
14 such errors in `qrexec.sys-net.log` since 04:06 UTC). Fallback: the four RPMs were pulled from sys-net with
dom0-initiated `qvm-run -p`, SHA-256 matched the copies fetched independently on the AWS host from
yum.qubes-os.org, `rpm -K` "digests signatures OK" (key 7f3fada4), then `dnf --disablerepo='*' install`.
The packages were recorded in the RPM DB, but the kernel `%posttrans` (dracut for 6.18.66-2) never finished:
dom0 was hard-reset by another session first. dom0 has since booted (twice) into 6.18.64. See SUMMARY.md.

## Templates (Qubes packages)

| Template | Qubes packages before | After | Notes |
|---|---|---|---|
| fedora-44-xfce | core-agent 4.3.48-1, gui-agent 4.3.21-1, core-qrexec 4.3.15-1, qubes-db 4.3.3-1, utils 4.3.19-1 | unchanged (already newest in current + security-testing) | 31 Fedora packages upgraded (firefox 162.0, curl 8.18.0-17, wpa_supplicant 2.12.1, qt6 6.11.3, ffmpeg-free 8.1.4, ...) |
| debian-13-xfce | core-agent 4.3.48-1+deb13u1, gui-agent 4.3.21-1+deb13u1, core-qrexec 4.3.15-1+deb13u1, utils 4.3.19 | unchanged (newest in trixie + trixie-securitytesting) | 47 Debian packages upgraded (libc6 2.41-12+deb13u6, openssl 3.5.10, dbus 1.16.6, firefox-esr/thunderbird 153.9.0esr, linux-image 6.12.121, samba libs, imagemagick, ffmpeg 7.1.6, wpasupplicant) |
| whonix-gateway-18 | core-agent 4.3.46-1, gui-agent 4.3.18-1, core-qrexec 4.3.12-1, utils 4.3.17, qubes-whonix 1:25.0-1, whonix-firewall 3:18.9-1 | unchanged, NOT updated | every apt source failed through Tor (sys-whonix not bootstrapped behind QEMU SLiRP) |
| whonix-workstation-18 | not captured (template did not start within 120 s / 900 s) | NOT updated | apt refused by Whonix updates-proxy check (sys-whonix proxy unreachable) |

Newest published versions (checked 12 Dec): fc44 current = core-agent 4.3.48, gui-agent 4.3.21, core-qrexec 4.3.15,
qubes-db 4.3.3; security-testing has nothing newer; current-testing has qubes-db 4.3.4, utils/kernel-vm-support 4.3.20.
Debian trixie/trixie-securitytesting: same versions (+deb13u1).
