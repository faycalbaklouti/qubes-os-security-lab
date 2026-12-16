#!/bin/bash
set -u
backup_pass=$(cat /pass)
backup_id=20261214T000000-1234
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip)"
echo "Synthetic archives in the backup's layout (a 3 MB random private.img, tar, split in two parts, each part"
echo "encrypted with scrypt enc under the passphrase \$backup_id!vm1/private.img.NNN!\$backup_pass), so that the last"
echo "part holds no file data. One byte of the last part is changed. The commands are the changed step 8 of the page."
mkpart() { echo "$backup_id!$1!$backup_pass" | scrypt enc -P -t 0.05 $1 $1.enc && rm $1; }
synth() {
  rm -rf /work; mkdir -p /work/src/vm1 /work/vm1; cd /work/src
  head -c 3000000 /dev/urandom > vm1/private.img
  if [ $1 = gz ]; then tar -cf - vm1/private.img | gzip -1 > ../stream; else tar -cf - vm1/private.img > ../stream; fi
  cd /work; local n=$(stat -c %s stream) tail=$2
  head -c $((n - tail)) stream > vm1/private.img.000; tail -c $tail stream > vm1/private.img.001; rm stream
  mkpart vm1/private.img.000; mkpart vm1/private.img.001
  printf '\x5a' | dd of=vm1/private.img.001.enc bs=1 seek=$((96 + tail / 2)) conv=notrunc status=none
  echo
  echo "--- $3: the last part holds the final $tail bytes of the stream ($4)"
}
synth nogz 1024 "uncompressed" "zero bytes that end the tar archive, after the file data"
sed -e 's|vm20/|vm1/|' /data/cmds/changed/nogz/step8.sh > /tmp-step8.sh; . /tmp-step8.sh
cmp -s vm1/private.img src/vm1/private.img && echo "private.img is complete and identical to the original" || echo "private.img differs from the original or is missing"
synth gz 8 "gzip" "gzip's checksum and length"
sed -e 's|vm20/|vm1/|' /data/cmds/changed/gz/step8.sh > /tmp-step8.sh; . /tmp-step8.sh
cmp -s vm1/private.img src/vm1/private.img && echo "private.img is complete and identical to the original" || echo "private.img differs from the original or is missing"
echo "[[LAST-PART-END]]"
