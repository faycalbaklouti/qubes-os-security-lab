#!/bin/bash
# T6-live item 1: stubdomain GUI viewer disconnect while the emulated display redraws.
# Usage: t6l-gui.sh <variant: shipped|stock-rebuilt|gui17> <trials>
# Run under: flock /root/e2e/LOCK flock /root/e2e/LOCK.display
V=$1; N=${2:-10}
D=/root/e2e/T6-live
VM=e2e-t6l-hvm
RF=/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs
XENV="DISPLAY=:0 XAUTHORITY=/var/run/lightdm/root/:0"
STUBLOG=/var/log/xen/console/guest-$VM-dm.log
ts() { date -u +%T; }
# same qubes-guid command line qvm-start-daemon uses for a stubdomain viewer (qvm-start-daemon itself
# skips here: this dom0's hostname is not "dom0", so it thinks the GUI runs elsewhere)
start_viewer() {
  local S=$(xl domid $VM-dm) T=$(xl domid $VM)
  rm -f /var/run/qubes/guid-running.$S   # stale after a SIGKILL
  env $XENV /usr/bin/qubes-guid -N $VM -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -q -d $S -t $T >/dev/null 2>&1 &
  sleep 6
}
viewer_pid() { pgrep -f "^/usr/bin/qubes-guid -N $VM .* -d $(xl domid $VM-dm 2>/dev/null) -t" | head -1; }
start_vm() {
  qvm-start $VM || return 1
  echo "[$(ts)] started $VM domid=$(xl domid $VM), stubdomain $VM-dm domid=$(xl domid $VM-dm)"
  sleep 25
  qvm-run -q -u root --no-gui $VM 'setsid -f sh -c "while :; do cat /proc/interrupts /proc/meminfo; done > /dev/tty1 2>/dev/null" < /dev/null > /dev/null 2>&1'
  echo "[$(ts)] guest: console=$(qvm-run -p -u root --no-gui $VM 'cat /sys/class/vtconsole/vtcon*/name | tr -d "\n"; echo -n " active=$(cat /sys/class/tty/tty0/active) redraw-loop="; pgrep -f "while :; do cat /proc/interrupts" | head -1')"
}

echo "=== variant=$V host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q xen-hvm-stubdom-linux qubes-gui-daemon xen qubes-core-dom0
qvm-kill $VM >/dev/null 2>&1; sleep 2
if [ "$V" != shipped ]; then
  mount --bind $D/rootfs-$V $RF
  trap "umount $RF; echo umounted: \$(sha256sum $RF)" EXIT
fi
echo "rootfs in use: $(sha256sum $RF)"
down=0; survived=0
for i in $(seq 1 $N); do
  sig=TERM; [ $((i % 2)) -eq 0 ] && sig=KILL
  echo "--- trial $i/$N (SIG$sig)"
  qvm-check -q --running $VM 2>/dev/null || start_vm
  G=$(viewer_pid); [ -z "$G" ] && { start_viewer; G=$(viewer_pid); }
  echo "[$(ts)] viewer pid=$G: $(ps -o args= -p $G | cut -c1-110)"
  sleep 4
  L0=$(wc -l < $STUBLOG)
  echo "[$(ts)] kill -$sig $G"
  kill -$sig $G
  sleep 8
  echo "[$(ts)] xl list:"; xl list | awk -v a=$VM -v b=$VM-dm '$1==a||$1==b'
  echo "[$(ts)] stubdomain console since kill:"; tail -n +$((L0+1)) $STUBLOG | grep -a -v '^\s*$' | grep -a -v -i machine_id | tail -8 | cut -c1-170
  if qvm-check -q --running $VM 2>/dev/null && xl domid $VM-dm >/dev/null 2>&1; then
    survived=$((survived+1))
    echo "[$(ts)] qube still running; guest uptime: $(timeout 20 qvm-run -p -u root --no-gui $VM 'cut -d" " -f1 /proc/uptime' 2>&1)"
    start_viewer
    NG=$(viewer_pid)
    echo "[$(ts)] reattach: new viewer pid=${NG:-NONE}"
    echo "[$(ts)] stubdomain console after reattach:"; tail -n 4 $STUBLOG | grep -a -v -i machine_id | cut -c1-170
  else
    down=$((down+1))
    echo "[$(ts)] RESULT trial $i: qube $VM is DOWN after the viewer was killed"
    qvm-kill $VM >/dev/null 2>&1; sleep 3
  fi
done
echo "=== variant $V summary: trials=$N qube_survived=$survived qube_down=$down"
qvm-kill $VM >/dev/null 2>&1; sleep 3
grep -a -v -i machine_id $STUBLOG > $D/gui-$V.stubdom-console.log
