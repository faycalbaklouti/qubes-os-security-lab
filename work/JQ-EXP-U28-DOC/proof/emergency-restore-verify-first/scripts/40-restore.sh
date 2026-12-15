#!/bin/bash
# qubes-doc backup-emergency-restore-v4.rst, part 2: the page's steps on a GNU/Linux system without Qubes tools (Debian 13 container),
# on the untouched backups and on copies of them with one bit flipped by flip.py (which uses no passphrase).
# Every flipped backup is restored twice: with the page as written and with the page as changed by the pull request.
set -u
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
S=$W/scripts
IMG=localhost/emergency-restore-test
Q=vault
C=$(ls c/qubes-2* | head -1); N=$(ls n/qubes-2* | head -1)
hdr() { echo; echo "######## $*"; }
steps() {
  local workdir=$1 backupfile=$2 mode=$3 which_steps=$4
  mkdir -p $W/$workdir
  podman run --rm --network none -v $W:/data -v $S/page-steps.sh:/page-steps.sh:ro -v $W/pass:/pass:ro -w /data/$workdir $IMG bash /page-steps.sh /data/$backupfile $Q $mode $which_steps 2>&1
}
incont() { podman run --rm --network none -v $W:/data -v $W/pass:/pass:ro -v $S/verify-cmd.sh:/verify-cmd.sh:ro -w /data "$@" 2>&1; }
files_in_image() {
  incont $IMG sh -c "rm -rf /tmp/d; mkdir /tmp/d; for f in notes.txt text.b64 random.bin; do debugfs -R \"dump /home/user/\$f /tmp/d/\$f\" /data/$1 >/dev/null 2>&1; done; cd /tmp/d; sha256sum notes.txt text.b64 random.bin 2>&1"
}
flip() { python3 $S/flip.py "$@"; }
trial() {
  local backup=$1 vm=$2 part=$3 pmode=$4 cmode=$5 ref=$6 label=$7 i=$8 seed=$9
  local F OFF st msgs img cst cmsgs cimg
  F=$(flip $backup $vm/private.img.$part.enc random $((i % 8)) $seed); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  rm -rf t; mkdir t; cp $ref/backup-header $ref/qubes.xml t/
  steps t $backup $pmode 8 > trials/$label-$i-page.txt
  st=$(sed -n 's/^\[step 8 exit status \([0-9]*\)\]/\1/p' trials/$label-$i-page.txt)
  msgs=$(grep -E '^(scrypt|gzip|tar):' trials/$label-$i-page.txt | sed -e 's/^gzip: stdin: /gzip: /' | sort -u | tr '\n' ';')
  if [ -e t/$vm/private.img ]; then img="private.img written, $(stat -c %s t/$vm/private.img) bytes, $(cmp -l $ref/$vm/private.img t/$vm/private.img 2>/dev/null | wc -l) byte(s) differ"; else img="no private.img"; fi
  rm -rf t; mkdir t; cp $ref/backup-header $ref/qubes.xml t/
  steps t $backup $cmode 8 > trials/$label-$i-changed.txt
  cst=$(sed -n 's/^\[step 8 first command exit status \([0-9]*\)\]/\1/p' trials/$label-$i-changed.txt)
  cmsgs=$(grep -E '^(scrypt|gzip|tar):|^All parts verified' trials/$label-$i-changed.txt | sort -u | tr '\n' ';')
  if [ -e t/$vm/private.img ]; then cimg="private.img written"; else cimg="nothing extracted"; fi
  printf 'run %2d  bit %d of byte %-9s  page as written: exit %s, %s | %s\n' $i $((i % 8)) "$OFF" "$st" "$img" "$msgs"
  printf '        %-28s  with this change: verification exit %s, %s | %s\n' "" "$cst" "$cimg" "$cmsgs"
  LASTOFF=$OFF; LASTST=$st; LASTCST=$cst; LASTCIMG=$cimg
  flip $backup $vm/private.img.$part.enc $OFF $((i % 8)) > /dev/null
}
series() {
  local backup=$1 vm=$2 part=$3 pmode=$4 cmode=$5 ref=$6 label=$7 count=$8 seedbase=$9
  local i p0=0 pw=0 cfail=0 cnone=0
  for i in $(seq 1 $count); do
    trial $backup $vm $part $pmode $cmode $ref $label $i $((seedbase + i))
    [ "$LASTST" = 0 ] && p0=$((p0+1))
    [ "$LASTCST" != 0 ] && cfail=$((cfail+1))
    [ "$LASTCIMG" = "nothing extracted" ] && cnone=$((cnone+1))
  done
  echo "summary: $count runs; page as written exited 0 in $p0 and non-zero in $((count - p0)); with this change the verification failed in $cfail and nothing was extracted in $cnone"
}

hdr "Environment"
echo "restore host: boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
incont $IMG sh -c '. /etc/os-release; echo "restore system: container $PRETTY_NAME, no network, no Qubes tools; $(dpkg-query -W -f="scrypt \${Version}" scrypt), $(dpkg-query -W -f="xmlstarlet \${Version}" xmlstarlet), $(dpkg-query -W -f="dash \${Version}" dash); $(gzip --version | head -1); $(tar --version | head -1)"; command -v qvm-backup-restore || echo "qvm-backup-restore: not installed"'
echo "backup files (made by qvm-backup on bare-metal Qubes OS 4.3.2):"
sha256sum $C $N | tee sums-before.txt
echo "files in the qube when it was backed up:"; grep -E "^[0-9a-f]{64}" orig-sha.txt
VMC=$(tar -i -tf $C | grep 'private.img.000.enc' | cut -d/ -f1); VMN=$(tar -i -tf $N | grep 'private.img.000.enc' | cut -d/ -f1)
echo "members of the compressed backup:"; tar -i -tvf $C | awk '{print "    " $3, $6}'
echo "members of the uncompressed backup:"; tar -i -tvf $N | awk '{print "    " $3, $6}'
mkdir -p trials

hdr "Page as written, untouched compressed backup (steps 1 to 8)"
rm -rf ref; steps ref $C page all
echo "--- files inside the restored private.img (read with debugfs, no mount):"; files_in_image ref/$VMC/private.img
REFSUM=$(sha256sum ref/$VMC/private.img | cut -d' ' -f1); echo "sha256 of the restored private.img: $REFSUM"

hdr "Page as written without gzip -d, untouched uncompressed backup (steps 1 to 8)"
rm -rf refn; steps refn $N nogzip all
REFNSUM=$(sha256sum refn/$VMN/private.img | cut -d' ' -f1); echo "sha256 of the restored private.img: $REFNSUM"

hdr "With this change, untouched compressed backup (steps 1 to 8)"
rm -rf p1; steps p1 $C changed all
echo "sha256 of the restored private.img: $(sha256sum p1/$VMC/private.img | cut -d' ' -f1)   (page as written: $REFSUM)"
echo "--- files inside the restored private.img:"; files_in_image p1/$VMC/private.img

hdr "With this change without gzip -d, untouched uncompressed backup (steps 1 to 8)"
rm -rf p1n; steps p1n $N changednogzip all
echo "sha256 of the restored private.img: $(sha256sum p1n/$VMN/private.img | cut -d' ' -f1)   (page as written: $REFNSUM)"

hdr "One bit flipped in the first of the two parts (private.img.000.enc): 16 compressed backups"
series $C $VMC 000 page changed ref first-c 16 0
hdr "One bit flipped in the first of the two parts: 8 uncompressed backups (steps without gzip -d)"
series $N $VMN 000 nogzip changednogzip refn first-n 8 100
hdr "One bit flipped in the last part (private.img.001.enc): 8 compressed backups"
series $C $VMC 001 page changed ref last-c 8 200
hdr "One bit flipped in the last part: 8 uncompressed backups (steps without gzip -d)"
series $N $VMN 001 nogzip changednogzip refn last-n 8 300
echo "both backups back to their original bytes: $(sha256sum $C $N | diff -q - sums-before.txt > /dev/null && echo yes || echo NO)"

F=$(flip $C $VMC/private.img.001.enc random 1 201); KOFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
hdr "Full output: page as written, compressed backup with one bit of the last part flipped"
echo "$F"
rm -rf q1; mkdir q1; cp ref/backup-header ref/qubes.xml q1/
steps q1 $C page 8
if [ -e q1/$VMC/private.img ]; then
  echo "differs from the untouched restore in $(cmp -l ref/$VMC/private.img q1/$VMC/private.img 2>/dev/null | wc -l) byte(s); files inside it:"
  files_in_image q1/$VMC/private.img
  echo "files in the qube when it was backed up:"; grep -E "^[0-9a-f]{64}" orig-sha.txt
fi
hdr "Full output: with this change, the same modified backup"
rm -rf q2; mkdir q2; cp ref/backup-header ref/qubes.xml q2/
steps q2 $C changed 8
hdr "Full output: change reverted, the page as written again on the same modified backup"
rm -rf q3; mkdir q3; cp ref/backup-header ref/qubes.xml q3/
steps q3 $C page 8
[ -e q3/$VMC/private.img ] && echo "differs from the untouched restore in $(cmp -l ref/$VMC/private.img q3/$VMC/private.img 2>/dev/null | wc -l) byte(s)"

hdr "The changed verification command alone, run by dash and by bash: modified backup, untouched backup, mistyped path"
for sh in dash bash; do
  echo "--- $sh, the same modified backup (q2/$VMC):"; incont -w /data/q2 $IMG $sh /verify-cmd.sh $VMC/
done
flip $C $VMC/private.img.001.enc $KOFF 1 > /dev/null
rm -rf v; mkdir v; cp ref/backup-header v/; (cd v && tar -i -xf ../$C $VMC/)
for sh in dash bash; do
  echo "--- $sh, the untouched backup:"; incont -w /data/v $IMG $sh /verify-cmd.sh $VMC/
  echo "--- $sh, a mistyped path (vm999/):"; incont -w /data/v $IMG $sh /verify-cmd.sh vm999/
done

hdr "Step 6 (qubes.xml) with one bit of qubes.xml.000.enc flipped: page as written, then with this change"
F=$(flip $C qubes.xml.000.enc random 3 7); echo "$F"; XOFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
rm -rf x1; steps x1 $C page all | sed -n '/step 5/,$p' | head -14
echo "---"
rm -rf x2; steps x2 $C changed all | sed -n '/step 5/,$p' | head -14
flip $C qubes.xml.000.enc $XOFF 3 > /dev/null

hdr "Both backup files are back to their original bytes"
sha256sum $C $N | diff - sums-before.txt && echo "identical to the sums taken before the runs"
rm -rf t v
echo "[[RESTORE-END $(date -u +%FT%TZ)]]"
