#!/bin/bash
# r712-run: a throwaway template arch-published with the root image of the published
# archlinux 4.3.0-202608190001 template, because the host's archlinux template was changed on 12 Dec.
set -u
L=r712-run
D=/root/e2e/$L
T=arch-published
RPM=qubes-template-archlinux-4.3.0-202608190001.noarch.rpm
URL=https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/$RPM
KEY=/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community
mkdir -p "$D/x" && cd "$D" || exit 1
echo "== $L import on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "$(date -u +%FT%TZ) $L START: throwaway template $T from the published $RPM (root image import, no dom0 package change)" >> /root/e2e/SWAP.log
[ -s "$RPM" ] || curl -fsS -o "$RPM" "$URL"; echo "download rc=$? size=$(stat -c %s "$RPM")"
sha256sum "$RPM"
rm -rf rpmdb; mkdir rpmdb
rpmkeys --dbpath "$D/rpmdb" --import "$KEY"; echo "key import rc=$?"
rpmkeys --dbpath "$D/rpmdb" --checksig -v "$RPM"; echo "checksig rc=$?"
gpg --batch --with-colons --show-keys "$KEY" 2>/dev/null | grep ^fpr: | head -1
(cd x && rpm2cpio "../$RPM" | cpio -idm --quiet); echo "unpack rc=$?"
find x -type f | sed 's|^x||' | sort
rm -f "$RPM"
P=x/var/lib/qubes/vm-templates/archlinux
cat "$P"/root.img.part.* | tar -xS -C "$D" -f -; echo "untar rc=$? $(ls -ls "$D"/root.img)"
rm -rf x
qvm-check "$T" >/dev/null 2>&1 && { echo "$T exists already"; exit 1; }
qvm-create --class TemplateVM --label black --prop memory=600 --prop maxmem=1200 --prop virt_mode=pvh "$T"; echo "create rc=$?"
qvm-volume import --size="$(stat -c %s "$D/root.img")" "$T:root" "$D/root.img"; echo "import rc=$?"
rm -f "$D/root.img"
for f in qrexec gui os os-distribution vmexec; do qvm-features "$T" "$f" "$(qvm-features archlinux "$f")"; done
for f in name epoch version release buildtime summary; do qvm-features "$T" "template-$f" "$(qvm-features archlinux "template-$f")"; done
qvm-prefs "$T" | grep -v ' D '
qvm-features "$T"
qvm-volume info "$T:root" | grep -E '^(size|usage|pool|vid)'
echo "== done $(date -u +%FT%TZ)"
