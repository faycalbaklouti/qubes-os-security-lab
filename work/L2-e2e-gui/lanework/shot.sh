#!/bin/bash
# shot.sh <out.png> [window-name-regex]  -- full-screen shot of dom0 :0 as user; optional crop to the window (with margin)
out=$1; win=${2:-}
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
tmp=/tmp/l2shot.$$.png
su user -s /bin/bash -c "$envs timeout 5 xset s reset; timeout 5 xset dpms force on; sleep 1.5; timeout 20 xfce4-screenshooter -f -s $tmp" 
mkdir -p "$(dirname $out)"; cp $tmp "$out"; rm -f $tmp
if [ -n "$win" ]; then
  wid=$(su user -s /bin/bash -c "$envs timeout 5 xdotool search --onlyvisible --name '$win'" | tail -1)
  geo=$(su user -s /bin/bash -c "$envs timeout 5 xdotool getwindowgeometry --shell $wid")
  eval "$geo"
  python3 - "$out" "$X" "$Y" "$WIDTH" "$HEIGHT" <<'PY'
import sys
from PIL import Image
p,x,y,w,h=sys.argv[1],*map(int,sys.argv[2:])
im=Image.open(p); m=40
box=(max(0,x-m),max(0,y-m-30),min(im.width,x+w+m),min(im.height,y+h+m))
im.crop(box).save(p.replace('.png','-crop.png'))
PY
fi
python3 - "$out" <<'PY'
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert('RGB'); px=list(im.getdata())
print(sys.argv[1], im.size, 'colours', len(set(px)), 'black%', round(100*sum(1 for p in px if sum(p)<30)/len(px),1))
PY
