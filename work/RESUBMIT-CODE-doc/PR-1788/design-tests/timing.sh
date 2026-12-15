#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
BK=$(ls /data/c/qubes-2* | head -1)
mkdir -p /work && cd /work
tar -i -xf $BK backup-header; backup_id=$(sed -n 's/^backup-id=//p' backup-header)
VM=$(tar -i -tf $BK | grep 'private.img.000.enc' | cut -d/ -f1); tar -i -xf $BK $VM/ qubes.xml.000.enc
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt); cpus: $(nproc); mem: $(awk '/MemTotal/{print int($2/1024) " MiB"}' /proc/meminfo)"
for f in $VM/private.img.000 $VM/private.img.001 qubes.xml.000; do
  for i in 1 2; do
    s=$(date +%s.%N)
    echo "$backup_id!$f!$backup_pass" | scrypt dec -v -P $f.enc > /dev/null 2> err.txt; rc=$?
    e=$(date +%s.%N)
    echo "$f.enc ($(stat -c %s $f.enc) bytes): scrypt dec to /dev/null exit $rc in $(echo "$e - $s" | bc 2>/dev/null || python3 -c "print(round($e - $s, 2))" 2>/dev/null || awk "BEGIN{print $e - $s}") s; $(tr '\n' ' ' < err.txt)"
  done
done
s=$(date +%s.%N); echo "$backup_id!$VM/private.img.000!$backup_pass" | scrypt dec -P $VM/private.img.000.enc /work/part; cat /work/part > /dev/null; rm /work/part; e=$(date +%s.%N)
echo "decrypt 000 to a file, cat it, remove it: $(awk "BEGIN{print $e - $s}") s"
