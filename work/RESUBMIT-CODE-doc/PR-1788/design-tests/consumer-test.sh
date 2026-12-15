#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
VM=$1; BK=/copy/backup
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip bash); backup copy sha256 $(sha256sum $BK | cut -c1-16)"
echo "######## the consumer stops early ('false' in place of 'tar -xv'): how often does scrypt still run?"
for arm in page changed; do
  rm -rf /work/t2; mkdir -p /work/t2; cd /work/t2; tar -i -xf $BK backup-header $VM/; backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  rm -f /work/count
  scrypt() { echo x >> /work/count; command scrypt "$@"; }
  sed -e 's/| gzip -d | tar -xv/| false/' /cmds/$arm/gz/step8.sh > /work/step8-false.sh
  . /work/step8-false.sh 2>&1 | sed -e 's/^/    | /'
  unset -f scrypt
  echo "    $arm: scrypt ran $(wc -l < /work/count) time(s) for $(ls $VM/*.enc | wc -l) parts; files left in /tmp: $(ls -A /tmp | wc -l)"
done
echo "[[CONSUMER-TEST-END]]"
