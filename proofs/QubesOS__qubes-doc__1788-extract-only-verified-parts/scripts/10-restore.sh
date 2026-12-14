#!/bin/bash
set -u
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
. scripts/lib.sh
C=$(ls c/qubes-2* | head -1); N=$(ls n/qubes-2* | head -1); B=$(ls b/qubes-2* | head -1)
VM=$(tar -i -tf $C | grep 'private.img.000.enc' | cut -d/ -f1)
mkdir -p trials

hdr "Environment"
echo "restore host: boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
podman run --rm --network none $IMG sh -c '. /etc/os-release; echo "restore system: container $PRETTY_NAME, no network, no Qubes tools; $(dpkg-query -W -f="scrypt \${Version}" scrypt), $(dpkg-query -W -f="xmlstarlet \${Version}" xmlstarlet), $(dpkg-query -W -f="dash \${Version}" dash), $(dpkg-query -W -f="bash \${Version}" bash), $(dpkg-query -W -f="bzip2 \${Version}" bzip2); $(gzip --version | head -1); $(tar --version | head -1)"; command -v qvm-backup-restore || echo "qvm-backup-restore: not installed"'
echo "backup files (made by qvm-backup on Qubes OS 4.3.2):"
sha256sum $C $N $B | tee sums-before.txt
echo "files in the qube when it was backed up:"; grep -E "^[0-9a-f]{64}" orig-sha.txt
for f in $C $N $B; do echo "members of $f:"; tar -i -tvf $f | awk '{print "    " $3, $6}'; done

for k in c:gz:$C n:nogz:$N b:bz2:$B; do
  kind=${k%%:*}; rest=${k#*:}; variant=${rest%%:*}; file=${rest#*:}
  hdr "Untouched backup $file, page as written (steps 1 to 8, commands cmds/page/$variant)"
  rm -rf ref-$kind; steps ref-$kind $file page/$variant all
  echo "--- files inside the restored private.img (read with debugfs, no mount):"; files_in_image ref-$kind/$VM/private.img
  REFSUM=$(sha256sum ref-$kind/$VM/private.img | cut -d' ' -f1); echo "sha256 of the restored private.img: $REFSUM"
  hdr "Untouched backup $file, with this change (steps 1 to 8, commands cmds/changed/$variant)"
  rm -rf new-$kind; steps new-$kind $file changed/$variant all
  echo "--- files inside the restored private.img:"; files_in_image new-$kind/$VM/private.img
  echo "sha256 of the restored private.img: $(sha256sum new-$kind/$VM/private.img | cut -d' ' -f1)   (page as written: $REFSUM)"
  echo "qubes.xml identical to the one extracted by the page as written: $(cmp -s ref-$kind/qubes.xml new-$kind/qubes.xml && echo yes || echo NO)"
  rm -rf new-$kind
done

F=$(flip $C $VM/private.img.001.enc random 1 201); KOFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
hdr "Full output: page as written, compressed backup with one bit of the last part flipped"
echo "$F"
rm -rf q1; mkdir q1; cp ref-c/backup-header ref-c/qubes.xml q1/
steps q1 $C page/gz 8
echo "$(image_state ref-c/$VM/private.img q1/$VM/private.img); files inside it:"
files_in_image q1/$VM/private.img
echo "files in the qube when it was backed up:"; grep -E "^[0-9a-f]{64}" orig-sha.txt
hdr "Full output: with this change, the same modified backup"
rm -rf q2; mkdir q2; cp ref-c/backup-header ref-c/qubes.xml q2/
steps q2 $C changed/gz 8
echo "$(image_state ref-c/$VM/private.img q2/$VM/private.img)"
hdr "Full output: change reverted (git revert of the commit), the same modified backup"
rm -rf q3; mkdir q3; cp ref-c/backup-header ref-c/qubes.xml q3/
steps q3 $C reverted/gz 8
echo "$(image_state ref-c/$VM/private.img q3/$VM/private.img)"

hdr "The changed step 8 commands typed into dash and into bash: the same modified backup, then the untouched backup"
for sh in dash bash; do
  rm -rf q4; mkdir q4; cp ref-c/backup-header q4/; (cd q4 && tar -i -xf ../$C $VM/)
  echo "--- $sh, modified backup:"; typed q4 $sh changed/gz/step8.sh
  echo "    $(image_state ref-c/$VM/private.img q4/$VM/private.img)"
done
flip $C $VM/private.img.001.enc $KOFF 1 > /dev/null
for sh in dash bash; do
  rm -rf q5; mkdir q5; cp ref-c/backup-header q5/; (cd q5 && tar -i -xf ../$C $VM/)
  echo "--- $sh, untouched backup:"; typed q5 $sh changed/gz/step8.sh
  echo "    sha256 of the restored private.img: $(sha256sum q5/$VM/private.img | cut -d' ' -f1)   (page as written: $(sha256sum ref-c/$VM/private.img | cut -d' ' -f1))"
done

hdr "With this change: a wrong passphrase (untouched compressed backup, steps 5 to 8)"
printf '%s\n' 'not the passphrase' > wrongpass
rm -rf q6; mkdir q6; cp ref-c/backup-header ref-c/qubes.xml q6/
steps q6 $C changed/gz 8 wrongpass
hdr "With this change: a mistyped directory in step 8 (vm999/ instead of $VM/)"
rm -rf q7; mkdir q7; cp ref-c/backup-header ref-c/qubes.xml q7/
steps q7 $C changed/wrongdir 8
rm -rf q1 q2 q3 q4 q5 q6 q7 wrongpass
echo "[[RESTORE-MAIN-END $(date -u +%FT%TZ)]]"
