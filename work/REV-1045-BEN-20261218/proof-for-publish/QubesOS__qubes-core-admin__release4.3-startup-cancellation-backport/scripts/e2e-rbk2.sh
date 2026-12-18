#!/bin/bash
# usage: e2e-rbk2.sh <arm> <scenario>...   (dom0 of a test machine, as root, under /root/e2e/LOCK)
# scenarios: setup s1 s2 s3 s4 s5 s6 s7 teardown
set -u
ARM=$1; shift
D=/root/e2e/REV-1045-BEN-20261218
mkdir -p "$D"
LOG=$D/$ARM.log
exec > >(tee -a "$LOG") 2>&1
VG=qubes_dom0
TPL=fedora-44-xfce

ts() { date -u +%FT%T.%3NZ; }
say() { echo "[$(ts)] $*"; }
mark() { JM=$(date '+%F %T'); say "---- $*"; }
journal() {
    journalctl -u qubesd --since "$JM" --no-pager -o short-iso-precise 2>/dev/null |
        grep -v -e webcam -e qvm-appmenus -e 'qubes.UpdateAppMenusFor' |
        grep -E "in use|never retrieved|Cancelling domain startup|Traceback|Error|Start failed|$1" | tail -n 40
}
wait_journal() {
    for _ in $(seq $(( $2 * 10 ))); do
        journalctl -u qubesd --since "$JM" --no-pager -q 2>/dev/null | grep -q -- "$1" && return 0
        sleep 0.1
    done
    return 1
}
lvs_of() { lvs --noheadings -o lv_name "$VG" 2>/dev/null | tr -d ' ' | grep -c "^vm-$1-" ; }
in_xl() { xl list 2>/dev/null | awk 'NR>1{print $1}' | grep -cx "$1" ; }
in_qvm() { qvm-ls --raw-list 2>/dev/null | grep -cx "$1" ; }
untracked() {
    comm -23 <(xl list | awk 'NR>1{print $1}' | grep -v -e '^Domain-0$' -e '-dm$' | sort) \
        <(qvm-ls --raw-list | sort)
}
status_of() { say "$1: xl=$(in_xl "$1") qvm-ls=$(in_qvm "$1") lvs=$(lvs_of "$1") state=$(qvm-ls --raw-data --fields STATE "$1" 2>/dev/null)"; }
wait_gone() {
    for _ in $(seq 120); do
        [ "$(in_xl "$1")" = 0 ] && [ "$(in_qvm "$1")" = 0 ] && return 0
        sleep 1
    done
    return 1
}
wait_qubesd() {
    for _ in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done
    return 1
}
reap_untracked() {
    local n=$1
    if [ "$(in_xl "$n")" != 0 ] && [ "$(in_qvm "$n")" = 0 ]; then
        say "reap: destroying untracked domain $n"
        virsh -c xen:/// destroy "$n" >/dev/null 2>&1 || xl destroy "$n"
    fi
    if [ "$(in_qvm "$n")" = 0 ]; then
        for lv in $(lvs --noheadings -o lv_name "$VG" | tr -d ' ' | grep "^vm-$n-"); do
            say "reap: removing $VG/$lv"
            lvremove -f "$VG/$lv" >/dev/null
        done
        [ -d "/var/lib/qubes/appvms/$n" ] && rm -rf "/var/lib/qubes/appvms/$n"
        if virsh -c xen:/// dominfo "$n" >/dev/null 2>&1; then
            say "reap: undefining libvirt domain $n"
            virsh -c xen:/// undefine "$n" >/dev/null 2>&1
        fi
        for pid in $(pgrep -f "^/usr/sbin/qubesdb-daemon [0-9]+ $n\$") $(pgrep -f "qrexec-daemon .* -- [0-9]+ $n( |\$)"); do
            say "reap: stopping $(tr '\0' ' ' < /proc/$pid/cmdline)"
            kill "$pid" 2>/dev/null
        done
    fi
}
halt() { [ "$(in_xl "$1")" != 0 ] && { timeout 120 qvm-shutdown --wait "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null; }; true; }

setup() {
    mark setup
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-dvm
    qvm-prefs e2e-rbk-dvm template_for_dispvms True
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-dvmf
    qvm-prefs e2e-rbk-dvmf template_for_dispvms True
    qvm-prefs e2e-rbk-dvmf memory 40000
    qvm-prefs e2e-rbk-dvmf maxmem 40000
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-app
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-late
    qvm-prefs e2e-rbk-late qrexec_timeout 1
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-net
    qvm-prefs e2e-rbk-net provides_network True
    for c in e2e-rbk-c1 e2e-rbk-c2; do
        qvm-create -q --class AppVM --template "$TPL" --label red "$c"
        qvm-prefs "$c" netvm e2e-rbk-net
    done
    qvm-ls --raw-data --fields NAME,CLASS,STATE,NETVM | grep e2e-rbk
}

s1() {
    for i in listed starting activating listed2 starting2 activating2; do
        mark "S1.$i preload race: preload-dispvm-max 1, then '' when the preload is $i"
        qvm-features e2e-rbk-dvm preload-dispvm-max 1
        p=""
        for _ in $(seq 300); do
            p=$(qvm-features e2e-rbk-dvm preload-dispvm 2>/dev/null)
            [ -n "$p" ] && break
            sleep 0.1
        done
        case $i in
            starting*) wait_journal "vm.$p: Starting qube" 30 ;;
            activating*) wait_journal "vm.$p: Activating qube" 60 ;;
        esac
        say "S1.$i preload '$p' xl=$(in_xl "$p"), dropping the maximum"
        qvm-features e2e-rbk-dvm preload-dispvm-max ''
        sleep 20
        status_of "$p"
        say "S1.$i untracked domains: $(untracked | tr '\n' ' ')"
        journal "$p"
        reap_untracked "$p"
        qvm-features --unset e2e-rbk-dvm preload-dispvm-max 2>/dev/null
    done
}

s2() {
    mark "S2 domain destroyed outside qubesd while qvm-run --dispvm starts it"
    xl list | awk 'NR>1{print $1}' > "$D/s2.before"
    ( timeout 150 qvm-run -p --dispvm=e2e-rbk-dvm -- true; echo "S2 qvm-run rc=$?" ) > "$D/s2.$ARM.out" 2>&1 &
    bg=$!
    d=""
    for _ in $(seq 1200); do
        d=$(xl list | awk 'NR>1{print $1}' | grep '^disp' | grep -vxF -f "$D/s2.before" | head -n 1)
        [ -n "$d" ] && break
        sleep 0.05
    done
    wait_journal "vm.$d: Activating qube" 60
    say "S2 new domain '$d' activated, destroying it with xl"
    [ -n "$d" ] && xl destroy "$d"
    wait $bg
    say "S2 qvm-run output: $(tr '\n' ' ' < "$D/s2.$ARM.out")"
    status_of "$d"
    journal "$d"
    if grep -q "rc=124" "$D/s2.$ARM.out"; then
        say "S2 HANG: qvm-run did not return in 150 s; restarting qubesd to recover"
        systemctl restart qubesd; wait_qubesd
        status_of "$d"
        [ "$(in_qvm "$d")" != 0 ] && qvm-remove -f "$d"
    fi
    reap_untracked "$d"
}

s3() {
    for when in early late; do
        for action in kill shutdown; do
            mark "S3 $action during start ($when)"
            ( timeout 150 qvm-start e2e-rbk-app; echo "S3 qvm-start rc=$?" ) > "$D/s3.out" 2>&1 &
            bg=$!
            if [ "$when" = early ]; then
                wait_journal "vm.e2e-rbk-app: Starting qube" 30
            else
                wait_journal "vm.e2e-rbk-app: Activating qube" 60
            fi
            if [ "$action" = kill ]; then timeout 60 qvm-kill e2e-rbk-app; else timeout 60 qvm-shutdown e2e-rbk-app; fi
            say "S3 $action $when rc=$?"
            wait $bg
            say "S3 $action $when: $(tr '\n' ' ' < "$D/s3.out")"
            sleep 5
            status_of e2e-rbk-app
            journal e2e-rbk-app
            halt e2e-rbk-app
        done
    done
    mark "S3 kill of a halted qube"
    timeout 30 qvm-kill e2e-rbk-app; say "S3 kill halted rc=$?"
}

s4() {
    mark "S4 late start failure (qrexec_timeout 1)"
    timeout 150 qvm-start e2e-rbk-late; say "S4 qvm-start rc=$?"
    sleep 5
    status_of e2e-rbk-late
    journal e2e-rbk-late
    halt e2e-rbk-late
}

s5() {
    mark "S5 kill a client while its start also starts the net qube"
    ( timeout 200 qvm-start e2e-rbk-c1; echo "S5 qvm-start c1 rc=$?" ) > "$D/s5.out" 2>&1 &
    bg=$!
    wait_journal "vm.e2e-rbk-net: Activating qube" 60
    say "S5 net domain present: $(in_xl e2e-rbk-net), c1: $(in_xl e2e-rbk-c1)"
    timeout 60 qvm-kill e2e-rbk-c1; say "S5 qvm-kill c1 rc=$?"
    wait $bg
    say "S5 $(tr '\n' ' ' < "$D/s5.out")"
    sleep 10
    for q in e2e-rbk-net e2e-rbk-c1; do status_of "$q"; done
    timeout 90 qvm-run -p e2e-rbk-net -- true; say "S5 qrexec to net rc=$?"
    timeout 200 qvm-start e2e-rbk-c2; say "S5 qvm-start c2 rc=$?"
    timeout 90 qvm-run -p e2e-rbk-c2 -- true; say "S5 qrexec to c2 rc=$?"
    for q in e2e-rbk-net e2e-rbk-c1 e2e-rbk-c2; do status_of "$q"; done
    journal e2e-rbk-net
    for q in e2e-rbk-c2 e2e-rbk-c1 e2e-rbk-net; do halt "$q"; done
}

s6() {
    mark "S6a plain disposable"
    timeout 150 qvm-run -p --dispvm=e2e-rbk-dvm -- echo s6-ok; say "S6a rc=$?"
    say "S6a untracked: $(untracked | tr '\n' ' ') disposables left: $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep -c '|e2e-rbk-dvm$')"
    mark "S6b named disposable"
    qvm-create -q --class DispVM --template e2e-rbk-dvm --label red e2e-rbk-named
    timeout 150 qvm-start e2e-rbk-named; say "S6b start rc=$?"
    timeout 150 qvm-shutdown --wait e2e-rbk-named; say "S6b shutdown rc=$?"
    status_of e2e-rbk-named
    qvm-remove -f e2e-rbk-named
    mark "S6c disposable whose start fails (memory 40000)"
    timeout 150 qvm-run -p --dispvm=e2e-rbk-dvmf -- true; say "S6c rc=$?"
    say "S6c disposables of e2e-rbk-dvmf left: $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep -c '|e2e-rbk-dvmf$')"
    journal "e2e-rbk-dvmf|disp"
    mark "S6d preload, use, refill, drop"
    qvm-features e2e-rbk-dvm preload-dispvm-max 1
    p=""
    for _ in $(seq 180); do
        p=$(qvm-features e2e-rbk-dvm preload-dispvm 2>/dev/null)
        [ -n "$p" ] && [ "$(qvm-features "$p" preload-dispvm-completed 2>/dev/null)" = 1 ] && break
        sleep 1
    done
    say "S6d preloaded and completed: '$p'"
    out=$(timeout 150 qvm-run -p --dispvm=e2e-rbk-dvm -- qubesdb-read /name); say "S6d qvm-run got '$out' rc=$?"
    for _ in $(seq 180); do
        q=$(qvm-features e2e-rbk-dvm preload-dispvm 2>/dev/null)
        [ -n "$q" ] && [ "$q" != "$p" ] && [ "$(qvm-features "$q" preload-dispvm-completed 2>/dev/null)" = 1 ] && break
        sleep 1
    done
    say "S6d refilled with '$q'"
    qvm-features e2e-rbk-dvm preload-dispvm-max ''
    wait_gone "$q" && say "S6d $q removed after max ''"
    status_of "$q"
    qvm-features --unset e2e-rbk-dvm preload-dispvm-max 2>/dev/null
    mark "S6e plain AppVM start and shutdown"
    timeout 150 qvm-start e2e-rbk-app; say "S6e start rc=$?"
    timeout 150 qvm-shutdown --wait e2e-rbk-app; say "S6e shutdown rc=$?"
    status_of e2e-rbk-app
}

s7() {
    mark "S7 integration tests: ${ITESTS}"
    systemctl stop qubesd
    mkdir -p "$D/itest-$ARM"
    (cd "$D/itest-$ARM" && timeout 7200 python3 -m qubes.tests.run -v ${ITESTS}) > "$D/s7.$ARM.log" 2>&1
    say "S7 rc=$?"
    grep -E "^(Ran|OK|FAILED)|^(ERROR|FAIL):| \.\.\. (ok|FAIL|ERROR|skipped)" "$D/s7.$ARM.log" | tail -n 60
    systemctl start qubesd
    wait_qubesd && say "qubesd back"
    say "untracked after S7: $(untracked | tr '\n' ' ')"
    qvm-ls --raw-list | grep '^test-inst-' && say "WARNING: test-inst qubes left"
}

teardown() {
    mark teardown
    for q in e2e-rbk-c1 e2e-rbk-c2 e2e-rbk-net e2e-rbk-late e2e-rbk-app e2e-rbk-dvmf e2e-rbk-dvm; do
        halt "$q"
    done
    for d in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep -E '\|e2e-rbk-dvmf?$' | cut -d'|' -f1); do
        qvm-remove -f "$d"
    done
    for q in e2e-rbk-c1 e2e-rbk-c2 e2e-rbk-net e2e-rbk-late e2e-rbk-app e2e-rbk-dvmf e2e-rbk-dvm; do
        [ "$(in_qvm "$q")" != 0 ] && qvm-remove -f "$q"
    done
    say "left: $(qvm-ls --raw-list | grep -c e2e-rbk) e2e-rbk qubes; untracked: $(untracked | tr '\n' ' ')"
}

setup8() {
    mark setup8
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-net8
    qvm-prefs e2e-rbk-net8 provides_network True
    qvm-create -q --class AppVM --template "$TPL" --label red e2e-rbk-dvm8
    qvm-prefs e2e-rbk-dvm8 template_for_dispvms True
    qvm-prefs e2e-rbk-dvm8 netvm e2e-rbk-net8
    qvm-ls --raw-data --fields NAME,CLASS,STATE,NETVM | grep -E 'e2e-rbk-(net8|dvm8)'
}

s8() {
    for i in 1 2; do
        halt e2e-rbk-net8
        mark "S8.$i preload-dispvm-max 1, then '' while the preload waits for its halted net qube to start"
        qvm-features e2e-rbk-dvm8 preload-dispvm-max 1
        wait_journal "vm.e2e-rbk-net8: Starting qube" 60
        p=$(qvm-features e2e-rbk-dvm8 preload-dispvm 2>/dev/null)
        if [ -z "$p" ]; then
            say "S8.$i no preload listed when the net qube started; skipped"
            qvm-features --unset e2e-rbk-dvm8 preload-dispvm-max 2>/dev/null
            continue
        fi
        say "S8.$i net qube starting, preload '$p' xl=$(in_xl "$p") qvm-ls=$(in_qvm "$p"), dropping the maximum"
        qvm-features e2e-rbk-dvm8 preload-dispvm-max ''
        if wait_journal "vm.$p: Activating qube" 120; then
            say "S8.$i $p reached 'Activating qube'"
        else
            say "S8.$i $p did not reach 'Activating qube' within 120 s"
        fi
        gone=no
        for _ in $(seq 60); do
            if [ "$(in_xl "$p")" = 0 ] && [ "$(in_qvm "$p")" = 0 ]; then gone=yes; break; fi
            sleep 1
        done
        say "S8.$i $p gone from xl list and qvm-ls within 60 s: $gone"
        status_of "$p"
        say "S8.$i untracked domains: $(untracked | tr '\n' ' ')"
        say "S8.$i volumes left: $(lvs --noheadings -o lv_name "$VG" 2>/dev/null | tr -d ' ' | grep "^vm-$p-" | tr '\n' ' ')"
        say "S8.$i libvirt definition left: $(virsh -c xen:/// dominfo "$p" >/dev/null 2>&1 && echo yes || echo no)"
        journal "$p|Removing excess"
        reap_untracked "$p"
        qvm-features --unset e2e-rbk-dvm8 preload-dispvm-max 2>/dev/null
    done
    halt e2e-rbk-net8
}

teardown8() {
    mark teardown8
    qvm-features --unset e2e-rbk-dvm8 preload-dispvm-max 2>/dev/null
    for d in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep -E '\|e2e-rbk-dvm8$' | cut -d'|' -f1); do
        halt "$d"; qvm-remove -f "$d"
    done
    for q in e2e-rbk-dvm8 e2e-rbk-net8; do
        halt "$q"; [ "$(in_qvm "$q")" != 0 ] && qvm-remove -f "$q"
    done
    say "left: $(qvm-ls --raw-list | grep -c e2e-rbk) e2e-rbk qubes; untracked: $(untracked | tr '\n' ' ')"
    say "libvirt definitions without a qube: $(comm -23 <(virsh -c xen:/// list --all --name | grep -v '^$' | sort) <(qvm-ls --raw-list | sort) | tr '\n' ' ')"
}

lv_names() { lvs --noheadings -o lv_name "$VG" 2>/dev/null | tr -d ' ' | grep "^vm-$1-" | sed "s/^vm-$1-//" | sort | tr '\n' ' '; }

s10() {
    for action in kill shutdown; do
        mark "S10 $action during an early start, then the volumes after it and after the next start and shutdown"
        ( timeout 150 qvm-start e2e-rbk-app; echo "S10 qvm-start rc=$?" ) > "$D/s10.out" 2>&1 &
        bg=$!
        wait_journal "vm.e2e-rbk-app: Starting qube" 30
        if [ "$action" = kill ]; then timeout 60 qvm-kill e2e-rbk-app; else timeout 60 qvm-shutdown e2e-rbk-app; fi
        say "S10 $action rc=$?"
        wait $bg
        say "S10 $action: $(tr '\n' ' ' < "$D/s10.out")"
        sleep 5
        say "S10 $action after it: state=$(qvm-ls --raw-data --fields STATE e2e-rbk-app) volumes: $(lv_names e2e-rbk-app)"
        halt e2e-rbk-app
        say "S10 $action halted: state=$(qvm-ls --raw-data --fields STATE e2e-rbk-app) volumes: $(lv_names e2e-rbk-app)"
        timeout 150 qvm-start e2e-rbk-app; say "S10 $action next start rc=$?"
        say "S10 $action running: volumes: $(lv_names e2e-rbk-app)"
        timeout 150 qvm-shutdown --wait e2e-rbk-app; say "S10 $action next shutdown rc=$?"
        say "S10 $action after the next start and shutdown: state=$(qvm-ls --raw-data --fields STATE e2e-rbk-app) volumes: $(lv_names e2e-rbk-app)"
        journal e2e-rbk-app
    done
}

s9() {
    mark "S9 two clients of a halted net qube start; the first is killed while the net qube starts"
    for q in e2e-rbk-c2 e2e-rbk-c1 e2e-rbk-net; do halt "$q"; done
    ( timeout 200 qvm-start e2e-rbk-c1; echo "c1 rc=$?" ) > "$D/s9.c1.out" 2>&1 &
    b1=$!
    wait_journal "vm.e2e-rbk-net: Starting qube" 60
    ( timeout 200 qvm-start e2e-rbk-c2; echo "c2 rc=$?" ) > "$D/s9.c2.out" 2>&1 &
    b2=$!
    wait_journal "vm.e2e-rbk-c2: Starting qube" 30
    wait_journal "vm.e2e-rbk-net: Activating qube" 60
    say "S9 net domain present: $(in_xl e2e-rbk-net), c2 domain present: $(in_xl e2e-rbk-c2), killing c1"
    timeout 60 qvm-kill e2e-rbk-c1; say "S9 qvm-kill c1 rc=$?"
    wait $b1; wait $b2
    say "S9 qvm-start $(tr '\n' ' ' < "$D/s9.c1.out")$(tr '\n' ' ' < "$D/s9.c2.out")"
    sleep 10
    for q in e2e-rbk-net e2e-rbk-c1 e2e-rbk-c2; do status_of "$q"; done
    timeout 90 qvm-run --no-autostart -p e2e-rbk-net -- true; say "S9 qrexec to net rc=$?"
    timeout 90 qvm-run --no-autostart -p e2e-rbk-c2 -- true; say "S9 qrexec to c2 rc=$?"
    journal "e2e-rbk-net|e2e-rbk-c1|e2e-rbk-c2"
    for q in e2e-rbk-c2 e2e-rbk-c1 e2e-rbk-net; do halt "$q"; done
}

say "ARM $ARM boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) $(rpm -q qubes-core-dom0) xen $(rpm -q --qf '%{VERSION}-%{RELEASE}' xen-hypervisor) kernel $(uname -r)"
for s in "$@"; do "$s"; done
say "ARM $ARM done"