#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip bash)"
echo "scrypt usage text:"; scrypt 2>&1 | sed -e 's/^/    /' | head -8
for arm in prhead changed; do
  rm -rf /work/s6; mkdir -p /work/s6; cd /work/s6
  echo "my own file, not part of the backup" > victim.txt; before=$(sha256sum victim.txt | cut -d' ' -f1)
  echo
  echo "--- step 6 of $([ $arm = prhead ] && echo 'the open pull request head 5a2771e9 (decrypts to qubes.xml.000 in the working directory)' || echo 'the new commit (decrypts to a file from mktemp)')"
  echo "[step 1] tar -i -xvf modified-backup backup-header backup-header.hmac qubes.xml.000.enc"
  tar -i -xvf /evil/evil-step1.tar backup-header backup-header.hmac qubes.xml.000.enc 2>&1 | sed -e 's/^/    /'
  ls -l | grep -- '->' | sed -e 's/^/    planted by step 1: /'
  backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  sed -e 's/^/    command: /' /cmds6/$arm-step6.sh | grep -v 'echo "\['
  . /cmds6/$arm-step6.sh 2>&1 | sed -e 's/^/    | /'
  after=$(sha256sum victim.txt | cut -d' ' -f1)
  echo "    victim.txt: $(stat -c %s victim.txt) bytes, $([ "$before" = "$after" ] && echo unchanged || echo OVERWRITTEN)"
  echo "    qubes.xml: $([ -e qubes.xml ] && sha256sum qubes.xml | cut -c1-16 || echo none); files left in /tmp: $(ls -A /tmp | wc -l)"
done
echo "[[STEP6-LINK-TEST-END]]"
