#!/bin/bash
# #484 (qubes-manager Log Viewer "Copy to Qubes clipboard") and #365 (Global Config "This device" copy button, gtk_utils)
# after an image copy from a qube. dom0 qubes-gui-daemon main (image clipboard) + qubes with gui-agent main.
# usage: tclip.sh 484|365
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-ca e2e-l2-cb"
N=$1; A=e2e-l2-ca; Bq=e2e-l2-cb; S=$B/shots/$N; mkdir -p $S /var/tmp/l2e/logs
if [ $N = 484 ]; then PKG='^qubes-manager$'; PR=bpqm484; NAME="qubes-manager#484 head 4d4202a404c1 (cherry-picked onto release4.3 = 4.3.25)"
else PKG='^qubes-desktop-linux-manager$'; PR=bpdlm365; NAME="qubes-desktop-linux-manager#365 head ce1a405d0f54 (backported onto v4.3.26 as 5e1cbdc4)"; fi
hdr "$NAME"
seq 1 30 | sed 's/^/l2e log line /' > /var/tmp/l2e/logs/l2e-test.log; chmod -R a+rX /var/tmp/l2e/logs
gset gdmain
for v in $A $Bq; do qvm-start -q $v 2>/dev/null; qvm-run -p $v "cat > /home/user/l2e_clip.py" < $B/harness/l2e_clip.py; echo "$v: $(qvm-run -p $v 'rpm -q qubes-gui-agent')"; done
for v in $A $Bq; do pkill -f "qubes-guid -N $v "; done; sleep 1; for v in $A $Bq; do asuser /usr/bin/qvm-start-daemon $v >/dev/null 2>&1; done; sleep 3
act_key(){ W=$(asuser timeout 5 xdotool search --name "$1" | head -1); asuser timeout 5 xdotool windowactivate --sync $W; sleep 0.5; asuser timeout 5 xdotool key --window $W $2; }
meta(){ echo "     .source=$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null) .bin=$(stat -c %s /var/run/qubes/qubes-clipboard.bin)B .image=$(stat -c %s /var/run/qubes/qubes-clipboard.bin.image 2>/dev/null || echo none)B metadata: $(tr '\n' ' ' < /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null | cut -c1-250)"; }
dom0_copy(){ # press the real copy button: Tab through the window and press space until the Qubes clipboard source changes
  if [ $N = 484 ]; then asuser qubes-log-viewer /var/tmp/l2e/logs/l2e-test.log > $B/logs/$N-tool.log 2>&1 & TITLE="l2e-test.log|Log"
  else asuser qubes-global-config --open-at thisdevice > $B/logs/$N-tool.log 2>&1 & TITLE="Global Config|Qubes OS Global"; fi
  sleep 12; W=$(asuser timeout 5 xdotool search --onlyvisible --name "$TITLE" | tail -1); echo "   tool window: $(asuser timeout 5 xdotool getwindowname $W)"
  asuser timeout 5 xdotool windowactivate --sync $W; sleep 1
  bash $B/shot.sh $S/$N-$1-tool.png
  m0=$(stat -c %Y.%y /var/run/qubes/qubes-clipboard.bin.source)
  for i in $(seq 1 30); do asuser timeout 5 xdotool key --window $W Tab; sleep 0.3; asuser timeout 5 xdotool key --window $W space; sleep 1
    [ "$(stat -c %Y.%y /var/run/qubes/qubes-clipboard.bin.source)" != "$m0" ] && { echo "   the copy button was pressed (focus step $i)"; break; }; done
  sleep 1; bash $B/shot.sh $S/$N-$1-after-dom0-copy.png
  echo "   after the dom0 copy:"; meta; echo "     text in .bin: $(head -c 120 /var/run/qubes/qubes-clipboard.bin | tr '\n' '|')"
  pkill -u user -f "qubes-log-viewer|qubes-global-config"; sleep 1
}
for b in stock $PR; do
  echo; echo "######## $b"; bash $B/pkg.sh set $b "$PKG" >/dev/null 2>&1; bash $B/pkg.sh check $b "$PKG"
  qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
  qvm-run -p -q $A "(python3 /home/user/l2e_clip.py src 400 300 > /tmp/src.log 2>&1 &)"; sleep 6
  act_key L2E-SRC ctrl+shift+c; sleep 4; echo "   1) image copied from $A (Ctrl+Shift+C):"; meta
  dom0_copy $b
  qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py dst > /tmp/dst.log 2>&1 &)"; sleep 6
  act_key L2E-DST ctrl+shift+v; sleep 8
  echo "   3) pasted into $Bq (Ctrl+Shift+V); what $Bq received:"; qvm-run -p $Bq 'cat /tmp/dst.log' | sed 's/^/     /'
  bash $B/shot.sh $S/$N-$b-paste-result.png
done
echo; echo "######## restore"
bash $B/pkg.sh set stock "$PKG" >/dev/null 2>&1; bash $B/pkg.sh check stock "$PKG"; rpm -V $(echo $PKG | tr -d '^$') && echo "   rpm -V clean"
qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'
restore_stock
for v in $A $Bq; do pkill -f "qubes-guid -N $v "; done; sleep 1; for v in $A $Bq; do asuser /usr/bin/qvm-start-daemon $v >/dev/null 2>&1; done
