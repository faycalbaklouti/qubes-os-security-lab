#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
VM=$1; BK=/copy/backup
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip bash); backup copy sha256 $(sha256sum $BK | cut -c1-16)"
echo "######## mktemp fails (TMPDIR points to a directory that doesn't exist): the changed step 8 as on the page, and the same with the quotes around \$tmp removed"
printf '\x5a' > /work-flip
for form in quoted unquoted; do
  rm -rf /work/t; mkdir -p /work/t; cd /work/t; tar -i -xf $BK backup-header $VM/; backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  dd if=/work-flip of=$VM/private.img.000.enc bs=1 seek=50000000 conv=notrunc status=none
  if [ $form = quoted ]; then cp /cmds/changed/gz/step8.sh /work/step8.sh; else sed -e 's/"\$tmp"/$tmp/g' /cmds/changed/gz/step8.sh > /work/step8.sh; fi
  echo "--- $form: $(grep 'scrypt dec' /work/step8.sh)"
  export TMPDIR=/nonexistent
  . /work/step8.sh < /dev/null 2>&1 | sed -e 's/^/    | /'
  unset TMPDIR
  if [ -e $VM/private.img ]; then echo "    private.img written: $(stat -c %s $VM/private.img) bytes (the first part of this backup was modified)"; else echo "    no private.img written"; fi
done
echo "[[MKTEMP-FAILS-END]]"
