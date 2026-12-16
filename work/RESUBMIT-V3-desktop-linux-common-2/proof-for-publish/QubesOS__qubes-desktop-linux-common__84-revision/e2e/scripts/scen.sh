#!/bin/bash
# one arm: a red qube's menu-items points at the blue qube's icon; then normal and empty menu-items
cd /root/e2e/RV3DLC84 || exit 1; source ./lib.sh; ARM=$1
BLUE=e2e-rv3dlc84-blue; RED=e2e-rv3dlc84-red
V=$A/$BLUE/apps.icons/org.mozilla.firefox.png
BAD="thunar.desktop ../../$BLUE/apps.icons/org.mozilla.firefox.desktop"
GOOD="thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop"
px(){ python3 -c 'import sys,PIL.Image as I; im=I.open(sys.argv[1]).convert("RGBA"); w,h=im.size; print("pixel(%d,%d)=%s" % (w//2,h//2,im.getpixel((w//2,h//2))))' "$1"; }
settle(){ for i in $(seq 60); do pgrep -f "qvm-appmenus .*$RED" >/dev/null || return 0; sleep 1; done; log "[$ARM] qvm-appmenus for $RED still running after 60 s"; }
icons(){ ls $A/$RED/apps.icons 2>/dev/null | tr '\n' ' '; }
U qvm-appmenus --update --force $BLUE >/dev/null 2>&1
log "[$ARM] blue qube's icon $V: sha256 $(sha256sum $V | cut -c1-16) $(px $V)"
cp $V shots/$ARM-blue-icon-before.png
qvm-features $RED menu-items "$BAD"; sleep 3; settle
log "[$ARM] dom0 sets $RED (label $(qvm-prefs $RED label)) menu-items = '$(qvm-features $RED menu-items)'"
U qvm-appmenus --update --force $RED >/dev/null 2>&1; log "[$ARM] qvm-appmenus --update --force $RED exit=$?"
log "[$ARM] blue qube's icon after: sha256 $(sha256sum $V | cut -c1-16) $(px $V) $(cmp -s $V shots/$ARM-blue-icon-before.png && echo UNCHANGED || echo OVERWRITTEN)"
cp $V shots/$ARM-blue-icon-after.png
log "[$ARM] icons of $RED: $(icons)"
if [ "${SHOTS:-1}" = 1 ]; then
  ( flock -w 900 9 || { log "[$ARM] LOCK.display busy, no capture"; exit 0; }
    bash ./ssaver.sh off >/dev/null 2>&1; sleep 2
    bash ./xenv.sh "setsid thunar $A/$BLUE/apps.icons >/dev/null 2>&1 9>&- &"; sleep 6
    bash ./xenv.sh "timeout 5 xset s reset; timeout 20 xfce4-screenshooter -f -s /tmp/rv3dlc84-shot.png" >/dev/null 2>&1
    [ -s /tmp/rv3dlc84-shot.png ] && mv /tmp/rv3dlc84-shot.png shots/$ARM-blue-icons-fullscreen.png && log "[$ARM] full-screen capture of dom0 :0, Thunar on $A/$BLUE/apps.icons: shots/$ARM-blue-icons-fullscreen.png"
    bash ./xenv.sh "timeout 5 xdotool search --name 'apps.icons' windowclose" >/dev/null 2>&1; sleep 1
    bash ./ssaver.sh on >/dev/null 2>&1 ) 9>/root/e2e/LOCK.display
fi
log "[$ARM] regression: menu-items = '$GOOD'"
qvm-features $RED menu-items "$GOOD"; sleep 3; settle
U qvm-appmenus --update --force $RED >/dev/null 2>&1
log "[$ARM] icons of $RED: $(icons); menu entries: $(cd $A/$RED/apps && ls *.desktop 2>/dev/null | sed 's/^org.qubes-os.vm._e2e_drv3dlc84_dred.//' | tr '\n' ' ')"
log "[$ARM] regression: menu-items = '' (empty)"
qvm-features $RED menu-items ""; sleep 3; settle
U qvm-appmenus --update --force $RED >/dev/null 2>&1
log "[$ARM] icons of $RED: '$(icons)'"
U qvm-appmenus --update --force $BLUE >/dev/null 2>&1
log "[$ARM] blue qube's icon regenerated: sha256 $(sha256sum $V | cut -c1-16) $(px $V)"
