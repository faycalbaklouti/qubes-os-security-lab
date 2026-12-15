#!/bin/bash
# runs as user in the throwaway AppVM; $1 = label
L=$1
echo "=== [$L] $(rpm -q qubes-img-converter) qvm-convert-img.gnome sha256=$(sha256sum /usr/lib/qubes/qvm-convert-img.gnome | cut -c1-16)"
rm -rf ~/Downloads/holiday ~/Downloads/clean /tmp/build ~/Documents/photo.png
mkdir -p ~/Documents ~/Downloads/clean /tmp/build/holiday
# the user's own file that happens to have the same name
gm convert -size 8x8 xc:blue png:/home/user/Documents/photo.png
echo "[$L] before: ~/Documents/photo.png sha256=$(sha256sum < ~/Documents/photo.png | cut -c1-16) ($(gm identify ~/Documents/photo.png | cut -d' ' -f2-3))"
# attacker archive: an image plus a directory symlink named <image>-untrusted
gm convert -size 8x8 xc:red png:/tmp/build/holiday/photo.png
printf '\nATTACKER-UNSANITIZED-MARKER\n' >> /tmp/build/holiday/photo.png
ln -s /home/user/Documents /tmp/build/holiday/photo.png-untrusted
tar -C /tmp/build -czf ~/Downloads/holiday.tar.gz holiday
ATT=$(sha256sum < /tmp/build/holiday/photo.png | cut -c1-16)
tar -C ~/Downloads -xzf ~/Downloads/holiday.tar.gz
echo "[$L] unpacked archive:"; ls -l ~/Downloads/holiday | sed 's/^/    /'
echo "[$L] $ /usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png   (Thunar 'Convert in disposable qube')"
timeout 300 /usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png 2>&1 | tail -5 | sed 's/^/    /'
echo "[$L] exit status: ${PIPESTATUS[0]}"
echo "[$L] after: ~/Downloads/holiday:"; ls -l ~/Downloads/holiday | sed 's/^/    /'
S=$(sha256sum < ~/Documents/photo.png | cut -c1-16)
echo "[$L] after: ~/Documents/photo.png sha256=$S attacker_file_sha256=$ATT marker=$(grep -c ATTACKER-UNSANITIZED-MARKER ~/Documents/photo.png)"
if [ "$S" = "$ATT" ]; then echo "[$L] RESULT: ~/Documents/photo.png REPLACED by the unsanitized attacker file"; else echo "[$L] RESULT: ~/Documents/photo.png unchanged"; fi
# normal use
gm convert -size 8x8 xc:green png:/home/user/Downloads/clean/pic.png
printf '\nMETADATA-MARKER\n' >> ~/Downloads/clean/pic.png
timeout 300 /usr/lib/qubes/qvm-actions.sh img ~/Downloads/clean/pic.png >/dev/null 2>&1
echo "[$L] regression: pic.png -> $(file -b ~/Downloads/clean/pic.png | cut -d, -f1-2), marker=$(grep -c METADATA-MARKER ~/Downloads/clean/pic.png); pic.png-untrusted marker=$(grep -c METADATA-MARKER ~/Downloads/clean/pic.png-untrusted 2>/dev/null)"
