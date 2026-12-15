
W=/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch
VM=$W/vm
date -u +%T
tail -n 3 $W/logs/wave6.log | cut -c1-160
if [ -f $VM/qemu.pid ] && kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null && grep -q "16B_DOM0_QUERY" $W/logs/wave6.log && ! grep -q "=== 16C" $W/logs/wave6.log; then
  python3 $W/bin/u42-qmp.py $VM/qmp.sock text "qubeslab
" >/dev/null 2>&1
  sleep 4
  python3 $W/bin/u42-qmp.py $VM/qmp.sock text "cat /proc/cmdline
" >/dev/null 2>&1
  sleep 2
  python3 $W/bin/u42-qmp.py $VM/qmp.sock text "uname -r
" >/dev/null 2>&1
  sleep 2
  python3 $W/bin/u42-qmp.py $VM/qmp.sock screendump $W/logs/16b-1dash-emergency-cmdline.ppm >/dev/null 2>&1
  python3 -c "from PIL import Image; Image.open('$W/logs/16b-1dash-emergency-cmdline.ppm').save('$W/logs/16b-1dash-emergency-cmdline.png')" && echo SHOT_OK
else
  echo "VM_NOT_IN_16B_EMERGENCY_STATE"
fi
