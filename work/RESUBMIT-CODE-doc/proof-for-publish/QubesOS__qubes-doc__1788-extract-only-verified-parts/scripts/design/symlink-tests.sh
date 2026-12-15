#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip bash)"
VM=$1
loop() {
  local variant=$1
  find $VM/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      case $variant in
      fdec)   echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc $f_dec || break; cat $f_dec || break; rm $f_dec;;
      rmfdec) rm -f $f_dec; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc $f_dec || break; cat $f_dec || break; rm $f_dec;;
      cwd)    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc private.img.part || break; cat private.img.part || break; rm private.img.part;;
      twice)  echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null && echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break;;
      esac
      done | gzip -d | tar -xv
  echo "    [exit status $?]"
}
run() {
  local arch=$1 variant=$2
  rm -rf /work/t1; mkdir -p /work/t1; cd /work/t1
  echo "my own file, not part of the backup" > victim.txt; before=$(sha256sum victim.txt | cut -d' ' -f1)
  echo "--- archive $arch, loop variant $variant"
  tar -i -xf /evil/$arch backup-header 2>&1 | sed -e 's/^/    step1: /'
  backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  echo "    [step 7] tar -i -xvf $arch $VM/"; tar -i -xvf /evil/$arch $VM/ 2>&1 | sed -e 's/^/      /'
  ls -l . $VM/ 2>&1 | grep -E -- '->|total|private' | sed -e 's/^/      /'
  loop $variant 2>&1 | sed -e 's/^/    | /'
  after=$(sha256sum victim.txt 2>/dev/null | cut -d' ' -f1)
  echo "    victim.txt: $(stat -c %s victim.txt 2>/dev/null) bytes, $([ "$before" = "$after" ] && echo unchanged || echo OVERWRITTEN)"
  if [ -e $VM/private.img ]; then echo "    private.img: $(stat -c %s $VM/private.img) bytes, sha256 $(sha256sum $VM/private.img | cut -c1-16)"; else echo "    no private.img"; fi
}
for arch in evil-rel.tar evil-abs.tar; do for v in fdec rmfdec twice; do run $arch $v; done; done
for v in cwd twice; do run evil-dot.tar $v; done
echo
echo "######## step 1 with a symlink named backup-header pointing to '.', then members below it"
rm -rf /work/t4; mkdir /work/t4; cd /work/t4
echo "my own file" > victim.txt; echo "my other file" > victim2.txt
echo "[step 1] tar -i -xvf evil-step1.tar backup-header backup-header.hmac qubes.xml.000.enc"
tar -i -xvf /evil/evil-step1.tar backup-header backup-header.hmac qubes.xml.000.enc 2>&1 | sed -e 's/^/    /'
ls -la | sed -e 's/^/    /'
echo "[[SYMLINK-TESTS-END]]"
