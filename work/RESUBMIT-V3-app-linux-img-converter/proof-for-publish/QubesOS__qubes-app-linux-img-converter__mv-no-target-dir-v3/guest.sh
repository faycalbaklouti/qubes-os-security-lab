#!/bin/bash
# Runs as user in the throwaway app qube. $1 = arm label.
L=$1
h() { sha256sum < "$1" | cut -c1-16; }
act() { timeout 300 /usr/lib/qubes/qvm-actions.sh img "$1" >/tmp/act.log 2>&1; echo $?; }
echo "=== [$L] $(rpm -q qubes-img-converter) gnome-script sha256=$(h /usr/lib/qubes/qvm-convert-img.gnome); $(grep '^mv ' /usr/lib/qubes/qvm-convert-img.gnome); DISPLAY=${DISPLAY:-unset}"
rm -rf ~/Downloads/holiday ~/Downloads/dir ~/Downloads/clean ~/Documents/photo.png /tmp/build
mkdir -p ~/Documents ~/Downloads/clean ~/Downloads/dir /tmp/build/holiday

# case 1: <file>-untrusted is a symlink to a directory (unpacked from an archive)
gm convert -size 8x8 xc:blue png:$HOME/Documents/photo.png
OWN=$(h ~/Documents/photo.png)
gm convert -size 8x8 xc:red png:/tmp/build/holiday/photo.png
printf '\nUNCONVERTED-MARKER\n' >> /tmp/build/holiday/photo.png
RAW=$(h /tmp/build/holiday/photo.png)
ln -s "$HOME/Documents" /tmp/build/holiday/photo.png-untrusted
tar -C /tmp/build -czf ~/Downloads/holiday.tar.gz holiday && tar -C ~/Downloads -xzf ~/Downloads/holiday.tar.gz
echo "[$L] case1 setup: ~/Documents/photo.png sha256=$OWN (user's own file); archive image sha256=$RAW; $(cd ~/Downloads/holiday && ls -l photo.png-untrusted | awk '{print $9,$10,$11}')"
echo "[$L] case1 \$ /usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png"
RC=$(act ~/Downloads/holiday/photo.png)
grep -v -e Gdk-WARNING -e '^$' /tmp/act.log | tail -3 | sed 's/^/    /'
D=$(h ~/Documents/photo.png)
echo "[$L] case1 exit=$RC ~/Documents/photo.png sha256=$D marker=$(grep -c UNCONVERTED-MARKER ~/Documents/photo.png)"
echo "[$L] case1 ~/Downloads/holiday: $(cd ~/Downloads/holiday && for f in *; do printf '%s(%s) ' "$f" "$( [ -L "$f" ] && echo symlink || file -b "$f" | cut -d, -f1)"; done)"
[ "$D" = "$RAW" ] && echo "[$L] case1 RESULT: user's ~/Documents/photo.png replaced by the unconverted image" || echo "[$L] case1 RESULT: ~/Documents/photo.png unchanged"

# case 2: <file>-untrusted is a real directory
gm convert -size 8x8 xc:red png:$HOME/Downloads/dir/a.png
mkdir ~/Downloads/dir/a.png-untrusted
echo "[$L] case2 \$ /usr/lib/qubes/qvm-actions.sh img ~/Downloads/dir/a.png   (a.png-untrusted is a real directory)"
RC=$(act ~/Downloads/dir/a.png)
grep -v -e Gdk-WARNING -e '^$' /tmp/act.log | tail -2 | sed 's/^/    /'
echo "[$L] case2 exit=$RC a.png in place: $([ -f ~/Downloads/dir/a.png ] && echo yes || echo no); inside a.png-untrusted/: '$(ls -A ~/Downloads/dir/a.png-untrusted | tr '\n' ' ')'"

# regression: normal conversion, re-conversion over an existing -untrusted file, CLI
gm convert -size 8x8 xc:green png:$HOME/Downloads/clean/pic.png
printf '\nMETADATA-MARKER\n' >> ~/Downloads/clean/pic.png
RC=$(act ~/Downloads/clean/pic.png)
echo "[$L] reg-normal exit=$RC pic.png: $(file -b ~/Downloads/clean/pic.png | cut -d, -f1-2) marker=$(grep -c METADATA-MARKER ~/Downloads/clean/pic.png); pic.png-untrusted marker=$(grep -c METADATA-MARKER ~/Downloads/clean/pic.png-untrusted)"
RC=$(act ~/Downloads/clean/pic.png)
echo "[$L] reg-reconvert exit=$RC pic.png: $(file -b ~/Downloads/clean/pic.png | cut -d, -f1-2); pic.png-untrusted: $(file -b ~/Downloads/clean/pic.png-untrusted | cut -d, -f1)"
gm convert -size 8x8 xc:yellow jpg:$HOME/Downloads/clean/cli.jpg
timeout 300 qvm-convert-img ~/Downloads/clean/cli.jpg ~/Downloads/clean/cli-out.png >/dev/null 2>&1
echo "[$L] reg-cli exit=$? cli-out.png: $(file -b ~/Downloads/clean/cli-out.png 2>&1 | cut -d, -f1-2)"
