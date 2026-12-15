#!/bin/bash
# #363 qui-updater: non-finite progress. Official 4.3.26 RPM vs v4.3.26 + PR commit RPM; real qubes-update-gui on :0
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-upd e2e-l2-upd2"
S=$B/shots/363; mkdir -p $S
hdr "(rerun b: progress sequence 10/inf/50/100 so that inf reaches the GUI) qubes-desktop-linux-manager#363 head 931a8ba17616 (backported onto v4.3.26 as d400041e)"
rpm -q qubes-core-dom0-linux
printf "10.0\ninf\n50.0\n100.0\n<EOF>\n" | (qvm-start -q e2e-l2-upd; qvm-run -p -u root e2e-l2-upd "cat > /etc/l2e-progress")
for q in e2e-l2-upd e2e-l2-upd2; do qvm-start -q $q 2>/dev/null; echo "   $q prints on the update agent's stderr: $(qvm-run -p -u root $q 'tr "\n" "|" < /etc/l2e-progress')"; done
qvm-shutdown --wait e2e-l2-upd e2e-l2-upd2; sleep 5
for build in stock bpdlm363; do
  echo; echo "######## $build"
  bash $B/pkg.sh set $build '^qubes-desktop-linux-manager$' >/dev/null 2>&1; bash $B/pkg.sh check $build '^qubes-desktop-linux-manager$'
  asuser qubes-update-gui --targets e2e-l2-upd,e2e-l2-upd2 --force-update > $B/logs/363-$build-gui.log 2>&1 &
  P=$!; sleep 45
  W=$(asuser timeout 5 xdotool search --onlyvisible --name "Qubes OS Update" | head -1); echo "   updater window $W: $(asuser timeout 5 xdotool getwindowname $W)"
  asuser timeout 5 xdotool windowactivate $W 2>/dev/null; sleep 1
  bash $B/shot.sh $S/363-$build-progress.png "Qubes OS Update"
  echo "   updater still running: $(kill -0 $P 2>/dev/null && echo yes || echo no)"
  grep -E "Traceback|Error|Exception|inf" $B/logs/363-$build-gui.log | head -8 | sed 's/^/   log: /'
  kill $P 2>/dev/null; sleep 1; pkill -u user -f qubes-update-gui; wait
  qvm-shutdown --wait e2e-l2-upd e2e-l2-upd2 2>/dev/null; sleep 5
done
bash $B/pkg.sh set stock '^qubes-desktop-linux-manager$' >/dev/null 2>&1; bash $B/pkg.sh check stock '^qubes-desktop-linux-manager$'; rpm -V qubes-desktop-linux-manager && echo "rpm -V clean"
