#!/bin/bash
set -u
backup_pass=$(cat /pass)
BK=/backup
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar bzip2 bash) backup sha256 $(sha256sum $BK | cut -c1-16) (the bzip2 backup)"
echo "######## step 8 of the commit on a backup directory with one added file whose name has a space, and the same command with quotes around \$f_enc"
for form in commit quoted; do
  rm -rf /work/t; mkdir -p /work/t; cd /work/t; tar -i -xf $BK backup-header vm20/; backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  cp vm20/private.img.000.enc 'vm20/private.img.000 x.enc'
  if [ $form = commit ]; then cp /cmds/changed/bz2/step8.sh /work/step8.sh; else sed -e 's/-P \$f_enc "\$tmp"/-P "$f_enc" "$tmp"/' /cmds/changed/bz2/step8.sh > /work/step8.sh; fi
  echo "--- $form: $(grep 'scrypt dec' /work/step8.sh)"
  echo "    order in which the loop reads the names:"; find vm20/ -name 'private.img.*.enc' | sort -V | sed -e 's/^/        [/' -e 's/$/]/'
  . /work/step8.sh < /dev/null 2>&1 | sed -e 's/^/    | /'
  if [ -e vm20/private.img ]; then echo "    private.img written: $(stat -c %s vm20/private.img) bytes"; else echo "    no private.img written"; fi
  echo "    files in the working directory besides backup-header and vm20: $(ls -A | grep -v -e '^backup-header$' -e '^vm20$' | wc -l); files left in /tmp: $(ls -A /tmp | wc -l)"
done
echo "[[NAME-WITH-SPACE-END]]"
