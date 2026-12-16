#!/bin/bash
# t190v3.sh: qubes-gui-daemon#190 on dom0 RPMs built from main, the revision and main again: the 2560x1600 paste with
# full-screen shots, a 64 MiB paste with the source qube's limit raised, and a target qube that stops reading
set -u
R=/root/e2e/RV3GD; A=paste-source; Bq=paste-target; S=$R/shots
mkdir -p $S $R/logs
exec > >(tee -a $R/logs/t190v3.log) 2>&1
echo "   $(date -u +%FT%TZ) waiting for the dom0 lock and the display lock"
exec 9>/root/e2e/LOCK; flock -w 3600 9 || { echo "LOCK busy"; echo RV3GD-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 3600 8 || { echo "LOCK.display busy"; echo RV3GD-DONE; exit 3; }
echo "== $(date -u +%FT%TZ) locks taken on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), $(cat /etc/qubes-release), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 kernel $(uname -r), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
sl(){ echo "$(date -u +%FT%TZ) RESUBMIT-V3-gui-daemon $*" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
pkgs(){ echo "   $(rpm -q qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux | tr '\n' ' ')"; echo "   /usr/bin/qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"; }
modstore(){ echo "   qubes-gui-daemon module in the SELinux store: $(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$')"; }
rpmout(){ grep -i -E 'Updating|Downgrading|Installing|Reinstalling|error|fail|resolve|semodule' | grep -v -i 'debuginfo' | sed 's/^/   /'; }
pset(){
    echo "-- install $1 ($2)"; sl "SWAP $1 ($2)"
    bash $R/pkg.sh set $R/rpms/$1 '^qubes-(gui|audio)' 2>&1 | tee -a $R/logs/rpm-output.log | rpmout
    pkgs; modstore
}
guid_pid(){ pgrep -f "qubes-guid -N $1 " | head -1; }
restart_qubes(){
    qvm-shutdown --wait --timeout 120 $A $Bq 2> /dev/null
    for v in $A $Bq; do qvm-check -q --running $v 2> /dev/null && { echo "   $v still running after the shutdown: qvm-kill"; qvm-kill $v; }; done
    qvm-start -q $A $Bq 9>&- 8>&-
    for v in $A $Bq; do for i in 1 2 3 4 5 6; do qvm-run -p $v true > /dev/null 2>&1 && break; sleep 5; done; done
    for v in $A $Bq; do qvm-run -p $v "cat > /home/user/l2e_clip.py" < $R/harness/l2e_clip.py; done
    for v in $A $Bq; do pkill -f "qubes-guid -N $v "; done; sleep 1
    for v in $A $Bq; do asuser /usr/bin/qvm-start-daemon $v > /dev/null 2>&1 9>&- 8>&-; done; sleep 3
    for v in $A $Bq; do echo "   qubes-guid of $v: pid $(guid_pid $v), $(qvm-run -p $v 'rpm -q qubes-gui-agent')"; done
}
win_wait(){ local i w; for i in $(seq 1 90); do w=$(asuser timeout 5 xdotool search --name "^$1\$" 2> /dev/null | head -1); [ -n "$w" ] && { echo "$w"; return 0; }; sleep 1; done; return 1; }
act_key(){
    local w; w=$(win_wait "$1") || { echo "   window $1 not on screen after 90 s"; return 1; }
    asuser timeout 10 xdotool windowactivate --sync "$w" > /dev/null 2>&1
    asuser timeout 5 xdotool key --clearmodifiers "$2"
}
clipfiles(){ ls -la --time-style=+%T /var/run/qubes/qubes-clipboard.* 2> /dev/null | awk '{print "    ", $1, $5, $6, $NF}'; echo "     metadata: $(tr '\n' ' ' < /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null | cut -c1-330)"; }
meta_wait(){ local i; for i in $(seq 1 "$2"); do [ /var/run/qubes/qubes-clipboard.bin.metadata -nt $R/logs/.case ] && grep -q "\"$1\":1" /var/run/qubes/qubes-clipboard.bin.metadata && return 0; sleep 1; done; return 1; }
paste_wait(){ local i; for i in $(seq 1 "$3"); do kill -0 "$1" 2> /dev/null || return 0; qvm-run -p $Bq 'cat /tmp/dst.log' 2> /dev/null | grep -q -E "$2" && return 0; sleep 1; done; return 1; }
qwins(){ asuser timeout 5 wmctrl -l 2> /dev/null | grep -E 'L2E-(SRC|DST)' | awk '{print "     " $1, $NF}'; }
start_programs(){
    qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
    qvm-run -p -q $A "(python3 /home/user/l2e_clip.py $* > /tmp/src.log 2>&1 &)"
    qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py dst > /tmp/dst.log 2>&1 &)"
    win_wait L2E-SRC > /dev/null && win_wait L2E-DST > /dev/null || echo "   test windows not on screen after 90 s"
    echo "   source: $(qvm-run -p $A 'cat /tmp/src.log')"
    echo "   test windows on dom0's screen:"; qwins
}
# case_run <tag> <timeout s> src W H | srct TEXT: copy in the source qube, paste in the target qube, then a full-screen shot
case_run(){
    local tag=$1 to=$2; shift 2
    start_programs "$@"
    touch $R/logs/.case
    act_key L2E-SRC ctrl+shift+c
    meta_wait copy_action "$to" && echo "   after Ctrl+Shift+C in $A (dom0 clipboard written):" || echo "   after Ctrl+Shift+C in $A: dom0 clipboard NOT written within $to s"
    clipfiles
    local gb; gb=$(guid_pid $Bq)
    act_key L2E-DST ctrl+shift+v
    local want; if [ "$1" = srct ]; then want="TEXT '$2'"; else want="IMAGE $2x$3 "; fi
    paste_wait "$gb" "$want" "$to" || echo "   neither an exit nor the pasted data within $to s"
    echo "   after Ctrl+Shift+V in $Bq: qubes-guid of $Bq (pid $gb) running: $(kill -0 "$gb" 2> /dev/null && echo yes || echo NO)"
    echo "   test windows on dom0's screen:"; qwins
    cp /var/log/qubes/guid.$Bq.log $R/logs/guid-$Bq-$tag.log
    echo "   last lines of /var/log/qubes/guid.$Bq.log:"; tail -n 3 /var/log/qubes/guid.$Bq.log | sed 's/^/     /'
    echo "   what the test program in $Bq sees on its clipboard:"; qvm-run -p $Bq 'cat /tmp/dst.log' 2>&1 | sed 's/^/     /'
    bash $R/shot.sh $S/190-$tag.png 9>&- 8>&- | sed 's/^/   screenshot: /'
}
# stopread_run <tag> W H N: the target qube's GUI agent is stopped (SIGSTOP), then up to N copy-and-paste rounds of a WxH image
stopread_run(){
    local tag=$1 w=$2 h=$3 n=$4 k gb alive
    start_programs src "$w" "$h"
    qvm-run -p -u root $Bq 'pkill -STOP -x qubes-gui; ps -o pid=,stat=,comm= -C qubes-gui' | sed 's/^/   GUI agent in the target qube stopped: /'
    gb=$(guid_pid $Bq)
    for k in $(seq 1 "$n"); do
        touch $R/logs/.case
        act_key L2E-SRC ctrl+shift+c
        meta_wait copy_action 60 || { echo "   round $k: dom0 clipboard NOT written within 60 s"; break; }
        act_key L2E-DST ctrl+shift+v
        meta_wait paste_action 30 || echo "   round $k: no paste recorded in the clipboard metadata within 30 s"
        alive=yes; for i in 1 2 3; do kill -0 "$gb" 2> /dev/null || { alive=NO; break; }; sleep 1; done
        echo "   round $k: pasted $((k * w * h * 4)) bytes of images in all; qubes-guid of $Bq (pid $gb) running: $alive"
        [ $alive = NO ] && break
    done
    cp /var/log/qubes/guid.$Bq.log $R/logs/guid-$Bq-$tag.log
    echo "   last lines of /var/log/qubes/guid.$Bq.log:"; tail -n 3 /var/log/qubes/guid.$Bq.log | sed 's/^/     /'
    qvm-run -p -u root $Bq 'pkill -CONT -x qubes-gui' 2> /dev/null
}
# raise_source_limit: restart the source qube's qubes-guid with --max-clipboard-image-size=67108864
raise_source_limit(){
    local p; p=$(guid_pid $A)
    local -a cmd; mapfile -d '' -t cmd < /proc/$p/cmdline
    kill "$p"; for i in $(seq 1 20); do kill -0 "$p" 2> /dev/null || break; sleep 0.5; done
    asuser "${cmd[@]}" --max-clipboard-image-size=67108864 > /dev/null 2>&1 9>&- 8>&- &
    for i in $(seq 1 30); do [ -n "$(guid_pid $A)" ] && break; sleep 1; done; sleep 3
    echo "   qubes-guid of $A restarted: pid $(guid_pid $A), $(tr '\0' ' ' < /proc/$(guid_pid $A)/cmdline | grep -o -- '--max-clipboard-image-size=[0-9]*')"
}
MOD0=$(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$')
finish(){
    echo; echo "######## restore"
    qvm-run -p -q -u root $Bq 'pkill -CONT -x qubes-gui' 2> /dev/null
    qvm-run -p -q $A 'pkill -f l2e_clip.py' 2> /dev/null; qvm-run -p -q $Bq 'pkill -f l2e_clip.py' 2> /dev/null
    qvm-shutdown --wait $A $Bq 2> /dev/null
    echo "-- install the official 4.3.20 RPMs"
    bash $R/pkg.sh set $R/stock '^qubes-(gui|audio)' 2>&1 | tee -a $R/logs/rpm-output.log | rpmout
    bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
    if [ "$(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$')" != "$MOD0" ] && [ "$MOD0" = 0 ]; then semodule -X 200 -r qubes-gui-daemon 2>&1 | sed 's/^/   /'; fi
    modstore
    local v=clean out p
    for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do
        out=$(rpm -V $p 2>&1); echo "   rpm -V $p: ${out:-clean}"; [ -n "$out" ] && v=DIRTY
    done
    sl "SWAP END restored the official 4.3.20 RPMs: $(rpm -q qubes-gui-daemon), qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16), rpm -V $v, qubes-gui-daemon SELinux module in the store: $(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$') (was $MOD0); test qubes shut down; LOCK and LOCK.display released"
    echo RV3GD-DONE
}
trap finish EXIT
if bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the official 4.3.20 set: stop"; bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)'; trap - EXIT; echo RV3GD-DONE; exit 3; fi
sl "START: dom0 package swap of the qubes-gui-daemon set (main, rev190, main again) under LOCK and LOCK.display, throwaway qubes $A and $Bq; official 4.3.20 RPMs restored at the end (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a))"
echo "-- at the start"; pkgs; modstore

echo; echo "######## main (4d8c2519)"
pset main "main"; restart_qubes
echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run main-2560x1600 90 src 2560 1600
restart_qubes
echo "-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)"; stopread_run main-stopread 1600 1000 16

echo; echo "######## revision (b26eb40c, tree c1befca7)"
pset rev190 "revision"; restart_qubes
echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run rev190-2560x1600 90 src 2560 1600
echo "-- regression: text"; case_run rev190-text 60 srct hello-from-the-source-qube
echo "-- 4096x4096 image (67,108,864 bytes of RGBA, the protocol maximum), the source qube's limit raised to 64 MiB"
raise_source_limit; case_run rev190-4096x4096 240 src 4096 4096
restart_qubes
echo "-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)"; stopread_run rev190-stopread 1600 1000 16

echo; echo "######## main again (4d8c2519)"
pset main "main again"; restart_qubes
echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run main-again-2560x1600 90 src 2560 1600
