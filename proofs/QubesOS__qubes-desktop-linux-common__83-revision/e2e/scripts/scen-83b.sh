#!/bin/bash
cd /root/e2e/RESUBMIT-V3-dlc83 || exit 1; source ./lib.sh; ARM=$1
DVM=e2e-rv3dlc-dvm; DVM2=e2e-rv3dlc-dvm2; T0=$(date +%s)
settle(){ sleep 2; for i in $(seq 60); do pgrep -u user -f "qvm-appmenus" >/dev/null || return 0; sleep 1; done; log "[$ARM] qvm-appmenus still running after 60 s"; }
menufiles(){ ls $A/$1/apps 2>/dev/null | grep -c '\.desktop$'; }
appfiles(){ ls /home/user/.local/share/applications 2>/dev/null | grep -c -F ".$2."; }
px(){ python3 -c 'import sys,PIL.Image as I; im=I.open(sys.argv[1]).convert("RGBA"); w,h=im.size; print(im.getpixel((w//2,h//2)))' "$1" 2>&1; }
start_bg(){ qvm-run -p --dispvm=$2 -- "hostname; sleep $3" > $1 2>&1 & BG=$!; for i in $(seq 90); do [ -s $1 ] && break; sleep 1; done; }
completed(){ for i in $(seq 150); do [ "$(qvm-features $1 preload-dispvm-completed 2>/dev/null)" = 1 ] && return 0; sleep 1; done; log "[$ARM] $1 not marked preload-dispvm-completed after 150 s"; return 1; }

S0=$(date +%s); sleep 1; ND=e2e-rv3dlc-nd; NE=_e2e_drv3dlc_dnd
qvm-create -q --class DispVM --template $DVM --label red $ND && qvm-start -q $ND; settle
log "[$ARM] named disposable $ND running: menu files in $A/$ND/apps: $(menufiles $ND), in ~/.local/share/applications: $(appfiles $ND $NE); $(counts $S0 $ND)"
qvm-shutdown -q --wait $ND && qvm-remove -f $ND >/dev/null; settle
log "[$ARM] named disposable $ND removed: $A/$ND $( [ -e $A/$ND ] && echo exists || echo gone), ~/.local/share/applications files: $(appfiles $ND $NE); $(counts $S0 $ND)"

S0=$(date +%s); sleep 1; I=$A/e2e-rv3dlc-red/apps.icons/thunar.png
p1=$(px $I); qvm-prefs e2e-rv3dlc-red label orange; settle
log "[$ARM] app qube e2e-rv3dlc-red label red -> orange: thunar.png centre pixel $p1 -> $(px $I); menu files: $(menufiles e2e-rv3dlc-red); $(counts $S0 e2e-rv3dlc-red)"
qvm-prefs e2e-rv3dlc-red label red; settle

S0=$(date +%s); sleep 1; TP=e2e-rv3dlc-tpl; TE=_e2e_drv3dlc_dtpl
qvm-clone -q fedora-44-xfce $TP; settle
log "[$ARM] TemplateVM clone $TP: class=$(qvm-prefs $TP klass) label=$(qvm-prefs $TP label); menu files: $(menufiles $TP), in ~/.local/share/applications: $(appfiles $TP $TE); $(counts $S0 $TP)"
S1=$(date +%s); sleep 1; TI=$(ls $A/$TP/apps.icons 2>/dev/null | head -1); p1=$(px $A/$TP/apps.icons/$TI); qvm-prefs $TP label purple; settle
log "[$ARM] TemplateVM $TP label -> purple: $TI centre pixel $p1 -> $(px $A/$TP/apps.icons/$TI); $(counts $S1 $TP)"
qvm-remove -f $TP >/dev/null; settle
log "[$ARM] TemplateVM $TP removed: $A/$TP $( [ -e $A/$TP ] && echo exists || echo gone), ~/.local/share/applications files: $(appfiles $TP $TE); $(counts $S0 $TP)"

S0=$(date +%s); sleep 1
start_bg /tmp/rv3dlc-sync.out $DVM 30; D=$(head -1 /tmp/rv3dlc-sync.out)
U qvm-sync-appmenus $D > /tmp/rv3dlc-sync.log 2>&1; rc=$?
log "[$ARM] qvm-sync-appmenus $D (auto-cleanup disposable, running) exit=$rc, last line '$(tail -1 /tmp/rv3dlc-sync.log)': $A/$D $( [ -d $A/$D ] && echo exists || echo absent); $A/$D/apps.templates $(ls $A/$D/apps.templates 2>/dev/null | wc -l) files, apps.tempicons $(ls $A/$D/apps.tempicons 2>/dev/null | wc -l) files, apps $(menufiles $D) menu files"
wait $BG; sleep 5; settle
log "[$ARM] after $D shut down and was removed: $A/$D $( [ -e $A/$D ] && echo exists || echo gone); $(counts $S0 $D)"

S0=$(date +%s); sleep 1
log "[$ARM] $DVM2: menu-items='$(qvm-features $DVM2 menu-items 2>/dev/null)' default-menu-items='$(qvm-features $DVM2 default-menu-items)'; its menu files: $(menufiles $DVM2)"
start_bg /tmp/rv3dlc-dvm2.out $DVM2 15; D2=$(head -1 /tmp/rv3dlc-dvm2.out); sleep 6
log "[$ARM] disposable $D2 of $DVM2 while running: menu-items='$(qvm-features $D2 menu-items 2>/dev/null)' default-menu-items='$(qvm-features $D2 default-menu-items 2>/dev/null)'; $A/$D2 $( [ -e $A/$D2 ] && echo exists || echo absent)"
wait $BG; sleep 5; settle
log "[$ARM] after $D2 was removed: $(counts $S0 $D2); $A/$D2 $( [ -e $A/$D2 ] && echo exists || echo gone); menu files of $DVM2: $(menufiles $DVM2)"

S0=$(date +%s); sleep 1; P=
qvm-features $DVM preload-dispvm-max 1
for i in $(seq 120); do P=$(qvm-features $DVM preload-dispvm 2>/dev/null | awk '{print $1}'); [ -n "$P" ] && break; sleep 1; done; completed $P; sleep 3
h=$(qvm-run -p --dispvm=$DVM -- hostname 2>&1); rc=$?
P2=; for i in $(seq 150); do P2=$(qvm-features $DVM preload-dispvm 2>/dev/null | awk '{print $1}'); [ -n "$P2" ] && [ "$P2" != "$P" ] && break; sleep 1; done; completed $P2; sleep 3
qvm-features --unset $DVM preload-dispvm-max
for i in $(seq 90); do { qvm-check -q $P 2>/dev/null || qvm-check -q $P2 2>/dev/null; } || break; sleep 1; done; sleep 5; settle
log "[$ARM] preloaded disposable $P used by qvm-run -p --dispvm=$DVM (ran in '$h', rc=$rc): $(counts $S0 $P); replacement $P2 (started, then preload-dispvm-max unset): $(counts $S0 $P2); both exist now: $(qvm-check -q $P 2>/dev/null && echo $P) $(qvm-check -q $P2 2>/dev/null && echo $P2)"

if [ "${SHOTS:-1}" = 1 ]; then
  ( flock -w 900 9 || { log "[$ARM] LOCK.display busy, no capture"; exit 0; }
    bash ./ssaver.sh off >/dev/null 2>&1
    had=$(pgrep -u user -f qubes-app-menu | tr '\n' ' ')
    bash ./xenv.sh "setsid qubes-app-menu --page 0 --keep-visible >/dev/null 2>&1 &" 9>&-; sleep 4
    bash ./xenv.sh "timeout 10 xdotool type --delay 120 e2e-rv3dlc-dvm"; sleep 3
    bash ./fs.sh shots/$ARM-app-menu-search-dvm.png && log "[$ARM] full-screen capture of dom0 :0, Qubes app menu searching 'e2e-rv3dlc-dvm': shots/$ARM-app-menu-search-dvm.png"
    bash ./xenv.sh "timeout 5 xdotool key Escape"; sleep 1
    for p in $(pgrep -u user -f qubes-app-menu); do case " $had " in *" $p "*) ;; *) kill $p; log "[$ARM] stopped the app menu process $p started for the capture";; esac; done
    bash ./ssaver.sh on >/dev/null 2>&1 ) 9>/root/e2e/LOCK.display
fi
log "[$ARM] qubesd journal since the start of these checks: $(journalctl -u qubesd --since "@$T0" --no-pager -o cat | grep -c -E 'Failed to (update|remove) appmenus') 'Failed to update/remove appmenus' lines, $(journalctl -u qubesd --since "@$T0" --no-pager -o cat | grep -c Traceback) tracebacks"
