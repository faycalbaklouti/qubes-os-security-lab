#!/bin/bash
# EXP-U28-ver finding 02: the commands of backup-emergency-restore-v4.rst (qubes-doc main 43dfee9c), steps 1 to 8.
# Runs inside the Debian 13 container (a GNU/Linux system without Qubes tools), in an empty work directory.
# usage: page-steps.sh BACKUPFILE QUBE MODE STEPS
#   MODE  = page     : steps 6 and 8 exactly as the page has them
#           patched  : steps 6 and 8 as in the proposed patch
#           nogzip   : the page's steps 6 and 8 without "gzip -d |" (needed for a backup made with compression off)
#   STEPS = all | 8  : "8" skips steps 1-6 and reuses backup_id from the header already in the directory
# The passphrase comes from /pass (the page: read -r backup_pass).
BK=$1; QUBE=$2; MODE=$3; STEPS=${4:-all}
backup_pass=$(cat /pass)
set +H
if [ "$STEPS" = all ]; then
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
if [ "$STEPS" = all ]; then
  rm -f qubes.xml qubes.xml.000
  case $MODE in
  page)
    echo '[step 6, page] echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv'
    echo "$backup_id!qubes.xml.000!$backup_pass" |\
        scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv
    echo "[step 6 exit status $?]"
    ;;
  nogzip)
    echo '[step 6, page without gzip -d] echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc | tar -xv'
    echo "$backup_id!qubes.xml.000!$backup_pass" |\
        scrypt dec -P qubes.xml.000.enc | tar -xv
    echo "[step 6 exit status $?]"
    ;;
  patched)
    echo '[step 6, patched] echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc qubes.xml.000 && gzip -d < qubes.xml.000 | tar -xv'
    echo "$backup_id!qubes.xml.000!$backup_pass" |\
        scrypt dec -P qubes.xml.000.enc qubes.xml.000 && \
        gzip -d < qubes.xml.000 | tar -xv
    echo "[step 6 exit status $?]"
    ;;
  esac
  ls -la qubes.xml 2>&1
  [ -s qubes.xml ] || { echo "[no qubes.xml: stopping here]"; exit 0; }
  echo "[step 7] xmlstarlet listing (qubes with a backup-path only)"
  xmlstarlet sel -T -t -m //domain \
      -v 'concat(.//property[@name="name"], " ", .//feature[@name="backup-path"])' \
      -n qubes.xml | grep ' vm'
fi
vm=$(xmlstarlet sel -T -t -m //domain -v 'concat(.//property[@name="name"], " ", .//feature[@name="backup-path"])' -n qubes.xml | awk -v q="$QUBE" '$1==q{print $2}')
rm -rf "$vm"
echo "[step 7] tar -i -xvf $(basename $BK) $vm"
tar -i -xvf $BK $vm | sed -e 's/^/    /'
case $MODE in
page)
  echo "[step 8, page] find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do f_dec=\${f_enc%.enc}; echo \"\$backup_id!\$f_dec!\$backup_pass\" | scrypt dec -P \$f_enc || break; done | gzip -d | tar -xv"
  find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
      done | gzip -d | tar -xv
  st=$?
  echo "[step 8 exit status $st]"
  ;;
nogzip)
  echo "[step 8, page without gzip -d] find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do ...; scrypt dec -P \$f_enc || break; done | tar -xv"
  find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
      done | tar -xv
  st=$?
  echo "[step 8 exit status $st]"
  ;;
patched)
  echo "[step 8, patched, first command] (find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do ...; scrypt dec -P \$f_enc > /dev/null || exit 1; done) && echo \"All parts verified\""
  (find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1; \
      done) && echo "All parts verified"
  st=$?
  echo "[step 8 first command exit status $st]"
  if [ $st -eq 0 ]; then
    echo "[step 8, patched, second command (run because the first printed All parts verified)]"
    find $vm -name 'private.img.*.enc' | sort -V | while read f_enc; do \
        f_dec=${f_enc%.enc}; \
        echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
        done | gzip -d | tar -xv
    st=$?
    echo "[step 8 second command exit status $st]"
  else
    echo "[step 8: second command not run, as the patched page says]"
  fi
  ;;
esac
if [ -e ${vm}private.img ]; then
  ls -la ${vm}private.img | sed -e 's/^/    /'
else
  echo "    no ${vm}private.img was written"
fi
