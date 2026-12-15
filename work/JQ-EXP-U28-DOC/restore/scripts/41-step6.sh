#!/bin/bash
# qubes-doc backup-emergency-restore-v4.rst, step 6 (qubes.xml) only: 16 copies of the compressed backup, each with one bit
# of qubes.xml.000.enc flipped by flip.py (no passphrase); the page's step 6 and the changed step 6 on each copy.
set -u
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
S=$W/scripts
IMG=localhost/emergency-restore-test
C=$(ls c/qubes-2* | head -1)
echo "######## Step 6 (qubes.xml): 16 copies of the compressed backup with one bit of qubes.xml.000.enc flipped"
echo "restore host: boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
sha256sum $C | diff -q - <(grep ' c/' sums-before.txt) > /dev/null && echo "the compressed backup starts with its original bytes"
ORIG=$(sha256sum ref/qubes.xml | cut -d' ' -f1); echo "qubes.xml of the untouched backup: sha256 $ORIG"
pw=0; pz=0; cw=0; cz=0
mkdir -p trials
for i in $(seq 1 16); do
  F=$(python3 $S/flip.py $C qubes.xml.000.enc random $((i % 8)) $((400 + i))); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  for mode in page changed; do
    rm -rf s6; mkdir s6; (cd s6 && tar -i -xf ../$C backup-header qubes.xml.000.enc)
    podman run --rm --network none -v $W:/data -v $W/pass:/pass:ro -v $S/step6.sh:/step6.sh:ro -w /data/s6 $IMG bash /step6.sh $mode > trials/step6-$i-$mode.txt 2>&1
  done
  pst=$(sed -n 's/^\[step 6 exit status \([0-9]*\)\]/\1/p' trials/step6-$i-page.txt)
  pq=$(grep -E '^(no qubes.xml|qubes.xml parses|qubes.xml does not parse)' trials/step6-$i-page.txt | tr '\n' ' ')
  grep -q "^qubes.xml written, sha256 $ORIG" trials/step6-$i-page.txt && pq="$pq(same as the untouched qubes.xml)" || { grep -q '^qubes.xml written' trials/step6-$i-page.txt && pq="$pq(differs from the untouched qubes.xml)"; }
  cst=$(sed -n 's/^\[step 6 exit status \([0-9]*\)\]/\1/p' trials/step6-$i-changed.txt)
  cq=$(grep -E '^no qubes.xml|^qubes.xml written' trials/step6-$i-changed.txt | cut -c1-17)
  pmsg=$(grep -E '^(scrypt|gzip|tar):' trials/step6-$i-page.txt | sed -e 's/^gzip: stdin: /gzip: /' | sort -u | tr '\n' ';')
  printf 'run %2d  bit %d of byte %-5s  page as written: exit %s, %s| %s\n' $i $((i % 8)) "$OFF" "$pst" "$pq" "$pmsg"
  printf '        %-19s  with this change: exit %s, %s\n' "" "$cst" "$cq"
  grep -q '^qubes.xml written' trials/step6-$i-page.txt && pw=$((pw + 1))
  [ "$pst" = 0 ] && pz=$((pz + 1))
  grep -q '^qubes.xml written' trials/step6-$i-changed.txt && cw=$((cw + 1))
  [ "$cst" = 0 ] && cz=$((cz + 1))
  python3 $S/flip.py $C qubes.xml.000.enc $OFF $((i % 8)) > /dev/null
done
echo "summary: 16 runs; page as written wrote qubes.xml in $pw and exited 0 in $pz; with this change qubes.xml was written in $cw and the command exited 0 in $cz"
sha256sum $C | diff -q - <(grep ' c/' sums-before.txt) > /dev/null && echo "the compressed backup is back to its original bytes"
rm -rf s6
echo "[[STEP6-END $(date -u +%FT%TZ)]]"
