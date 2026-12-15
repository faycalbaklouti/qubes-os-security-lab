set -u; L=/root/u25; cd $L
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
DEVS="$(ls /dev/loop[0-9]*)" bash /root/u25/bin/audit-arm.sh 2>&1 | grep -v 'Old style' | tail -2
udevadm monitor -k -u -p -s block > $L/udev-monitor-A03c.txt 2>&1 & UM=$!
for q in e2e-u25-pv e2e-u25-md e2e-u25-fs; do qvm-features $q qrexec ''; timeout 300 qvm-start $q 2>&1; echo "started $q rc=$?"; done
sleep 30; kill $UM
echo "## udev events for loop devices: $(grep -c '^UDEV.*loop' $L/udev-monitor-A03c.txt) events; with ID_FS_TYPE: $(grep -c '^ID_FS_TYPE' $L/udev-monitor-A03c.txt); with ID_FS_TYPE on a loop device:"
awk 'BEGIN{RS=""} /DEVNAME=\/dev\/loop/ && /ID_FS_TYPE/' $L/udev-monitor-A03c.txt | head -20
echo "## property sets seen on the attacker loops' udev events"
for d in $(losetup -l -n -O NAME,BACK-FILE | awk '/e2e-u25-(pv|md|fs)\/private/{print $1}'); do
  echo "-- $d"; awk -v d="DEVNAME=$d" 'BEGIN{RS=""} index($0, d"\n") {print}' $L/udev-monitor-A03c.txt | grep -E '^(UDEV|ACTION|ID_FS|DM_UDEV_DISABLE_DISK|UDEV_DISABLE_PERSISTENT|QUBES_EXPORT|UDISKS_IGNORE|SYSTEMD_READY)' | sort | uniq -c
done
TAG=A-running-after-plant bash /root/u25/bin/dom0-observe.sh 2>&1 | grep -v 'ignored null byte'
echo "## libblkid view (run by hand) of the attacker loops"
for d in $(losetup -l -n -O NAME,BACK-FILE | awk '/e2e-u25/{print $1}'); do echo "$d $(losetup -l -n -O BACK-FILE $d | sed 's|/var/lib/qubes/appvms/||') -> $(blkid -p -o export $d 2>&1 | grep -E '^(TYPE|UUID|LABEL)=' | paste -sd' ')"; done
echo "## qvm-block list (exported block devices)"
qvm-block list 2>&1 | head
bash /root/u25/bin/audit-report.sh
echo "## audit: processes that opened a guest loop device, excluding this hvc1 session"
journalctl --since="$(cat /root/u25/audit-armed-at)" _TRANSPORT=audit --no-pager -o cat 2>/dev/null | grep 'key="u25dev"' | grep -v 'tty=hvc1' | grep -oE 'comm="[^"]*" exe="[^"]*"' | sort | uniq -c
