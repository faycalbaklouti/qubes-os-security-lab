#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
BK=$(ls /data/c/qubes-2* | head -1)
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar gzip bash dash)"
mkdir -p /work && cd /work
tar -i -xf $BK backup-header
backup_id=$(sed -n 's/^backup-id=//p' backup-header)
VM=$(tar -i -tf $BK | grep 'private.img.000.enc' | cut -d/ -f1)

loop_fdec() {
  find $VM/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc $f_dec || break; \
      cat $f_dec; rm $f_dec; \
      done | $1
}
loop_cwd() {
  find $VM/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc private.img.part || break; \
      cat private.img.part || break; rm private.img.part; \
      done | $1
}
loop_page() {
  find $VM/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
      done | $1
}
extract() { gzip -d | tar -xv; }

echo
echo "######## 1. The consumer stops early (here: 'false' in place of tar): how many parts does each loop still decrypt?"
for variant in page fdec cwd; do
  rm -rf /work/t2; mkdir /work/t2; cd /work/t2; cp /work/backup-header .; tar -i -xf $BK $VM/
  rm -f /work/count
  scrypt() { echo x >> /work/count; command scrypt "$@"; }
  case $variant in page) loop_page false;; fdec) loop_fdec false;; cwd) loop_cwd false;; esac 2>&1 | sed -e 's/^/    | /'
  unset -f scrypt
  echo "    $variant: scrypt ran $(wc -l < /work/count) time(s) for $(ls $VM/*.enc | wc -l) parts; files left: $(ls $VM | grep -v enc | tr '\n' ' ') $(ls private.img.part 2>/dev/null)"
done

echo
echo "######## 2. A failed last part that holds no file data (synthetic archive in the backup's layout)"
bid=20261214T000000-1234
mkpart() { echo "$bid!$1!$backup_pass" | scrypt enc -P -t 0.05 $1 $1.enc && rm $1; }
synth() {
  local d=/work/t3; rm -rf $d; mkdir -p $d/src/vm1 $d/vm1; cd $d/src
  head -c 3000000 /dev/urandom > vm1/private.img
  if [ $1 = c ]; then tar -cf - vm1/private.img | gzip -1 > ../stream; else tar -cf - vm1/private.img > ../stream; fi
  cd $d; local n=$(stat -c %s stream) tail=$2
  head -c $((n - tail)) stream > vm1/private.img.000; tail -c $tail stream > vm1/private.img.001; rm stream
  mkpart vm1/private.img.000; mkpart vm1/private.img.001
  printf '\x5a' | dd of=vm1/private.img.001.enc bs=1 seek=$((96 + tail / 2)) conv=notrunc status=none
  echo "--- kind=$1: the last part holds the final $tail bytes of the stream ($3); one byte of it changed"
}
run3() {
  local filt="$1"
  find vm1/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$bid!$f_dec!$backup_pass" | scrypt dec -P $f_enc private.img.part || break; \
      cat private.img.part || break; rm private.img.part; \
      done | $filt | tar -xv
  echo "    [exit status $?]"
}
synth n 1024 "zero bytes that end the tar archive, after the file data"; run3 cat 2>&1 | sed -e 's/^/    | /'
cmp -s vm1/private.img src/vm1/private.img && echo "    image complete and identical to the original"
synth c 8 "gzip's CRC and length"; run3 "gzip -d" 2>&1 | sed -e 's/^/    | /'
cmp -s vm1/private.img src/vm1/private.img && echo "    image complete and identical to the original"
echo "[[DESIGN-TESTS-END]]"
