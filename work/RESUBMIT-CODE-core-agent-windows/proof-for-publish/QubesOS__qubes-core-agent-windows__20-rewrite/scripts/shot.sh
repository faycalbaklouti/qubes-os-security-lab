#!/bin/bash
# shot.sh <out.png> [title]: full-screen PNG of dom0 :0, after raising windows whose title matches (caller holds LOCK.display)
out=$1; title=${2:-}
. /root/e2e/RESUBMIT-CODE-core-agent-windows/session.sh
X "timeout 5 xfce4-screensaver-command -d; timeout 5 xset s reset; timeout 5 xset dpms force on" >/dev/null 2>&1
if [ -n "$title" ]; then
  for wid in $(X "timeout 5 xdotool search --onlyvisible --name '$title'" 2>/dev/null); do
    X "timeout 5 xdotool windowactivate --sync $wid; timeout 5 xdotool windowraise $wid" >/dev/null 2>&1
  done
fi
sleep 1.5
tmp=/tmp/rcaw-shot.$$.png
X "timeout 20 python3 -c \"from PIL import ImageGrab; ImageGrab.grab(xdisplay=':0').save('$tmp')\""
mv "$tmp" "$out"
python3 -c "
from PIL import Image
im = Image.open('$out').convert('RGB'); c = im.resize((64, 48)).getcolors(5000)
print('$out', im.size, 'colours(64x48):', len(c) if c else '>5000')"
