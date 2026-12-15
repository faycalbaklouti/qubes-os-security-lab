#!/bin/bash
# PR QubesOS/qubes-core-vchan-xen#49: libvchan peer checks via IOCTL_EVTCHN_STATUS.
set -u
L=/root/e2e/L3/log49; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
K=/var/lib/qubes/vm-kernels
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
# kernel dirs: stock kernel and stock kernel + patched xen-evtchn.ko, each with and without xen_privcmd.unrestricted
for d in 6.18.64-1.fc41 6.18.64-1.fc41-l3evtchn; do
  r=$K/$d-l3r; [ "$d" = 6.18.64-1.fc41 ] && r=$K/6.18.64-1.fc41-l3stock-r
  [ "$d" = 6.18.64-1.fc41-l3evtchn ] && r=$K/6.18.64-1.fc41-l3evtchn-r
  mkdir -p $r
  for f in vmlinuz initramfs modules.img memory-hotplug-supported; do ln -f $K/$d/$f $r/$f; done
  sed 's/ xen_privcmd.unrestricted//' $K/$d/default-kernelopts-common.txt > $r/default-kernelopts-common.txt
  echo "$r: $(cat $r/default-kernelopts-common.txt)"
done
echo "xen-evtchn.ko in modules.img: stock $(debugfs -R 'stat /6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko' $K/6.18.64-1.fc41/modules.img 2>/dev/null | grep -m1 -o 'Size: [0-9]*'), l3evtchn $(debugfs -R 'stat /6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko' $K/6.18.64-1.fc41-l3evtchn/modules.img 2>/dev/null | grep -m1 -o 'Size: [0-9]*')"

# peer qube (stock) providing a 40 s service
qvm-check -q e2e-l3-peer 2>/dev/null || { qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-peer; qvm-tags e2e-l3-peer add e2e-l3; }
qvm-check -q --running e2e-l3-peer && qvm-kill e2e-l3-peer
qvm-start -q e2e-l3-peer 2>/dev/null
qvm-run -q -u root --pass-io e2e-l3-peer 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nsleep 40\necho done\n" > /usr/local/etc/qubes-rpc/test.L3Hold; chmod +x /usr/local/etc/qubes-rpc/test.L3Hold; sync'

# name template kernel
CASES="
v49-1 e2e-l3-tpl 6.18.64-1.fc41
v49-2 e2e-l3-tpl 6.18.64-1.fc41-l3evtchn-r
v49-3 e2e-l3-t49 6.18.64-1.fc41-l3evtchn-r
v49-4 e2e-l3-t49 6.18.64-1.fc41-l3stock-r
v49-5 e2e-l3-t49 6.18.64-1.fc41
v49-6 e2e-l3-t49 6.18.64-1.fc41-l3evtchn
"
exec 3<<<"$CASES"
while read -u 3 n t k; do
  [ -z "$n" ] && continue
  v=e2e-l3-$n
  echo; echo "=== $v: template $t, kernel $k"
  qvm-check -q $v 2>/dev/null && { qvm-kill $v 2>/dev/null; qvm-remove -f $v; }
  qvm-create -q -C AppVM -t $t -l red --prop netvm= --prop kernel=$k $v; qvm-tags $v add e2e-l3
  s=$(date +%s); timeout 150 qvm-start $v; rc=$?; e=$(date +%s)
  echo "qvm-start exit=$rc after $((e-s)) s (qvm-start waits for qrexec)"
  [ $rc = 0 ] || { echo "qube state: $(qvm-ls --raw-data --fields state $v)"; xl console -n 0 $v </dev/null 2>/dev/null | tail -3 & sleep 2; kill %1 2>/dev/null; qvm-kill $v; continue; }
  timeout 60 qvm-run -q -u root --pass-io $v '
    echo "kernel $(uname -r); cmdline privcmd: $(grep -o "xen_privcmd[^ ]*" /proc/cmdline || echo restricted)"
    echo "xen_evtchn module: $(modinfo -F filename xen_evtchn) sig=$(modinfo -F signer xen_evtchn || true) taint=$(cat /sys/module/xen_evtchn/taint)"
    echo "libvchan: $(rpm -q qubes-libvchan-xen)"
    echo "qubesdb-read /name: $(qubesdb-read /name)"
    echo "gui-agent: $(systemctl is-active qubes-gui-agent); Xorg: $(pgrep -x Xorg >/dev/null && echo running || echo not-running)"
    for p in qrexec-agent qubesdb-daemon qubes-gui; do
      pid=$(pgrep -o -x $p); [ -n "$pid" ] || continue
      echo "$p pid $pid: open /dev/xen fds: $(ls -l /proc/$pid/fd 2>/dev/null | grep -o "/dev/xen/[a-z]*" | sort | uniq -c | tr -s " " | tr "\n" ",")"
    done'
  echo "-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s"
  qvm-check -q --running e2e-l3-peer || qvm-start -q e2e-l3-peer
  qvm-run -q --pass-io $v 's=$(date +%s); timeout 60 qrexec-client-vm e2e-l3-peer test.L3Hold </dev/null >/tmp/hold.out 2>&1; rc=$?; e=$(date +%s); echo "caller exit=$rc after $((e-s)) s (124 = still waiting at 60 s)"; sed "s/^/  out: /" /tmp/hold.out' &
  sleep 6; qvm-kill e2e-l3-peer >/dev/null 2>&1; echo "peer killed at $(date +%T)"
  wait $!
  echo "-- normal call after peer restart"
  qvm-start -q e2e-l3-peer
  qvm-run -q --pass-io $v 'timeout 60 qrexec-client-vm e2e-l3-peer test.L3Hold </dev/null; echo "normal call exit=$?"' &
  wait $!
  echo "-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> $v test.L3Count with 3 MB"
  qvm-run -q -u root --pass-io $v 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.L3Count; chmod +x /usr/local/etc/qubes-rpc/test.L3Count; sync'
  qvm-run -q --pass-io e2e-l3-peer "head -c 3000000 /dev/zero | timeout 60 qrexec-client-vm $v test.L3Count; echo exit=\$?" | tr "\n" " "; echo
  echo "-- dom0 -> qube calls: $(for i in 1 2 3 4 5; do timeout 30 qvm-run -q --pass-io $v true && echo -n ok; echo -n ' '; done)"
  s=$(date +%s); qvm-shutdown --wait --timeout 60 $v; echo "shutdown exit=$? after $(( $(date +%s)-s )) s"
done
echo "== done $(date -u +%FT%TZ)"
