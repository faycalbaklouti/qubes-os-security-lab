#!/bin/bash
set -u
W=/root/e2e/RESUBMIT-CODE-doc
cd $W || exit 2
exec 9>>/root/e2e/LOCK
flock -w 1800 9 || { echo "lock not acquired within 30 minutes"; echo "[[TIMING-END no-lock]]"; exit 3; }
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-doc START (lock only, no package swap, no qube): scrypt dec timing on three backup parts in $W" >> /root/e2e/SWAP.log
now() { date +%s.%N; }
since() { awk "BEGIN{printf \"%.2f\", $(now) - $1}"; }
backup_pass=$(cat pass)
backup_id=$(sed -n 's/^backup-id=//p' backup-header)
{
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "Qubes OS $(cut -d' ' -f3 /etc/qubes-release 2>/dev/null) dom0 on bare metal: $(rpm -q scrypt qubes-core-dom0 | tr '\n' ' ')"
echo "Xen $(xl info xen_version); $(lscpu | sed -n 's/^Model name: *//p'); dom0 vCPUs: $(nproc); dom0 memory: $(awk '/MemTotal/{print int($2/1024) " MiB"}' /proc/meminfo)"
echo "kernel samepage merging (KSM), /sys/kernel/mm/ksm/run: $(cat /sys/kernel/mm/ksm/run) (0 = off); pages_sharing: $(cat /sys/kernel/mm/ksm/pages_sharing)"
echo "load average before: $(cut -d' ' -f1-3 /proc/loadavg); other domains: $(xl list | sed -n '3,$p' | wc -l), running: $(xl list | sed -n '3,$p' | awk '$5 ~ /r/' | wc -l)"
echo "parts of a backup made by qvm-backup on Qubes OS 4.3.2 (default compression):"
for f in vm20/private.img.000 vm20/private.img.001 qubes.xml.000; do echo "    $f.enc  $(stat -c %s $f.enc) bytes"; done
echo
echo "######## 1. One scrypt run per part, output discarded (3 runs each)"
for f in vm20/private.img.000 vm20/private.img.001 qubes.xml.000; do
  for i in 1 2 3; do
    s=$(now); echo "$backup_id!$f!$backup_pass" | scrypt dec -v -P $f.enc > /dev/null 2> err.txt; rc=$?
    echo "$f.enc: scrypt dec exit $rc in $(since $s) s$([ $i = 1 ] && echo "; $(grep -o 'N = [0-9]*; r = [0-9]*; p = [0-9]*' err.txt), $(grep -o 'at least [0-9]* MB of memory' err.txt)")"
  done
done
f=vm20/private.img.000
echo
echo "######## 2. The form of this change, per part: decrypt to a file from mktemp, cat it, rm (100 MiB part, 3 runs; /tmp is $(stat -f -c %T /tmp))"
for i in 1 2 3; do
  s=$(now); tmp=$(mktemp); echo "$backup_id!$f!$backup_pass" | scrypt dec -P $f.enc "$tmp" && cat "$tmp" > /dev/null; rc=$?; rm "$tmp"
  echo "$f.enc: exit $rc in $(since $s) s"
done
echo
echo "######## 3. Two scrypt runs per part, no file: first to /dev/null, then into the pipe (100 MiB part, 3 runs)"
for i in 1 2 3; do
  s=$(now); echo "$backup_id!$f!$backup_pass" | scrypt dec -P $f.enc /dev/null && echo "$backup_id!$f!$backup_pass" | scrypt dec -P $f.enc > /dev/null; rc=$?
  echo "$f.enc: exit $rc in $(since $s) s"
done
echo
echo "load average after: $(cut -d' ' -f1-3 /proc/loadavg); files left in /tmp by this script: $(ls /tmp | grep -c '^tmp\.')"
echo "[[TIMING-END $(date -u +%FT%TZ)]]"
} 2>&1 | tee $W/timing.out
cd /root/e2e && rm -rf $W
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-doc END: $W removed: $([ -e $W ] && echo no || echo yes); no qube created, no package changed" >> /root/e2e/SWAP.log
