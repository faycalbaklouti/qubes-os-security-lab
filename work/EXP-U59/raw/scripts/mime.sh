#!/bin/bash
u40_main() {
export LC_ALL=C.UTF-8
D=$(mktemp -d /tmp/u40mime.XXXXXX)
cd "$D" || exit 1
desk='[Desktop Entry]\nType=Application\nName=x\nExec=true\n'
printf "$desk" > a.desktop
printf "$desk" > b.kdelnk
printf "$desk" > C.DESKTOP
printf '#!/bin/sh\necho hi\n' > a.sh
printf 'print(1)\n' > a.py
printf '#!/usr/bin/perl\nprint 1;\n' > a.pl
printf 'MZ\220\000\003\000' > a.exe
printf '\177ELF\002\001\001\000\000\000\000\000\000\000\000\000\003\000' > a.so
printf '\177ELF\002\001\001\000\000\000\000\000\000\000\000\000\002\000' > a.AppImage
printf 'PK\003\004\024\000' > a.jar
printf 'PK\003\004\024\000' > a.zip
printf '[Flatpak Ref]\nName=org.example.App\nUrl=https://dl.flathub.org/repo/\n' > a.flatpakref
printf '[Flatpak Repo]\nUrl=https://dl.flathub.org/repo/\n' > a.flatpakrepo
printf '!<arch>\ndebian-binary   ' > a.deb
printf '\355\253\356\333' > a.rpm
printf '<html><body>x</body></html>\n' > a.html
printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n' > a.svg
printf '%%PDF-1.4\n%%%%EOF\n' > a.pdf
printf 'hello\n' > a.txt
printf '\211PNG\r\n\032\n' > a.png
printf '[InternetShortcut]\nURL=https://example.org/\n' > a.url
printf 'CD001' > a.iso
printf '\000\000\000\000' > a.img
printf '[X-GNOME-Metatheme]\nName=x\n' > a.theme
printf '<?xml version="1.0"?>\n<xbel version="1.0"/>\n' > a.xbel
printf 'BEGIN:VCARD\nEND:VCARD\n' > a.vcf
printf 'BEGIN:VCALENDAR\nEND:VCALENDAR\n' > a.ics
printf '\037\213\010\000' > a.tar.gz
printf '\000asm\001\000\000\000' > a.wasm
printf 'From: a\n\nb\n' > a.eml
printf '%%!PS-Adobe-3.0\n' > a.ps
printf 'GIF89a' > a.gif
printf '\000\000\000\030ftypmp42' > a.mp4
printf 'ID3\003\000' > a.mp3
echo "xdg_current_desktop_env=${XDG_CURRENT_DESKTOP:-unset}"
printf 'file\tgio_type\tgio_default\txdgmime_type\txdgmime_default\n'
for f in *; do
  gt=$(gio info -a standard::content-type "$f" 2>/dev/null | awk '/standard::content-type/ {print $2}')
  gd=$(gio mime "$gt" 2>/dev/null | head -1 | sed -e 's/.*: //' -e 's/^No default applications for.*/NONE/')
  xt=$(xdg-mime query filetype "$f" 2>/dev/null)
  xd=$(xdg-mime query default "$xt" 2>/dev/null)
  printf '%s\t%s\t%s\t%s\t%s\n' "$f" "${gt:-?}" "${gd:-?}" "${xt:-?}" "${xd:-NONE}"
done
for s in http https ftp file mailto; do
  printf 'scheme:%s\t-\t%s\t-\t%s\n' "$s" "$(gio mime x-scheme-handler/$s 2>/dev/null | head -1 | sed -e 's/.*: //')" "$(xdg-mime query default x-scheme-handler/$s 2>/dev/null)"
done
echo "xdg_open=$(command -v xdg-open || echo NONE) exo_open=$(command -v exo-open || echo NONE) gio=$(command -v gio || echo NONE) kde_open=$(command -v kde-open5 kde-open 2>/dev/null | head -1)"
cd /; rm -rf "$D"
}
u40_main </dev/null
