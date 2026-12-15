date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
echo "--- my jobs"; ps -eo pid,ppid,etime,stat,cmd | grep -E 'run2?[.]sh|flock' | grep -v grep
echo "--- lvm/dmsetup/rpm processes"; ps -eo pid,ppid,etime,stat,wchan:32,cmd | grep -E '[l]vm |[d]msetup|[r]pm -U|systemctl reload'
echo "--- D-state tasks"; ps -eo pid,stat,wchan:32,cmd | awk '$2 ~ /^D/'
echo "--- qubesd"; systemctl show -p ActiveState,SubState,StatusText,MainPID qubesd | tr '\n' ' '; echo
echo "--- dm/lvm kernel messages"; dmesg -T | grep -v 'audit' | grep -i -E 'device-mapper|thin|lvm|blocked for more|hung_task|I/O error' | tail -15
echo "--- e2e-rebase-1006 dm devices"
for d in $(dmsetup ls | awk '/e2e--rebase--1006/{print $1}'); do n=$(dmsetup info -c --noheadings -o minor $d | tr -d ' '); echo "$d attr=$(dmsetup info -c --noheadings -o attr,open $d | tr -d ' ') inflight=$(cat /sys/block/dm-$n/inflight | tr -s ' ')"; done
echo "--- LOCK holders/waiters"; fuser -v /root/e2e/LOCK 2>&1 | tail -n +2
echo "--- LOCK.display holders"; for p in $(fuser /root/e2e/LOCK.display 2>/dev/null); do ps -o pid,etime,cmd -p $p | tail -1; done
echo "--- disk layout"; lsblk -o NAME,TYPE,FSTYPE,MOUNTPOINT | grep -v -E 'e2e|vm-' | head -14
echo "--- SWAP.log tail"; tail -4 /root/e2e/SWAP.log
echo "--- run2.log"; tail -4 /root/e2e/REBASE-1006/logs2/run2.log 2>/dev/null
