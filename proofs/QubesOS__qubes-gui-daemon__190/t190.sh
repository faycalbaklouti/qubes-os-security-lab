#!/bin/bash
# #190 large clipboard image paste: main 4d8c251 vs PR head f1487285 (base 9d1dc96) qubes-guid, qubes with gui-agent main (protocol 1.9)
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-ca e2e-l2-cb"
A=e2e-l2-ca; Bq=e2e-l2-cb; S=$B/shots/190; mkdir -p $S
hdr "qubes-gui-daemon#190 head f14872854767"
for v in $A $Bq; do qvm-start -q $v 2>/dev/null; qvm-run -p $v "cat > /home/user/l2e_clip.py" < $B/harness/l2e_clip.py; echo "$v: $(qvm-run -p $v 'rpm -q qubes-gui-agent')"; done
restart_guids(){ qvm-shutdown --wait $A $Bq 2>/dev/null; qvm-start -q $A $Bq; for v in $A $Bq; do qvm-run -p $v "cat > /home/user/l2e_clip.py" < $B/harness/l2e_clip.py; done; for v in $A $Bq; do pkill -f "qubes-guid -N $v "; done; sleep 1; for v in $A $Bq; do asuser /usr/bin/qvm-start-daemon $v >/dev/null 2>&1; done; sleep 3; for v in $A $Bq; do echo "   guid $v pid $(pgrep -f "qubes-guid -N $v " | head -1)"; done; }
act_key(){ W=$(asuser timeout 5 xdotool search --name "$1" | head -1); asuser timeout 5 xdotool windowactivate --sync $W; sleep 0.5; asuser timeout 5 xdotool key --clearmodifiers $2; }
clipfiles(){ ls -la /var/run/qubes/qubes-clipboard.* | awk '{print "   ", $1, $5, $NF}'; echo "    metadata: $(tr '\n' ' ' < /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null | cut -c1-300)"; }
case_run(){ # $1 tag, $2.. source args
  qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
  qvm-run -p -q $A "(python3 /home/user/l2e_clip.py ${*:2} > /tmp/src.log 2>&1 &)"
  qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py dst > /tmp/dst.log 2>&1 &)"; sleep 6
  echo "   source: $(qvm-run -p $A 'cat /tmp/src.log')"
  act_key L2E-SRC ctrl+shift+c; sleep 4; echo "   after Ctrl+Shift+C in $A:"; clipfiles
  GB=$(pgrep -f "qubes-guid -N $Bq " | head -1)
  act_key L2E-DST ctrl+shift+v; sleep 10
  echo "   after Ctrl+Shift+V in $Bq: guid of $Bq (pid $GB) alive: $(kill -0 $GB 2>/dev/null && echo yes || echo NO)"
  echo "   $Bq clipboard log:"; qvm-run -p $Bq 'cat /tmp/dst.log' | sed 's/^/     /'
  bash $B/shot.sh $S/190-$1.png
  grep -h "qubes-guid\|$Bq" /var/log/qubes/guid.$Bq.log | tail -n 4 | sed 's/^/   guid.log: /'
}
for build in gdmb9d1 gd190; do
  echo; echo "######## build $build"; gset $build; restart_guids
  echo "-- 2560x1600 image (16,384,000 bytes RGBA, under the 32 MiB default max_clipboard_image_size)"; case_run $build-2560x1600 src 2560 1600
done
echo; echo "######## regression with gd190: small image and text"
restart_guids
echo "-- 400x300 image"; case_run gd190-regress-400x300 src 400 300
echo "-- text"; case_run gd190-regress-text srct "hello from e2e-l2-ca"
restore_stock
restart_guids
