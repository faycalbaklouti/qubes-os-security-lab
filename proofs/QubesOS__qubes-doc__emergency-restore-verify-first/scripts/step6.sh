#!/bin/bash
# Step 6 of qubes-doc backup-emergency-restore-v4.rst alone, run in the Debian 13 container in a directory that holds
# backup-header and qubes.xml.000.enc. usage: step6.sh page|changed   (passphrase in /pass)
backup_pass=$(cat /pass)
backup_id=$(sed -n 's/^backup-id=//p' backup-header)
set +H
rm -f qubes.xml qubes.xml.000
if [ "$1" = page ]; then
  echo "$backup_id!qubes.xml.000!$backup_pass" |\
      scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv
else
  echo "$backup_id!qubes.xml.000!$backup_pass" |\
      scrypt dec -P qubes.xml.000.enc qubes.xml.000 && \
      gzip -d < qubes.xml.000 | tar -xv
fi
echo "[step 6 exit status $?]"
if [ -e qubes.xml ]; then
  echo "qubes.xml written, sha256 $(sha256sum qubes.xml | cut -d' ' -f1)"
  xmlstarlet val -q qubes.xml && echo "qubes.xml parses" || echo "qubes.xml does not parse"
else
  echo "no qubes.xml"
fi
