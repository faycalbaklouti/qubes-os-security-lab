#!/bin/bash
BK=$1; CMDS=$2; STEPS=${3:-all}
backup_pass=$(cat /pass)
set +H
if [ "$STEPS" != 8 ]; then
  echo "[step 1] tar -i -xvf $(basename $BK) backup-header backup-header.hmac qubes.xml.000.enc"
  tar -i -xvf $BK backup-header backup-header.hmac qubes.xml.000.enc
  echo "[step 3] verify backup-header"
  echo "backup-header!$backup_pass" |\
      scrypt dec -P backup-header.hmac backup-header.verified && \
      diff -qs backup-header backup-header.verified
  echo "[step 3 exit status $?]"
  echo "[step 4] cat backup-header"
  cat backup-header
fi
backup_id=$(sed -n 's/^backup-id=//p' backup-header)
echo "[step 5] backup_id=$backup_id"
if [ "$STEPS" != 8 ]; then
  rm -f qubes.xml
  echo "[step 6] the commands of $CMDS/step6.sh:"
  . $CMDS/step6.sh
  if [ -e qubes.xml ]; then
    echo "qubes.xml written, sha256 $(sha256sum qubes.xml | cut -d' ' -f1)"
    xmlstarlet val -q qubes.xml && echo "qubes.xml parses" || echo "qubes.xml does not parse"
  else
    echo "no qubes.xml"
  fi
  echo "files left in /tmp after step 6: $(ls -A /tmp | wc -l)"
fi
[ "$STEPS" = 6 ] && exit 0
[ -s qubes.xml ] || { echo "[no qubes.xml: stopping here]"; exit 0; }
echo "[step 7] xmlstarlet listing (qubes with a backup-path only)"
xmlstarlet sel -T -t -m //domain \
    -v 'concat(.//property[@name="name"], " ", .//feature[@name="backup-path"])' \
    -n qubes.xml | grep ' vm'
vm=$(xmlstarlet sel -T -t -m //domain -v './/feature[@name="backup-path"]' -n qubes.xml | grep '^vm' | head -1)
rm -rf "$vm"
echo "[step 7] tar -i -xvf $(basename $BK) $vm"
tar -i -xvf $BK $vm | sed -e 's/^/    /'
echo "[step 8] the commands of $CMDS/step8.sh:"
. $CMDS/step8.sh
if [ -e ${vm}private.img ]; then
  ls -la ${vm}private.img | sed -e 's/^/    /'
else
  echo "    no ${vm}private.img was written"
fi
echo "files left in /tmp after step 8: $(ls -A /tmp | wc -l); files in $vm besides the encrypted parts and private.img: $(ls $vm | grep -v -e '\.enc$' -e '^private.img$' | wc -l)"
