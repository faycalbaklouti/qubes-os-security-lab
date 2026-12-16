#!/bin/bash
# fullshot.sh <out.png> [title-regex] : (caller holds <display lock>) raise every window whose title matches, then take a full-screen PNG of dom0 :0
out=$1; win=${2:-}
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
tmp=/tmp/rv3gaw2-shot.$$.png
su user -s /bin/bash -c "$envs timeout 5 xfce4-screensaver-command -d >/dev/null 2>&1; timeout 5 xset s reset; timeout 5 xset dpms force on" >/dev/null 2>&1
if [ -n "$win" ]; then
  for wid in $(su user -s /bin/bash -c "$envs timeout 5 xdotool search --onlyvisible --name '$win'" 2>/dev/null); do
    su user -s /bin/bash -c "$envs timeout 5 xdotool windowactivate --sync $wid; timeout 5 xdotool windowraise $wid" >/dev/null 2>&1
  done
fi
sleep 1.5
su user -s /bin/bash -c "$envs timeout 20 python3 -c \"from PIL import ImageGrab; ImageGrab.grab(xdisplay=':0').save('$tmp')\"" >/dev/null 2>&1
mv $tmp "$out"
python3 -c "
from PIL import Image; im=Image.open('$out').convert('RGB'); c=im.resize((64,48)).getcolors(5000); print('$out', im.size, 'colours(64x48):', len(c) if c else '>5000')"
