#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
VM=$1
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip bash)"
echo "the commands under test (cmds/changed/gz/step8.sh, generated from the page at the new commit):"; sed -e 's/^/    /' /cmds/changed/gz/step8.sh
for arch in evil-rel.tar evil-abs.tar evil-dot.tar; do
  rm -rf /work/t1; mkdir -p /work/t1; cd /work/t1
  echo "my own file, not part of the backup" > victim.txt; before=$(sha256sum victim.txt | cut -d' ' -f1)
  echo "--- archive $arch"
  tar -i -xf /evil/$arch backup-header 2>&1 | sed -e 's/^/    step1: /'
  backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  echo "    [step 7] tar -i -xvf $arch $VM/"; tar -i -xvf /evil/$arch $VM/ 2>&1 | sed -e 's/^/      /'
  ls -l . $VM/ 2>&1 | grep -E -- '->' | sed -e 's/^/      planted: /'
  . /cmds/changed/gz/step8.sh 2>&1 | sed -e 's/^/    | /'
  after=$(sha256sum victim.txt 2>/dev/null | cut -d' ' -f1)
  echo "    victim.txt: $(stat -c %s victim.txt 2>/dev/null) bytes, $([ "$before" = "$after" ] && echo unchanged || echo OVERWRITTEN)"
  echo "    private.img: $(stat -c %s $VM/private.img) bytes, sha256 $(sha256sum $VM/private.img | cut -c1-16); files left in /tmp: $(ls -A /tmp | wc -l)"
done
echo "[[FINAL-FORM-TESTS-END]]"
