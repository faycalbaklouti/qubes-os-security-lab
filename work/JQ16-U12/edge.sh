#!/bin/sh
# Edge cases for: xdg-mime query filetype "$1" = application/x-desktop
set -u
apt-get -qq update >/dev/null && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y xdg-utils libglib2.0-bin shared-mime-info file >/dev/null 2>&1
dpkg-query -W xdg-utils libglib2.0-bin shared-mime-info
export XDG_CURRENT_DESKTOP=XFCE
cd /tmp && mkdir -p e && cd e
printf '[Desktop Entry]\nType=Application\nName=x\nExec=id\n' > report.desktop
cp report.desktop REPORT.DESKTOP
cp report.desktop report.kdelnk
cp report.desktop report.txt
cp report.desktop noext
cp report.desktop ./-dash.desktop
chmod 0400 report.desktop
printf 'hello\n' > hello.txt
printf '%%PDF-1.4\n' > doc.pdf
cp doc.pdf pdfcontent.desktop
ln -s report.desktop link.pdf
cp report.desktop "has space.desktop"
q() { r=$(xdg-mime query filetype "$1" 2>/dev/null); rc=$?; [ "$r" = application/x-desktop ] && v=REFUSED || v=passes; printf '%-40s rc=%s type=%-24s %s\n' "$1" "$rc" "${r:-<empty>}" "$v"; }
for f in /tmp/e/report.desktop /tmp/e/REPORT.DESKTOP /tmp/e/report.kdelnk /tmp/e/report.txt /tmp/e/noext /tmp/e/-dash.desktop -dash.desktop /tmp/e/pdfcontent.desktop /tmp/e/link.pdf /tmp/e/hello.txt /tmp/e/doc.pdf "/tmp/e/has space.desktop" https://example.com/a.desktop http://example.com/; do q "$f"; done
echo "--- DE unset (generic, file --mime-type):"
unset XDG_CURRENT_DESKTOP
q /tmp/e/report.desktop
