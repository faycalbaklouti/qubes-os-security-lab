#!/bin/bash
# backup-emergency-restore-v4.rst, part 3: one bit flipped in the LAST part of the backup (private.img.001.enc),
# where the page's step 8 has no later part to miss. Page as written, patched steps, page again; compressed and uncompressed backups.
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver/restore; cd $W
S=/srv/qubes-lab/runs/EXP-U28-ver/scripts
Q=e2e-u28v-bk
C=$(ls c/qubes-2* | head -1); N=$(ls n/qubes-2* | head -1)
hdr() { echo; echo "######## $*"; }
steps() {
  local workdir=$1 backupfile=$2 mode=$3 which_steps=$4
  mkdir -p $W/$workdir
  podman run --rm --network none -v $W:/data -v $S/page-steps.sh:/page-steps.sh:ro -v $W/pass:/pass:ro -w /data/$workdir u28v-restore bash /page-steps.sh /data/$backupfile $Q $mode $which_steps 2>&1
}
incont() { podman run --rm --network none -v $W:/data -w /data u28v-restore "$@" 2>&1; }
sha256_of_test_files_in_image() {
  local image=$1
  incont sh -c "rm -rf /tmp/d; mkdir /tmp/d; for f in notes.txt text.b64 random.bin; do debugfs -R \"dump /home/user/\$f /tmp/d/\$f\" /data/$image >/dev/null 2>&1; done; cd /tmp/d; sha256sum notes.txt text.b64 random.bin 2>&1"
}
trial() {
  local backup=$1 vm=$2 mode=$3 ref=$4 label=$5 i=$6 seed=$7
  local F OFF st msgs img
  F=$(python3 $S/flip.py $backup $vm/private.img.001.enc random $((i % 8)) $seed); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  rm -rf t; mkdir t; cp $ref/backup-header $ref/qubes.xml t/
  steps t $backup $mode 8 > trials/$label-$i.txt
  st=$(sed -n 's/^\[step 8 exit status \([0-9]*\)\]/\1/p' trials/$label-$i.txt)
  msgs=$(grep -E '^(scrypt|gzip|tar):' trials/$label-$i.txt | sed -e 's/^gzip: stdin: /gzip: /' | tr '\n' ';' | cut -c1-150)
  if [ -e t/$vm/private.img ]; then img="private.img written, $(stat -c %s t/$vm/private.img) bytes, $(cmp -l $ref/$vm/private.img t/$vm/private.img 2>/dev/null | wc -l) byte(s) differ from the untouched restore"; else img="no private.img"; fi
  printf 'run %2d  bit %d of byte %-9s step 8 exit %s  %s  | %s\n' $i $((i % 8)) "$OFF" "$st" "$img" "$msgs"
  LASTOFF=$OFF; LASTST=$st
  python3 $S/flip.py $backup $vm/private.img.001.enc $OFF $((i % 8)) > /dev/null
}
echo "== host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
sha256sum $C $N | diff - sums-before.txt && echo "both backups start with their original bytes"
VMC=$(tar -i -tf $C | grep 'private.img.000.enc' | cut -d/ -f1); VMN=$(tar -i -tf $N | grep 'private.img.000.enc' | cut -d/ -f1)
mkdir -p trials

hdr "A. page as written, compressed backup, 8 backups that differ in one bit of the last part"
okc=0; KEEP=""
for i in $(seq 1 8); do trial $C $VMC page ref lastc $i $((200+i)); if [ "$LASTST" = 0 ]; then okc=$((okc+1)); [ -z "$KEEP" ] && { KEEP=$i; KEEPOFF=$LASTOFF; }; fi; done
echo "summary: step 8 exit status 0 in $okc of 8 runs"

hdr "B. page's steps without gzip -d, uncompressed backup, 8 backups that differ in one bit of the last part"
okn=0
for i in $(seq 1 8); do trial $N $VMN nogzip refn lastn $i $((300+i)); [ "$LASTST" = 0 ] && okn=$((okn+1)); done
echo "summary: step 8 exit status 0 in $okn of 8 runs"

K=${KEEP:-1}; [ -n "${KEEPOFF:-}" ] || KEEPOFF=$(python3 $S/flip.py $C $VMC/private.img.001.enc random $((K % 8)) $((200+K)) | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
[ -n "$KEEP" ] || python3 $S/flip.py $C $VMC/private.img.001.enc $KEEPOFF $((K % 8)) > /dev/null
hdr "C1. page as written, full output, compressed backup with the bit of run $K flipped (byte $KEEPOFF of private.img.001.enc)"
python3 $S/flip.py $C $VMC/private.img.001.enc $KEEPOFF $((K % 8))
rm -rf q1; mkdir q1; cp ref/backup-header ref/qubes.xml q1/
steps q1 $C page 8
if [ -e q1/$VMC/private.img ]; then
  echo "differs from the untouched restore in $(cmp -l ref/$VMC/private.img q1/$VMC/private.img 2>/dev/null | wc -l) byte(s); files inside it:"
  sha256_of_test_files_in_image q1/$VMC/private.img
  echo "files in the qube when it was backed up:"; grep -E "^[0-9a-f]{64}" f02-orig-sha.txt
fi
hdr "C2. patched step 8 on that same modified backup"
rm -rf q2; mkdir q2; cp ref/backup-header ref/qubes.xml q2/
steps q2 $C patched 8
hdr "C3. patch reverted: the page's step 8 again on that same modified backup"
rm -rf q3; mkdir q3; cp ref/backup-header ref/qubes.xml q3/
steps q3 $C page 8 | tail -8
python3 $S/flip.py $C $VMC/private.img.001.enc $KEEPOFF $((K % 8)) > /dev/null

hdr "D. both backup files are back to their original bytes"
sha256sum $C $N | diff - sums-before.txt && echo "identical to the sums taken before the runs"
rm -rf t
echo "[[F02c-END $(date -u +%FT%TZ)]]"
