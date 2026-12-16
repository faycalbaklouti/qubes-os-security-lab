#!/bin/bash
# PR 365 live test, run under /root/e2e/LOCK and LOCK.display: dom0 runs
# qubes-gui-daemon from main (image clipboard), the qubes run qubes-gui-agent
# from main. For each qubes-desktop-linux-manager build (official 4.3.26-1,
# 4.3.26 + the revision, official again): image copy in qube A, Global Config's
# copy button in dom0, paste into qube B. Then a regression pass and restore.
set -u
D=/root/e2e/RV3DLM365; L2=/root/e2e/L2; S=$D/shots; mkdir -p $S $D/logs
A=e2e-rv3dlm-a; Bq=e2e-rv3dlm-b
export UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
note(){ echo "$(date -u +%FT%TZ) RESUBMIT-V3-desktop-linux-manager $*" >> /root/e2e/SWAP.log; }
pset(){ local dir=$1 re=$2 list=() f n
  for f in $dir/*.rpm; do n=$(rpm -qp --qf '%{NAME}' $f 2>/dev/null); [[ $n =~ $re ]] || continue; rpm -q $n >/dev/null 2>&1 && list+=($f); done
  rpm -Uvh --oldpackage --replacepkgs "${list[@]}" > $D/logs/rpm-$(date +%s%N).log 2>&1 || echo "   rpm -U failed: see $D/logs"; }
pcheck(){ local dir=$1 re=$2 f n
  for f in $dir/*.rpm; do n=$(rpm -qp --qf '%{NAME}' $f); [[ $n =~ $re ]] || continue; rpm -q $n >/dev/null 2>&1 || continue
    [ "$(rpm -qp --qf '%{SHA256HEADER}' $f)" = "$(rpm -q --qf '%{SHA256HEADER}' $n)" ] && echo "   OK   $(rpm -q $n)" || echo "   DIFF $(rpm -q $n) vs $(basename $f)"; done; }
meta(){ echo "     .source=$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null) .bin=$(stat -c %s /var/run/qubes/qubes-clipboard.bin)B .image=$(stat -c %s /var/run/qubes/qubes-clipboard.bin.image 2>/dev/null || echo none)B .metadata: $(if [ -e /var/run/qubes/qubes-clipboard.bin.metadata ]; then tr '\n' ' ' < /var/run/qubes/qubes-clipboard.bin.metadata | cut -c1-200; else echo '(no file)'; fi)"; }
act_key(){ local w; w=$(asuser timeout 5 xdotool search --name "$1" | head -1); asuser timeout 5 xdotool windowactivate --sync $w; sleep 0.5; asuser timeout 5 xdotool key --clearmodifiers $2; }
dom0_copy(){ # press Global Config's "Copy system information to global clipboard" (This Device page)
  local w m0 i
  asuser qubes-global-config --open-at thisdevice > $D/logs/$1-global-config.log 2>&1 &
  sleep 12; w=$(asuser timeout 5 xdotool search --onlyvisible --name "Global Config|Qubes OS Global" | tail -1)
  echo "   tool window: $(asuser timeout 5 xdotool getwindowname $w)"
  asuser timeout 5 xdotool windowactivate --sync $w; sleep 1
  m0=$(stat -c %Y.%y /var/run/qubes/qubes-clipboard.bin.source)
  for i in $(seq 1 30); do asuser timeout 5 xdotool key Tab; sleep 0.3; asuser timeout 5 xdotool key space; sleep 1
    [ "$(stat -c %Y.%y /var/run/qubes/qubes-clipboard.bin.source)" != "$m0" ] && { echo "   the copy button was pressed (focus step $i)"; break; }; done
  sleep 1; bash $L2/shot.sh $S/365b-$1-after-dom0-copy.png
  echo "   after the dom0 copy:"; meta
  echo "     text in .bin: $(head -c 100 /var/run/qubes/qubes-clipboard.bin | tr '\n' '|')"
  echo "     qui-clipboard running: $(pgrep -u user -f qui-clipboard >/dev/null && echo yes || echo no)"
  pkill -u user -f qubes-global-config; sleep 1; }
paste_to_b(){ # reset B's clipboard, start the reader, Ctrl+Shift+V into it
  qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
  qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py srct l2e-b-before > /tmp/reset.log 2>&1 &)"; sleep 3
  qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
  qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py dst > /tmp/dst.log 2>&1 &)"; sleep 6
  act_key L2E-DST ctrl+shift+v; sleep 8
  echo "   pasted into $Bq (Ctrl+Shift+V); what $Bq's clipboard held, in order:"; qvm-run -p $Bq 'cat /tmp/dst.log' | sed 's/^/     /'
  bash $L2/shot.sh $S/365b-$1-paste-result.png; }
restore(){ [ -n "${RESTORED:-}" ] && return; RESTORED=1
  echo; echo "######## restore"
  pset $L2/stock '^qubes-desktop-linux-manager$'; pcheck $L2/stock '^qubes-desktop-linux-manager$'
  rpm -V qubes-desktop-linux-manager && echo "   rpm -V qubes-desktop-linux-manager: clean"
  pset $L2/stock '^qubes-(gui|audio)'; pcheck $L2/stock '^qubes-(gui|audio)'
  v_all=clean; for p in qubes-gui-daemon qubes-gui-daemon-selinux qubes-gui-dom0 qubes-audio-daemon qubes-audio-dom0; do r=$(rpm -V $p 2>&1); echo "   rpm -V $p: ${r:-clean}"; [ -n "$r" ] && v_all=dirty; done
  qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'
  qvm-shutdown --wait $A $Bq
  bash $L2/ssaver.sh on | sed 's/^/   screensaver back on: /'
  note "SWAP END restored: $(rpm -q qubes-gui-daemon qubes-gui-daemon-selinux qubes-gui-dom0 qubes-audio-daemon qubes-audio-dom0 qubes-desktop-linux-manager | tr '\n' ' ')rpm-V=$v_all"; }
trap restore EXIT
echo "== $(date -u +%FT%TZ) PR 365 live test (revision c24be0f, tree b758c0c7; gtk_utils part backported onto v4.3.26 as f761df5)"
echo "host: $(hostname) $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
note "SWAP START: qubes-gui-daemon set (gdmain, built from gui-daemon main 4d8c2519) for the whole run; qubes-desktop-linux-manager (stock 4.3.26-1, 4.3.26-1.rv3bp365, stock); throwaway qubes $A $Bq; screensaver off for the run"
bash $L2/ssaver.sh off | sed 's/^/   screensaver off: /'
bash $L2/shot.sh $S/365b-0-desktop-at-start.png
echo "-- install qubes-gui-daemon set from main"; pset $L2/rpms/gdmain '^qubes-(gui|audio)'; pcheck $L2/rpms/gdmain '^qubes-(gui|audio)'
for v in $A $Bq; do qvm-start -q $v 2>/dev/null; echo "   $v: $(qvm-run -p $v 'rpm -q qubes-gui-agent')"; done
for v in $A $Bq; do pkill -f "qubes-guid -N $v "; done; sleep 1
for v in $A $Bq; do asuser /usr/bin/qvm-start-daemon $v >/dev/null 2>&1; done; sleep 3
echo "   qubes-guid for the test qubes: $(pgrep -af "qubes-guid -N e2e-rv3dlm" | wc -l) running, /usr/bin/qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"
for b in stock rv3bp365 stock-again; do
  dir=$L2/stock; [ $b = rv3bp365 ] && dir=$D/rpms/rv3bp365
  echo; echo "######## $b"
  pset $dir '^qubes-desktop-linux-manager$'; pcheck $dir '^qubes-desktop-linux-manager$'
  echo "   gtk_utils.py lines that call write_clipboard_metadata: $(grep -c 'write_clipboard_metadata(' /usr/lib/python3.13/site-packages/qubes_config/widgets/gtk_utils.py)"
  qvm-run -p -q $A 'pkill -f l2e_clip.py'; sleep 1
  qvm-run -p -q $A "(python3 /home/user/l2e_clip.py src 400 300 > /tmp/src.log 2>&1 &)"; sleep 6
  act_key L2E-SRC ctrl+shift+c; sleep 4; echo "   1) image copied in $A (Ctrl+Shift+C):"; meta
  echo "   2) Global Config copy in dom0"; dom0_copy $b
  echo "   3) paste"; paste_to_b $b
  if [ $b = rv3bp365 ]; then
    echo "   R1) text copied in $A, then pasted into $Bq (the qubes' own copy and paste after the dom0 copy)"
    qvm-run -p -q $A 'pkill -f l2e_clip.py'; sleep 1
    qvm-run -p -q $A "(python3 /home/user/l2e_clip.py srct l2e-qube-text > /tmp/src.log 2>&1 &)"; sleep 5
    act_key L2E-SRC ctrl+shift+c; sleep 4; meta
    paste_to_b $b-r1
    echo "   R2) Global Config copy again, with a text paste as the last clipboard operation"
    dom0_copy $b-r2; paste_to_b $b-r2
  fi
done
restore
echo "RUN-DONE $(date -u +%FT%TZ)"
