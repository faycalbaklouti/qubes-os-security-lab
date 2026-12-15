#!/bin/bash
set -u
OUT=/root/e2e/EXP-U38/inv/ldd
mkdir -p "$OUT"
for b in /usr/bin/qubes-guid /usr/bin/pacat-simple-vchan /usr/sbin/qrexec-daemon /usr/sbin/qubesdb-daemon /usr/bin/qubesdb-daemon /usr/bin/gm /usr/bin/zenity /usr/bin/xfce4-terminal /usr/bin/Xorg /usr/libexec/Xorg /usr/lib64/xorg/modules/input/libinput_drv.so /usr/lib/qubes/qfile-dom0-unpacker /usr/libexec/qubes/qfile-dom0-agent /usr/bin/qubes-input-proxy-receiver /usr/bin/scrypt /usr/bin/tar /usr/bin/gzip /usr/bin/openssl /usr/lib64/xfce4/notifyd/xfce4-notifyd /usr/bin/xfwm4 /usr/bin/xfce4-panel $(rpm -ql qubes-notification-daemon | grep -E 'bin/|libexec/' ) $(rpm -ql qubes-gui-daemon | grep -E '\.so$|/bin/'); do
  [ -e "$b" ] || continue
  n=$(echo "$b" | tr '/' '_')
  { echo "# $b ($(rpm -qf "$b" 2>/dev/null))"; ldd "$b" 2>&1 | awk '{print $3}' | grep '^/' | while read -r l; do printf '%s\t%s\n' "$l" "$(rpm -qf --qf '%{NAME}-%{VERSION}-%{RELEASE}' "$l" 2>/dev/null)"; done; } > "$OUT/$n.txt"
done
rpm -ql qubes-notification-daemon qubes-gui-daemon qubes-audio-daemon qubes-input-proxy-receiver qubes-img-converter-dom0 python3-qubesimgconverter qubes-desktop-linux-common 2>/dev/null > "$OUT/qubes-files.txt"
python3 - <<'PY' > "$OUT/python-imports.txt" 2>&1
import importlib.util, sys
for m in ["PyQt6.QtSvg","PyQt6.QtWidgets","numpy","xcffib","PIL","lxml.etree","gi"]:
    s=importlib.util.find_spec(m.split('.')[0])
    print(m, bool(s), s.origin if s else None)
PY
ls /usr/lib64/qt6/plugins/imageformats/ /usr/lib64/gdk-pixbuf-2.0/2.10.0/loaders/ > "$OUT/image-plugins.txt" 2>&1
for p in qt6-qtbase-gui qt6-qtsvg python3-pyqt6-base python3-pyqt6 kf6-kimageformats qt6-qtimageformats libavif libjxl libheif librsvg2 webp-pixbuf-loader; do rpm -q $p; done >> "$OUT/image-plugins.txt" 2>&1
grep -E '^(allow_utf8_titles|.*utf8)' -r /etc/qubes/guid.conf 2>/dev/null > "$OUT/guid-conf-utf8.txt"
cat /etc/qubes/guid.conf >> "$OUT/guid-conf-utf8.txt" 2>/dev/null
echo ok
