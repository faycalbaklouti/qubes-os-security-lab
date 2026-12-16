#!/bin/bash
# dom0 arm (checks as in the earlier proof of this PR): dom0 daemons with the
# swapped library, normal use, unrelated shutdown, pause, the #48 watch cases.
set -u
ARM="${1:?usage: run-dom0-arm.sh <base|pr|rev>}"
L="/root/e2e/RV3V49/logs"
mkdir -p "$L"
exec > >(tee "$L/dom0-$ARM.log") 2>&1

echo "== dom0 arm=$ARM start $(date -u +%FT%TZ)"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) uname=$(uname -r) xen=$(xl info | awk '/xen_version/{print $3}') dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
echo "dom0 libvchan: $(rpm -q qubes-libvchan-xen) sha256=$(sha256sum /usr/lib64/libvchan-xen.so.1 | awk '{print $1}')"
echo "/proc/xen/capabilities: $(cat /proc/xen/capabilities)"

cleanup_dom0_vms() {
  for q in rv3v49-d1 rv3v49-d2 rv3v49-d3; do
    qvm-check -q "$q" 2>/dev/null && { qvm-kill "$q" 2>/dev/null || true; qvm-remove -f "$q" 2>/dev/null || true; }
  done
}
cleanup_dom0_vms

for q in rv3v49-d1 rv3v49-d2 rv3v49-d3; do
  qvm-create -q -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=500 --prop maxmem=900 --prop vcpus=2 --prop qrexec_timeout=240 "$q"
  qvm-tags "$q" add rv3v49
done

echo "-- 1. qvm-start d1, d2, d3 and verify dom0 daemons loaded the swapped libvchan and armed #48 watch"
for q in rv3v49-d1 rv3v49-d2 rv3v49-d3; do
  s=$(date +%s)
  qvm-start -q "$q"
  echo "qvm-start $q exit=$? after $(($(date +%s) - s)) s"
done
sleep 3

d1_xid=$(qvm-prefs rv3v49-d1 xid)
d2_xid=$(qvm-prefs rv3v49-d2 xid)
qd1=$(pgrep -o -f "qrexec-daemon.*-- $d1_xid rv3v49-d1 ")
qdb1=$(pgrep -o -f "qubesdb-daemon $d1_xid rv3v49-d1$")
guid1=$(pgrep -o -f "qubes-guid -N rv3v49-d1 ")
echo "d1 xid=$d1_xid qrexec-daemon=$qd1 qubesdb-daemon=$qdb1 qubes-guid=$guid1"
for name_pid in "qrexec-daemon:$qd1" "qubesdb-daemon:$qdb1" "qubes-guid:$guid1"; do
  nm=${name_pid%%:*}; pid=${name_pid##*:}
  [ -n "$pid" ] || { echo "$nm: NOT RUNNING"; continue; }
  maps=$(grep libvchan /proc/$pid/maps | awk '{print $6,$7}' | sort -u | tr '\n' ';')
  ep=$(ls -l /proc/$pid/fd 2>/dev/null | grep -c eventpoll || true)
  xen=$(ls -l /proc/$pid/fd 2>/dev/null | grep -o '/dev/xen/[a-z]*' | sort | uniq -c | tr -s ' ' | tr '\n' ',')
  echo "$nm pid=$pid maps=[$maps] eventpoll=$ep /dev/xen=[$xen]"
done

echo "-- 2. qubes.WaitForSession and 50 MB qvm-run each way on d1"
s=$(date +%s)
timeout 60 qvm-run -q --pass-io --service rv3v49-d1 qubes.WaitForSession </dev/null
echo "WaitForSession exit=$? after $(($(date +%s) - s)) s"

dd if=/dev/urandom of=/tmp/rv3v49-50m.bin bs=1M count=50 status=none
src_sha=$(sha256sum /tmp/rv3v49-50m.bin | awk '{print $1}')
s=$(date +%s)
dst_sha=$(timeout 120 qvm-run -q --pass-io rv3v49-d1 'tee /tmp/50m.in | sha256sum' < /tmp/rv3v49-50m.bin | awk '{print $1}')
echo "50MB dom0->qube exit=$? time=$(($(date +%s) - s))s src=$src_sha dst=$dst_sha match=$([ "$src_sha" = "$dst_sha" ] && echo YES || echo NO)"
s=$(date +%s)
back_sha=$(timeout 120 qvm-run -q --pass-io rv3v49-d1 'cat /tmp/50m.in' | sha256sum | awk '{print $1}')
echo "50MB qube->dom0 exit=$? time=$(($(date +%s) - s))s back=$back_sha match=$([ "$src_sha" = "$back_sha" ] && echo YES || echo NO)"
rm -f /tmp/rv3v49-50m.bin

echo "-- 3. qvm-copy-to-vm between qubes (d1 -> d2)"
qvm-run -q --pass-io rv3v49-d1 'dd if=/dev/urandom of=/tmp/copytest.bin bs=1M count=4 status=none && sha256sum /tmp/copytest.bin && qvm-copy-to-vm rv3v49-d2 /tmp/copytest.bin && echo qvm-copy-exit=0'
qvm-run -q --pass-io rv3v49-d2 'sha256sum /home/user/QubesIncoming/rv3v49-d1/copytest.bin'

echo "-- 4. GUI window in d1 via qubes-guid"
pkill -u user -f '[x]ss-lock|[x]fce4-screensaver' || true
su - user -c 'DISPLAY=:0 timeout 10 xset s off -dpms; DISPLAY=:0 timeout 10 xset s reset' 2>&1 || true
qvm-run -q rv3v49-d1 'xfce4-terminal --title=RV3V49-GUI-TEST -e "sh -c \"echo V49_GUI_OK_ARM_'"$ARM"'; sleep 120\""' </dev/null >/dev/null 2>&1 &
gui_job=$!
sleep 8
wins=$(su - user -c 'DISPLAY=:0 timeout 10 wmctrl -l' 2>/dev/null | grep 'RV3V49-GUI-TEST')
echo "dom0 window for rv3v49-d1: ${wins:-none}"
echo "GUI_WINDOW_OPEN_FOR_SCREENSHOT arm=$ARM"
sleep 5
echo "qubes-guid still alive: $(kill -0 "$guid1" 2>/dev/null && echo YES || echo NO)"

echo "-- 5. marmarek case 1: shut down d3; no libvchan user in dom0 may spin or exit early (CPU ticks over 9 s, CLK_TCK=$(getconf CLK_TCK))"
qd2=$(pgrep -o -f "qrexec-daemon.*-- $d2_xid rv3v49-d2 ")
s=$(date +%s)
qvm-shutdown --wait --timeout 90 rv3v49-d3
echo "d3 shutdown exit=$? after $(($(date +%s) - s)) s"
sleep 1
declare -A T1
vchan_pids=$(pgrep -x 'qrexec-daemon|qubesdb-daemon|qubes-guid')
for p in $vchan_pids; do T1[$p]=$(awk '{print $14+$15}' /proc/$p/stat 2>/dev/null); done
sleep 9
for p in $vchan_pids; do
  t2=$(awk '{print $14+$15}' /proc/$p/stat 2>/dev/null)
  [ -n "$t2" ] || { echo "pid $p exited during the 9 s window"; continue; }
  echo "pid=$p cpu_ticks_9s=$((t2 - ${T1[$p]:-0})) cmd=$(tr '\0' ' ' </proc/$p/cmdline | cut -c1-90)"
done
echo "dom0 top after d3 shutdown (2 samples, 4 s apart):"
top -b -n 2 -d 4 -o %CPU -w 160 | awk '/^top -/{n++} n==2' | head -16
echo "d1 qrexec-daemon alive=$(kill -0 "$qd1" 2>/dev/null && echo YES || echo NO) d2 qrexec-daemon alive=$(kill -0 "$qd2" 2>/dev/null && echo YES || echo NO)"
echo "d1 qvm-run after d3 shutdown: $(qvm-run -q --pass-io rv3v49-d1 'echo ok')"
echo "d2 qvm-run after d3 shutdown: $(qvm-run -q --pass-io rv3v49-d2 'echo ok')"

echo "-- 6. marmarek case 2: pause and resume d1; none of its dom0 daemons may exit or spin"
t_p0=$(awk '{print $14+$15}' /proc/$qd1/stat)
qvm-pause rv3v49-d1
sleep 5
t_p1=$(awk '{print $14+$15}' /proc/$qd1/stat 2>/dev/null)
echo "after qvm-pause (5 s): state=$(qvm-ls --raw-data --fields state rv3v49-d1) qrexec-daemon=$(kill -0 "$qd1" 2>/dev/null && echo alive || echo GONE) qubes-guid=$(kill -0 "$guid1" 2>/dev/null && echo alive || echo GONE) qubesdb-daemon=$(kill -0 "$qdb1" 2>/dev/null && echo alive || echo GONE) qrexec-daemon_cpu_ticks_while_paused=$((${t_p1:-0} - t_p0))"
qvm-unpause rv3v49-d1
sleep 2
echo "after qvm-unpause: state=$(qvm-ls --raw-data --fields state rv3v49-d1) qrexec-daemon=$(kill -0 "$qd1" 2>/dev/null && echo alive || echo GONE) qubes-guid=$(kill -0 "$guid1" 2>/dev/null && echo alive || echo GONE) qubesdb-daemon=$(kill -0 "$qdb1" 2>/dev/null && echo alive || echo GONE) cmd=$(timeout 30 qvm-run -q --pass-io rv3v49-d1 'echo after-unpause-ok')"

echo "-- 7. #48 check: qrexec-client -w 5 to a live qube that never connects times out after 5 s"
echo "d1 qrexec-daemon syscall before SIGSTOP: $(cat /proc/$qd1/syscall)"
qvm-run -q -u root --pass-io rv3v49-d1 'setsid sh -c "sleep 1; kill -STOP \$(pgrep -o -x qrexec-agent)" </dev/null >/dev/null 2>&1 & true'
sleep 3
s=$(date +%s)
timeout 20 /usr/bin/qrexec-client -w 5 -d rv3v49-d1 "user:true" >/tmp/qcw5.out 2>&1
rc=$?
e=$(date +%s)
echo "qrexec-client -w 5 exit=$rc after $((e - s)) s"
sed 's/^/  qcw5: /' /tmp/qcw5.out

echo "-- 8. #48 check: fill d1 control vchan until qrexec-daemon blocks, kill d2 (no effect), then kill d1"
payload=$(python3 -c 'print("A"*500)')
flood_pids=""
for i in $(seq 1 25); do
  /usr/bin/qrexec-client -w 60 -d rv3v49-d1 "user:$payload" </dev/null >/dev/null 2>&1 &
  flood_pids="$flood_pids $!"
done
sleep 3
echo "d1 qrexec-daemon pid=$qd1 alive=$(kill -0 "$qd1" 2>/dev/null && echo YES || echo NO) syscall=$(cat /proc/$qd1/syscall 2>/dev/null) wchan=$(cat /proc/$qd1/wchan 2>/dev/null)"

echo "-- 8a. kill another qube (d2) while d1 qrexec-daemon is blocked"
t_a=$(awk '{print $14+$15}' /proc/$qd1/stat)
qvm-kill rv3v49-d2
sleep 5
t_b=$(awk '{print $14+$15}' /proc/$qd1/stat 2>/dev/null)
echo "after d2 kill: d1 qrexec-daemon alive=$(kill -0 "$qd1" 2>/dev/null && echo YES || echo NO) cpu_ticks_5s=$((${t_b:-0} - t_a)) syscall=$(cat /proc/$qd1/syscall 2>/dev/null)"
echo "xl list after d2 kill:"
xl list

echo "-- 8b. kill d1 while qrexec-daemon is blocked on full control vchan (and qubes-guid/qubesdb-daemon connected)"
t_kill=$(date +%s%3N)
qvm-kill rv3v49-d1
gone_qd="" gone_guid="" gone_qdb="" gone_xl=""
for i in $(seq 1 100); do
  now=$(date +%s%3N)
  dt=$((now - t_kill))
  [ -z "$gone_qd" ] && ! kill -0 "$qd1" 2>/dev/null && gone_qd="${dt}ms"
  [ -z "$gone_guid" ] && { [ -z "$guid1" ] || ! kill -0 "$guid1" 2>/dev/null; } && gone_guid="${dt}ms"
  [ -z "$gone_qdb" ] && { [ -z "$qdb1" ] || ! kill -0 "$qdb1" 2>/dev/null; } && gone_qdb="${dt}ms"
  [ -z "$gone_xl" ] && ! xl list | grep -qE "^(rv3v49-d1|\(null\))[[:space:]]" && gone_xl="${dt}ms"
  if [ -n "$gone_qd" ] && [ -n "$gone_guid" ] && [ -n "$gone_qdb" ] && [ -n "$gone_xl" ]; then
    break
  fi
  sleep 0.2
done
echo "after d1 kill: qrexec-daemon_gone=${gone_qd:-STILL_ALIVE} qubes-guid_gone=${gone_guid:-STILL_ALIVE} qubesdb-daemon_gone=${gone_qdb:-STILL_ALIVE} xl_clean=${gone_xl:-STILL_PRESENT}"
xl list

for p in $flood_pids $gui_job; do kill "$p" 2>/dev/null; wait "$p" 2>/dev/null; done

echo "-- 9. restart d3 after shutdown to verify clean restart"
s=$(date +%s)
qvm-start -q rv3v49-d3
echo "d3 restart exit=$? after $(($(date +%s) - s)) s; cmd=$(qvm-run -q --pass-io rv3v49-d3 'echo restarted-ok')"
qvm-shutdown --wait --timeout 90 rv3v49-d3
echo "d3 final shutdown exit=$?"

cleanup_dom0_vms
echo "dom0 top at the end of the arm:"
top -b -n 2 -d 4 -o %CPU -w 160 | awk '/^top -/{n++} n==2' | head -12
echo "== dom0 arm=$ARM done $(date -u +%FT%TZ)"
