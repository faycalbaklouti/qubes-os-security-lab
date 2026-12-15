#!/bin/bash
# EXP-U28-ver finding 02, part 2: the emergency restore page on a non-Qubes system (Debian 13 container),
# on untouched backups and on backups with one bit flipped by flip.py (no passphrase), then the patched steps.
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
echo "== F02b host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
incont sh -c '. /etc/os-release; echo "restore system: container $PRETTY_NAME, $(scrypt --version), $(gzip --version | head -1), $(tar --version | head -1)"'
echo "backup files (made by qvm-backup on bare-metal Qubes OS 4.3.2, see the backup log):"
sha256sum $C $N | tee sums-before.txt
echo "files in the qube when it was backed up:"; cat f02-orig-sha.txt
VMC=$(tar -i -tf $C | grep 'private.img.000.enc' | cut -d/ -f1); VMN=$(tar -i -tf $N | grep 'private.img.000.enc' | cut -d/ -f1)
echo "members of the compressed backup:"; tar -i -tvf $C | awk '{print "    " $3, $6}'

hdr "1. page as written, untouched compressed backup (steps 1-8)"
rm -rf ref; steps ref $C page all
echo "--- files inside the restored private.img (read with debugfs, no mount):"; sha256_of_test_files_in_image ref/$VMC/private.img
REFSUM=$(sha256sum ref/$VMC/private.img | cut -d' ' -f1); echo "sha256 of restored private.img: $REFSUM"

hdr "2. page as written, 16 backups that differ from the original in one bit of private.img.000.enc"
echo "(bit positions picked at random by flip.py, seeds 1-16; each flip is undone after its run)"
mkdir -p trials; ok0=0; nz=0; written=0; CLEAN=""; declare -a OFFS
for i in $(seq 1 16); do
  F=$(python3 $S/flip.py $C $VMC/private.img.000.enc random $((i % 8)) $i); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  OFFS[$i]=$OFF
  rm -rf t; mkdir t; cp ref/backup-header ref/qubes.xml t/
  steps t $C page 8 > trials/c-$i.txt
  st=$(sed -n 's/^\[step 8 exit status \([0-9]*\)\]/\1/p' trials/c-$i.txt)
  msgs=$(grep -E '^(scrypt|gzip|tar):' trials/c-$i.txt | sed -e 's/^gzip: stdin: /gzip: /' | tr '\n' ';' | cut -c1-170)
  if [ -e t/$VMC/private.img ]; then
    written=$((written+1)); sz=$(stat -c %s t/$VMC/private.img)
    diffb=$(cmp -l ref/$VMC/private.img t/$VMC/private.img 2>/dev/null | wc -l)
    img="private.img written, $sz bytes, $diffb byte(s) differ from the untouched restore"
  else img="no private.img"; fi
  [ "$st" = 0 ] && ok0=$((ok0+1)) || nz=$((nz+1))
  printf 'run %2d  bit %d of byte %-9s step 8 exit %s  %s  | %s\n' $i $((i % 8)) "$OFF" "$st" "$img" "$msgs"
  if [ "$st" = 0 ] && [ -z "$CLEAN" ]; then CLEAN=$i; echo "        files inside that private.img:"; sha256_of_test_files_in_image t/$VMC/private.img | sed -e 's/^/        /'; fi
  python3 $S/flip.py $C $VMC/private.img.000.enc $OFF $((i % 8)) > /dev/null
done
echo "summary: 16 runs; private.img written in $written; step 8 exit status 0 in $ok0, non-zero in $nz"
echo "backup restored to its original bytes: $(sha256sum $C | cut -d' ' -f1)"

hdr "3. page's steps without gzip -d, untouched uncompressed backup (qvm-backup --no-compress)"
rm -rf refn; steps refn $N nogzip all
echo "--- files inside the restored private.img:"; sha256_of_test_files_in_image refn/$VMN/private.img

hdr "4. same steps, 8 uncompressed backups that differ in one bit of private.img.000.enc"
okn=0
for i in $(seq 1 8); do
  F=$(python3 $S/flip.py $N $VMN/private.img.000.enc random $((i % 8)) $((100+i))); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  rm -rf t; mkdir t; cp refn/backup-header refn/qubes.xml t/
  steps t $N nogzip 8 > trials/n-$i.txt
  st=$(sed -n 's/^\[step 8 exit status \([0-9]*\)\]/\1/p' trials/n-$i.txt)
  msgs=$(grep -E '^(scrypt|gzip|tar):' trials/n-$i.txt | tr '\n' ';' | cut -c1-170)
  if [ -e t/$VMN/private.img ]; then diffb=$(cmp -l refn/$VMN/private.img t/$VMN/private.img 2>/dev/null | wc -l); img="private.img written, $(stat -c %s t/$VMN/private.img) bytes, $diffb byte(s) differ"; else img="no private.img"; fi
  [ "$st" = 0 ] && okn=$((okn+1))
  printf 'run %2d  bit %d of byte %-9s step 8 exit %s  %s  | %s\n' $i $((i % 8)) "$OFF" "$st" "$img" "$msgs"
  python3 $S/flip.py $N $VMN/private.img.000.enc $OFF $((i % 8)) > /dev/null
done
echo "summary: 8 runs; step 8 exit status 0 in $okn"
echo "backup restored to its original bytes: $(sha256sum $N | cut -d' ' -f1)"

hdr "5a. patched steps 6 and 8, untouched compressed backup"
rm -rf p1; steps p1 $C patched all
echo "sha256 of restored private.img: $(sha256sum p1/$VMC/private.img | cut -d' ' -f1)   (page as written gave $REFSUM)"

CL=${CLEAN:-1}; CLOFF=${OFFS[$CL]}
hdr "5b. patched step 8, backup with the bit of run $CL flipped again"
python3 $S/flip.py $C $VMC/private.img.000.enc $CLOFF $((CL % 8))
rm -rf p2; mkdir p2; cp ref/backup-header ref/qubes.xml p2/
steps p2 $C patched 8
hdr "5c. patch reverted: the page's step 8 on that same modified backup"
rm -rf p3; mkdir p3; cp ref/backup-header ref/qubes.xml p3/
steps p3 $C page 8
[ -e p3/$VMC/private.img ] && echo "differs from the untouched restore in $(cmp -l ref/$VMC/private.img p3/$VMC/private.img 2>/dev/null | wc -l) byte(s)"
python3 $S/flip.py $C $VMC/private.img.000.enc $CLOFF $((CL % 8)) > /dev/null

hdr "6. step 6 (qubes.xml): one bit of qubes.xml.000.enc flipped; page as written, then patched"
F=$(python3 $S/flip.py $C qubes.xml.000.enc random 3 7); echo "$F"; OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
rm -rf x1; steps x1 $C page all | sed -n '/step 5/,$p' | head -12
rm -rf x2; steps x2 $C patched all | sed -n '/step 5/,$p' | head -12
python3 $S/flip.py $C qubes.xml.000.enc $OFF 3 > /dev/null

hdr "7. both backup files are back to their original bytes"
sha256sum $C $N | diff - sums-before.txt && echo "identical to the sums taken before the runs"
rm -rf t
echo "[[F02b-END $(date -u +%FT%TZ)]]"
