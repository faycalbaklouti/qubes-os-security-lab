#!/bin/bash
# t190v3e.sh: qubes-gui-daemon#190 on dom0 RPMs built from main, the revision and main again, with the two qubes booted once: the
# 2560x1600 paste with full-screen shots, text, a 400x300 image, a 64 MiB paste with the source qube's limit raised, and a target
# qube that stops reading. Before each case every qubes-guid of both qubes is stopped (also the re-executed "qubes-guid -f" that
# t190v3b.sh missed), their GUI agents are restarted, qubes-guid is started once the agent's X server is up (t190v3d.sh started it
# too early) and checked to stay up, and the log records whether qubes-guid runs the installed binary
set -u
R=/root/e2e/RV3GD; A=paste-source; Bq=paste-target; S=$R/shots
mkdir -p $S $R/logs
exec > >(tee -a $R/logs/t190v3e.log) 2>&1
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
guid_pid(){ pgrep -n -f "^/usr/bin/qubes-guid (-f )?-N $1 "; }
kill_guids(){
    local i
    pkill -f "^/usr/bin/qubes-guid (-f )?-N $1 "
    for i in $(seq 1 30); do [ -z "$(guid_pid $1)" ] && return 0; sleep 1; done
    pkill -9 -f "^/usr/bin/qubes-guid (-f )?-N $1 "; sleep 2
}
agent_restart(){
    timeout 400 qvm-run -p -u root $1 't=$(date "+%F %T"); systemctl reset-failed qubes-gui-agent; systemctl restart qubes-gui-agent
        for i in $(seq 1 150); do journalctl -u qubes-gui-agent --since "$t" -o cat | grep -q "somebody connected" && break; sleep 2; done
        echo "$(systemctl is-active qubes-gui-agent), its X server connected after about $((i * 2)) s"' 9>&- 8>&- | sed "s/^/   GUI agent in $1 restarted: /"
}
guid_up(){
    local p; p=$(guid_pid $1)
    [ -n "$p" ] && sleep 3 && kill -0 "$p" 2> /dev/null
}
start_guid(){
    local k
    for k in 1 2 3 4 5 6; do
        timeout 300 runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@" > /dev/null 2>&1 9>&- 8>&- || echo "   start of qubes-guid ($*): exit $?"
        guid_up "$V" && return 0
        echo "   qubes-guid of $V not up after start $k ($(tail -n 1 /var/log/qubes/guid.$V.log)), again in 10 s"; sleep 10
    done
    return 1
}
guid_check(){
    local p; p=$(guid_pid $1)
    [ -z "$p" ] && { echo "   qubes-guid of $1: not running"; return 1; }
    echo "   qubes-guid of $1: pid $p, $(readlink /proc/$p/exe), sha256 $(sha256sum < /proc/$p/exe | cut -c1-16); installed binary sha256 $(sha256sum < /usr/bin/qubes-guid | cut -c1-16): $([ "$(sha256sum < /proc/$p/exe)" = "$(sha256sum < /usr/bin/qubes-guid)" ] && echo same || echo DIFFERENT)"
}
boot_qubes(){
    local v
    for v in $A $Bq; do
        qvm-check -q --running $v 2> /dev/null || qvm-start -q $v 9>&- 8>&- || echo "   $v did not start"
        timeout 900 qvm-run -p $v 'for i in $(seq 1 300); do test -S /tmp/.X11-unix/X0 && exit 0; sleep 2; done; exit 1' > /dev/null 2>&1 9>&- 8>&- \
            && echo "   $v: X server up" || echo "   $v: no X server after the wait"
        qvm-run -p $v "cat > /home/user/l2e_clip.py" < $R/harness/l2e_clip.py
    done
}
restart_guids(){
    local v
    for v in $A $Bq; do
        kill_guids $v
        agent_restart $v
        V=$v start_guid /usr/bin/qvm-start-daemon $v
    done
    sleep 5
    for v in $A $Bq; do guid_check $v; done
}
win_wait(){ local i w; for i in $(seq 1 "${2:-300}"); do w=$(asuser timeout 5 xdotool search --onlyvisible --name "^$1\$" 2> /dev/null | head -1); [ -n "$w" ] && { echo "$w"; return 0; }; sleep 1; done; return 1; }
act_key(){
    local w i a; w=$(win_wait "$1") || { echo "   window $1 not on screen after 300 s"; return 1; }
    for i in 1 2 3 4 5; do
        asuser timeout 10 xdotool windowactivate --sync "$w" > /dev/null 2>&1
        a=$(asuser timeout 5 xdotool getactivewindow 2> /dev/null)
        [ "$a" = "$w" ] && break; sleep 2
    done
    echo "   window $1 ($w) active: $([ "$a" = "$w" ] && echo yes || echo "no ($a)"), key $2"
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
    win_wait L2E-SRC > /dev/null && win_wait L2E-DST > /dev/null || echo "   test windows not on screen after 300 s"
    echo "   source: $(qvm-run -p $A 'cat /tmp/src.log')"
    echo "   test windows on dom0's screen:"; qwins
}
# case_run <tag> <timeout s> src W H | srct TEXT: copy in the source qube, paste in the target qube, then a full-screen shot
case_run(){
    local tag=$1 to=$2; shift 2
    start_programs "$@"
    guid_check $A; guid_check $Bq
    touch $R/logs/.case
    act_key L2E-SRC ctrl+shift+c
    meta_wait copy_action "$to" && echo "   after Ctrl+Shift+C in $A (dom0 clipboard written):" || echo "   after Ctrl+Shift+C in $A: dom0 clipboard NOT written within $to s"
    clipfiles
    local gb; gb=$(guid_pid $Bq)
    act_key L2E-DST ctrl+shift+v
    local want; if [ "$1" = srct ]; then want="TEXT '$2'"; else want="IMAGE $2x$3 "; fi
    paste_wait "$gb" "$want" "$to" || echo "   neither an exit nor the pasted data within $to s"
    sleep 2
    echo "   after Ctrl+Shift+V in $Bq: qubes-guid of $Bq (pid $gb) running: $(kill -0 "$gb" 2> /dev/null && echo yes || echo NO)"
    echo "   test windows on dom0's screen:"; qwins
    cp /var/log/qubes/guid.$Bq.log $R/logs/guid-$Bq-$tag.log
    echo "   last lines of /var/log/qubes/guid.$Bq.log:"; tail -n 3 /var/log/qubes/guid.$Bq.log | sed 's/^/     /'
    echo "   what the test program in $Bq sees on its clipboard:"; qvm-run -p $Bq 'cat /tmp/dst.log' 2>&1 | sed 's/^/     /'
    bash $R/shot.sh $S/190-$tag.png 9>&- 8>&- | sed 's/^/   screenshot: /'
}
# stopread_run <tag> W H N: the target qube's GUI agent is stopped (SIGSTOP), then up to N copy-and-paste rounds of a WxH image
stopread_run(){
    local tag=$1 w=$2 h=$3 n=$4 k gb alive i
    start_programs src "$w" "$h"
    guid_check $Bq
    qvm-run -p -u root $Bq 'pkill -STOP -x qubes-gui; ps -o pid=,stat=,comm= -C qubes-gui' | sed 's/^/   GUI agent in the target qube stopped: /'
    gb=$(guid_pid $Bq)
    for k in $(seq 1 "$n"); do
        touch $R/logs/.case
        act_key L2E-SRC ctrl+shift+c > /dev/null
        meta_wait copy_action 180 || { echo "   round $k: dom0 clipboard NOT written within 180 s"; break; }
        act_key L2E-DST ctrl+shift+v > /dev/null
        meta_wait paste_action 60 || echo "   round $k: no paste recorded in the clipboard metadata within 60 s"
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
    kill_guids $A; agent_restart $A
    V=$A start_guid "${cmd[@]}" --max-clipboard-image-size=67108864
    echo "   qubes-guid of $A started again with $(tr '\0' ' ' < /proc/$(guid_pid $A)/cmdline | grep -o -- '--max-clipboard-image-size=[0-9]*')"
    guid_check $A
}
MOD0=$(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$')
finish(){
    exec >> $R/logs/t190v3e.log 2>&1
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
trap 'exit 130' INT TERM HUP
if bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the official 4.3.20 set: stop"; bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)'; trap - EXIT; echo RV3GD-DONE; exit 3; fi
sl "START: fourth run, dom0 package swap of the qubes-gui-daemon set (main, rev190, main again) under LOCK and LOCK.display, throwaway qubes $A and $Bq booted once; before each case all their qubes-guid processes stopped, GUI agents restarted, qubes-guid started with qvm-start-daemon once the agent is up; official 4.3.20 RPMs restored at the end (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a))"
echo "-- at the start"; pkgs; modstore
echo "-- boot the two qubes once"; boot_qubes

echo; echo "######## main (4d8c2519)"
pset main "main"
restart_guids; echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run main-2560x1600 180 src 2560 1600
restart_guids; echo "-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)"; stopread_run main-stopread 1600 1000 16

echo; echo "######## revision (a1ecf0e9, tree c1befca7)"
pset rev190 "revision"
restart_guids; echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run rev190-2560x1600 180 src 2560 1600
restart_guids; echo "-- regression: text"; case_run rev190-text 120 srct hello-from-the-source-qube
restart_guids; echo "-- regression: 400x300 image (480,000 bytes of RGBA)"; case_run rev190-400x300 120 src 400 300
restart_guids; echo "-- 4096x4096 image (67,108,864 bytes of RGBA, the protocol maximum), the source qube's limit raised to 64 MiB"
raise_source_limit; case_run rev190-4096x4096 300 src 4096 4096
restart_guids; echo "-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)"; stopread_run rev190-stopread 1600 1000 16

echo; echo "######## main again (4d8c2519)"
pset main "main again"
restart_guids; echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run main-again-2560x1600 180 src 2560 1600
