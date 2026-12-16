#!/bin/bash
# "off": save X screensaver/DPMS settings and wake the display for a capture; "on": restore them
cd /root/e2e/RV3DLC84 || exit 1
if [ "$1" = off ]; then
  q=$(bash ./xenv.sh "timeout 5 xset q")
  echo "$(echo "$q" | awk '/timeout:/{print $2, $4}')|$(echo "$q" | awk '/Standby:/{print $2, $4, $6}')|$(echo "$q" | grep -q 'DPMS is Enabled' && echo + || echo -)" > ssaver.saved
  bash ./xenv.sh "timeout 5 xset s off; timeout 5 xset -dpms; timeout 5 xset dpms force on; timeout 5 xfce4-screensaver-command -d"
else
  IFS='|' read -r t d e < ssaver.saved
  bash ./xenv.sh "timeout 5 xset s $t; timeout 5 xset dpms $d; timeout 5 xset ${e}dpms"
fi
