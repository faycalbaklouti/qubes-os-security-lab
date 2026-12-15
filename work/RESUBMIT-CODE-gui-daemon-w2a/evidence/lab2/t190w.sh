#!/bin/bash
# t190w.sh: qubes-gui-daemon#190 (image paste) and #195 (SELinux module install) on this dom0,
# with dom0 RPMs built from main and from the two revisions; official 4.3.20 RPMs restored at the end
set -u
R=/root/e2e/GDW2A; A=gdw2a-src; Bq=gdw2a-dst; S=$R/shots
mkdir -p $S $R/logs
exec > >(tee -a $R/logs/t190w.log) 2>&1
echo "   $(date -u +%FT%TZ) waiting for the dom0 lock"
exec 9>/root/e2e/LOCK; flock -w 7200 9 || { echo "LOCK busy"; echo GDW2A-DONE; exit 3; }
echo "== $(date -u +%FT%TZ) lock taken on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), $(cat /etc/qubes-release), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 kernel $(uname -r), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
sl(){ echo "$(date -u +%FT%TZ) RESUBMIT-CODE-gui-daemon-w2a $*" >> /root/e2e/SWAP.log; }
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
restart_qubes(){
    qvm-shutdown --wait --timeout 120 $A $Bq 2> /dev/null
    for v in $A $Bq; do qvm-check -q --running $v 2> /dev/null && { echo "   $v still running after the shutdown: qvm-kill"; qvm-kill $v; }; done
    qvm-start -q $A $Bq 9>&-
    for v in $A $Bq; do for i in 1 2 3 4 5 6; do qvm-run -p $v true > /dev/null 2>&1 && break; sleep 5; done; done
    for v in $A $Bq; do qvm-run -p $v "cat > /home/user/l2e_clip.py" < $R/harness/l2e_clip.py; done
    for v in $A $Bq; do pkill -f "qubes-guid -N $v "; done; sleep 1
    for v in $A $Bq; do asuser /usr/bin/qvm-start-daemon $v > /dev/null 2>&1 9>&-; done; sleep 3
    for v in $A $Bq; do echo "   qubes-guid of $v: pid $(pgrep -f "qubes-guid -N $v " | head -1), $(qvm-run -p $v 'rpm -q qubes-gui-agent')"; done
}
win_wait(){ local i w; for i in $(seq 1 90); do w=$(asuser timeout 5 xdotool search --name "^$1\$" 2> /dev/null | head -1); [ -n "$w" ] && { echo "$w"; return 0; }; sleep 1; done; return 1; }
act_key(){
    local w; w=$(win_wait "$1") || { echo "   window $1 not on screen after 90 s"; return 1; }
    asuser timeout 10 xdotool windowactivate --sync "$w" && echo "   window $1 ($w) active: $(asuser timeout 5 xdotool getactivewindow)"
    asuser timeout 5 xdotool key --clearmodifiers "$2"
}
clipfiles(){ ls -la --time-style=+%T /var/run/qubes/qubes-clipboard.* 2> /dev/null | awk '{print "    ", $1, $5, $6, $NF}'; echo "     metadata: $(tr '\n' ' ' < /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null | cut -c1-330)"; }
copy_wait(){ local i; for i in $(seq 1 60); do [ /var/run/qubes/qubes-clipboard.bin.metadata -nt $R/logs/.case ] && grep -q '"copy_action":1' /var/run/qubes/qubes-clipboard.bin.metadata && return 0; sleep 1; done; return 1; }
paste_wait(){ local i; for i in $(seq 1 90); do kill -0 "$1" 2> /dev/null || return 0; qvm-run -p $Bq 'cat /tmp/dst.log' 2> /dev/null | grep -q -E "$2" && return 0; sleep 1; done; return 1; }
qwins(){ asuser timeout 5 wmctrl -l 2> /dev/null | grep -E 'L2E-(SRC|DST)' | awk '{print "     " $1, $NF}'; }
case_run(){
    qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
    qvm-run -p -q $A "(python3 /home/user/l2e_clip.py ${*:2} > /tmp/src.log 2>&1 &)"
    qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py dst > /tmp/dst.log 2>&1 &)"
    win_wait L2E-SRC > /dev/null && win_wait L2E-DST > /dev/null || echo "   test windows not on screen after 90 s"
    echo "   source: $(qvm-run -p $A 'cat /tmp/src.log')"
    echo "   test windows on dom0's screen:"; qwins
    touch $R/logs/.case
    act_key L2E-SRC ctrl+shift+c
    copy_wait && echo "   after Ctrl+Shift+C in $A (dom0 clipboard written):" || echo "   after Ctrl+Shift+C in $A: dom0 clipboard NOT written within 60 s"
    clipfiles
    local gb; gb=$(pgrep -f "qubes-guid -N $Bq " | head -1)
    act_key L2E-DST ctrl+shift+v
    local want; if [ "$2" = srct ]; then want="TEXT '$3'"; else want="IMAGE $3x$4 "; fi
    paste_wait "$gb" "$want" || echo "   neither an exit nor the pasted data within 90 s"
    echo "   after Ctrl+Shift+V in $Bq: qubes-guid of $Bq (pid $gb) running: $(kill -0 "$gb" 2> /dev/null && echo yes || echo NO)"
    echo "   test windows on dom0's screen:"; qwins
    cp /var/log/qubes/guid.$Bq.log $R/logs/guid-$Bq-$1.log
    echo "   last lines of /var/log/qubes/guid.$Bq.log:"; tail -n 4 /var/log/qubes/guid.$Bq.log | sed 's/^/     /'
    echo "   what the test program in $Bq sees on its clipboard:"; qvm-run -p $Bq 'cat /tmp/dst.log' 2>&1 | sed 's/^/     /'
    bash $R/shot.sh $S/190-$1.png 9>&-
    echo "   screenshot: 190-$1.png"
}
MOD0=$(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$')
finish(){
    echo; echo "######## restore"
    qvm-run -p -q $A 'pkill -f l2e_clip.py' 2> /dev/null; qvm-run -p -q $Bq 'pkill -f l2e_clip.py' 2> /dev/null
    qvm-shutdown --wait $A $Bq 2> /dev/null
    echo "-- install the official 4.3.20 RPMs"
    bash $R/pkg.sh set $R/stock '^qubes-(gui|audio)' 2>&1 | tee -a $R/logs/rpm-output.log | rpmout
    bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
    if [ "$(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$')" != "$MOD0" ] && [ "$MOD0" = 0 ]; then semodule -X 200 -r qubes-gui-daemon 2>&1 | sed 's/^/   /'; fi
    modstore
    local v=clean
    for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do
        out=$(rpm -V $p 2>&1); echo "   rpm -V $p: ${out:-clean}"; [ -n "$out" ] && v=DIRTY
    done
    sl "SWAP END restored the official 4.3.20 RPMs: $(rpm -q qubes-gui-daemon), qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16), rpm -V $v, qubes-gui-daemon SELinux module in the store: $(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$') (was $MOD0); test qubes shut down"
    echo GDW2A-DONE
}
trap finish EXIT
if bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the official 4.3.20 set: stop"; bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)'; trap - EXIT; echo GDW2A-DONE; exit 3; fi
sl "START: dom0 package swap of the qubes-gui-daemon set (official 4.3.20, gdw2amain = main 4d8c2519, gdw2a190 = revision of #190 87e1d5c1, gdw2a195 = revision of #195 0f9fd4cb) with throwaway qubes $A and $Bq; official RPMs restored at the end (boot_id $(cat /proc/sys/kernel/random/boot_id))"
echo "-- at the start"; pkgs; modstore

echo; echo "######## #195 before: official qubes-gui-daemon-selinux 4.3.20 reinstalled, so that its %post runs"
sl "SWAP qubes-gui-daemon-selinux 4.3.20 reinstalled (official RPM)"
rpm -Uvh --replacepkgs $R/stock/qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64.rpm 2>&1 | tee -a $R/logs/rpm-output.log | rpmout
modstore

echo; echo "######## main (gdw2amain): #190 before, #195 before"
pset gdw2amain main; restart_qubes
echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run main-2560x1600 src 2560 1600

echo; echo "######## revision of #190 (gdw2a190)"
pset gdw2a190 "revision of #190"; restart_qubes
echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run rev190-2560x1600 src 2560 1600
echo "-- 3840x2160 image (33,177,600 bytes of RGBA, under the default 32 MiB limit)"; case_run rev190-3840x2160 src 3840 2160
echo "-- regression: 400x300 image"; case_run rev190-regress-400x300 src 400 300
echo "-- regression: text"; case_run rev190-regress-text srct hello-from-the-source-qube

echo; echo "######## main again (gdw2amain): #190 reverted"
pset gdw2amain "main again"; restart_qubes
echo "-- 2560x1600 image (16,384,000 bytes of RGBA)"; case_run main-again-2560x1600 src 2560 1600

echo; echo "######## revision of #195 (gdw2a195): #195 after"
pset gdw2a195 "revision of #195"; restart_qubes
echo "-- regression: text paste with this build"; case_run rev195-regress-text srct hello-from-the-source-qube
echo "-- module removed again, so that the next install starts from the same store"
semodule -X 200 -r qubes-gui-daemon 2>&1 | sed 's/^/   /'; modstore

echo; echo "######## main again (gdw2amain): #195 reverted"
pset gdw2amain "main again for #195"
