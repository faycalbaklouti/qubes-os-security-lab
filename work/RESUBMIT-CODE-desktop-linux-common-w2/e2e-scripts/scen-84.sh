#!/bin/bash
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1; source ./lib.sh; ARM=$1
V=$A/e2e-rdw2-blue/apps.icons/org.mozilla.firefox.png
BAD="thunar.desktop ../../e2e-rdw2-blue/apps.icons/org.mozilla.firefox.desktop"
GOOD="thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop"
px(){ python3 -c 'import sys,PIL.Image as I; im=I.open(sys.argv[1]).convert("RGBA"); w,h=im.size; print("pixel(%d,%d)=%s" % (w//2,h//2,im.getpixel((w//2,h//2))))' "$1"; }
settle(){ for i in $(seq 60); do pgrep -f "qvm-appmenus .*$1" >/dev/null || return 0; sleep 1; done; log "[$ARM] qvm-appmenus for $1 still running after 60 s"; }
U qvm-appmenus --update --force e2e-rdw2-blue >/dev/null 2>&1
log "[$ARM] victim icon (blue qube) $V: sha256 $(sha256sum $V | cut -c1-16) $(px $V)"
cp $V shots/$ARM-victim-icon-before.png
S=$(date +%s); sleep 1
qvm-features e2e-rdw2-red menu-items "$BAD"
log "[$ARM] dom0 sets e2e-rdw2-red (label $(qvm-prefs e2e-rdw2-red label)) menu-items = '$(qvm-features e2e-rdw2-red menu-items)'"
sleep 3; settle e2e-rdw2-red
log "[$ARM] qubesd update run for e2e-rdw2-red after the feature change: $(counts $S e2e-rdw2-red)"
U qvm-appmenus --update e2e-rdw2-red 2>&1 | tail -3; log "[$ARM] qvm-appmenus --update e2e-rdw2-red exit=${PIPESTATUS[0]}"
log "[$ARM] victim icon after: sha256 $(sha256sum $V | cut -c1-16) $(px $V) $(cmp -s $V shots/$ARM-victim-icon-before.png && echo UNCHANGED || echo OVERWRITTEN)"
cp $V shots/$ARM-victim-icon-after.png
log "[$ARM] icons of e2e-rdw2-red: $(ls $A/e2e-rdw2-red/apps.icons | tr '\n' ' ')"
if [ "${SHOTS:-1}" = 1 ]; then
  ( flock -w 900 9 || { log "[$ARM] LOCK.display busy, no capture"; exit 0; }
    bash ./ssaver.sh off >/dev/null 2>&1
    bash ./xenv.sh "setsid thunar $A/e2e-rdw2-blue/apps.icons >/dev/null 2>&1 &"; sleep 6
    bash ./fs.sh shots/$ARM-victim-icons-fullscreen.png && log "[$ARM] full-screen capture of dom0 :0, Thunar on $A/e2e-rdw2-blue/apps.icons: shots/$ARM-victim-icons-fullscreen.png"
    bash ./xenv.sh "timeout 5 xdotool search --name 'apps.icons' windowclose" >/dev/null 2>&1; sleep 1
    bash ./ssaver.sh on >/dev/null 2>&1 ) 9>/root/e2e/LOCK.display
fi
log "[$ARM] regression: menu-items = '$GOOD'"
S=$(date +%s); sleep 1
qvm-features e2e-rdw2-red menu-items "$GOOD"; sleep 3; settle e2e-rdw2-red
rm -rf $A/e2e-rdw2-red/apps.icons; U qvm-appmenus --update e2e-rdw2-red >/dev/null 2>&1; echo "exit=$?" >/dev/null
log "[$ARM] icons of e2e-rdw2-red: $(ls $A/e2e-rdw2-red/apps.icons | tr '\n' ' '); menu entries: $(cd $A/e2e-rdw2-red/apps && ls *.desktop | sed 's/^org.qubes-os.vm._e2e_drdw2_dred.//' | tr '\n' ' ')"
qvm-features e2e-rdw2-red menu-items "$(qvm-features fedora-44-xfce default-menu-items)"; sleep 3; settle e2e-rdw2-red
U qvm-appmenus --update --force e2e-rdw2-blue >/dev/null 2>&1
log "[$ARM] victim icon regenerated: sha256 $(sha256sum $V | cut -c1-16) $(px $V)"
