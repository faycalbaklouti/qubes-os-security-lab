#!/bin/bash
set -u
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
. scripts/lib.sh
mkdir -p trials s6
BK=s6/backup
echo "the copy starts with the backup's original bytes: $(sha256sum $BK | cut -d' ' -f1 | grep -q -F -f - sums-before.txt && echo yes || echo NO)"
hdr "Step 6 (qubes.xml): 16 runs, each with one bit of qubes.xml.000.enc flipped in a copy of the compressed backup"
ORIG=$(sha256sum ref-c/qubes.xml | cut -d' ' -f1); echo "qubes.xml of the untouched backup: sha256 $ORIG"
pw=0; pz=0; cw=0; cz=0
for i in $(seq 1 16); do
  F=$(flip $BK qubes.xml.000.enc random $((i % 8)) $((400 + i))); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  for arm in page changed; do
    rm -rf s6/t; steps s6/t $BK $arm/gz 6 > trials/step6-$i-$arm.txt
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
  flip $BK qubes.xml.000.enc $OFF $((i % 8)) > /dev/null
done
echo "summary: 16 runs; page as written wrote qubes.xml in $pw and exited 0 in $pz; with this change qubes.xml was written in $cw and the command exited 0 in $cz"
echo "the copy is back to the backup's original bytes: $(sha256sum $BK | cut -d' ' -f1 | grep -q -F -f - sums-before.txt && echo yes || echo NO)"
rm -rf s6
echo "[[STEP6-END $(date -u +%FT%TZ)]]"
