#!/bin/bash
# issue-run.sh: the issue's steps on the stock qubes-manager, qube running behind a throwaway netvm
set -u
export V=work-test FW_HOST=192.0.2.10
N=test-netvm
D=/root/e2e/K3; K=$D/k3.sh
L=$D/issue2.log
say() { echo "$(date -u +%T) $*" | tee -a $L; }
run() { echo "\$ $*" | tee -a $L; "$@" 2>&1 | tee -a $L; }
netfw() {
    say "in $N (as root): nft list table ip qubes-firewall   # $1"
    qvm-run -q -p --no-gui -u root $N 'nft list table ip qubes-firewall' 2>&1 | tee -a $L
}
say "== versions"
run rpm -q qubes-manager python3-qubesadmin qubes-core-dom0 qubes-core-admin-client
run rpm -V qubes-manager; say "rpm -V rc=$? (empty output = files match the package)"
say "== setup: throwaway netvm $N and qube $V"
qvm-check -q $N 2>/dev/null || qvm-create -q --class AppVM --label orange --prop provides_network=True --prop memory=600 --prop maxmem=1000 $N
qvm-service $N qubes-firewall on
qvm-check -q $V 2>/dev/null || qvm-create -q --class AppVM --label red --prop netvm=$N --prop memory=600 --prop maxmem=1000 $V
$K reset >/dev/null
run qvm-start $N
run qvm-start $V
run qvm-prefs $V netvm
run qvm-prefs $V ip
sleep 5
$K rec-start
sleep 2
$K fullshot s0-desktop-before
say "== step 1: firewall limited"
run qvm-firewall $V list
netfw "before"
say "== step 2: open Qube Settings, tick 'Allow full access for', 1 min, Apply"
$K open
$K click 29 558 "tick 'Allow full access for'"
$K click 189 559 "click into the minutes box"
$K key ctrl+a
$K key 1
$K fullshot s1-ticked-1-minute-before-apply
$K click 780 641 "Apply"
sleep 3
run date -u +%T
run qvm-firewall $V list
netfw "after Apply"
$K fullshot s2-after-apply
say "== step 3: wait 75 s with the window open"
sleep 72
run date -u +%T
run qvm-firewall $V list
netfw "75 s after Apply"
$K fullshot s3-window-open-75s-after-apply
say "== step 4: click OK"
$K click 613 641 "OK"
sleep 2
$K fullshot s4-right-after-ok
sleep 2
$K state
run date -u +%T
run qvm-firewall $V list
run qvm-firewall --raw $V list
netfw "after OK"
say "== reopen Qube Settings"
$K open
sleep 1
$K fullshot s5-reopened
$K click 699 641 "Cancel"
sleep 2
$K rec-stop
say "== done"
