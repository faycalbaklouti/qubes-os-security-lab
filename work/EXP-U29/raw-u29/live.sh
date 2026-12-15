#!/bin/bash
# EXP-U29 live checks, run in lab u29 dom0 (Qubes OS 4.3.2 nested lab, KSM on at L0).
# FE = throwaway AppVM (frontend), NET = throwaway net qube (backend + xl devd).
# Every hostile write is done by the qube itself as root (qvm-run -u root), never by dom0.
set -u
OUT=/root/completion-20261212/EXP-U29/live; mkdir -p $OUT
FE=e2e-u29-app; NET=e2e-u29-net
T="$1"; LOG=$OUT/$T.log
exec > >(tee -a $LOG) 2>&1
ts() { date -u +%FT%T.%3NZ; }
echo "=== test $T start $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
vm() { local v=$1; shift; echo "[$(ts)] $v# $*"; timeout 180 qvm-run -q -u root --pass-io "$v" "$*"; echo "[$(ts)] rc=$?"; }
d0() { echo "[$(ts)] dom0# $*"; timeout 300 bash -c "$*"; echo "[$(ts)] rc=$?"; }
xid() { xl domid "$1" 2>/dev/null; }
obs() {
  echo "----- observe: $1 @ $(ts)"
  echo "virtxend pid: $(pgrep -x virtxend | tr '\n' ' ')  (baseline $VPID0)"
  local fe=$(xid $FE) net=$(xid $NET)
  echo "domids FE=$fe NET=$net"
  qvm-ls --raw-data --fields NAME,STATE,NETVM | grep -E "^($FE|$NET)\|"
  [ -n "$fe" ] && { echo "# xl network-list $FE"; timeout 30 xl network-list $FE 2>&1; echo "# virsh domiflist"; timeout 30 virsh -c xen:/// domiflist $FE 2>&1 | sed '/^$/d'; }
  [ -n "$fe" ] && { echo "# FE frontend vif dirs"; xenstore-ls -fp /local/domain/$fe/device/vif 2>&1 | cut -c1-200 | head -40; }
  [ -n "$fe" ] && { echo "# /libxl FE vif"; xenstore-ls -fp /libxl/$fe/device/vif 2>&1 | cut -c1-200 | head -20; }
  [ -n "$net" ] && { echo "# NET backend/vif"; xenstore-ls -fp /local/domain/$net/backend/vif 2>&1 | cut -c1-200 | head -60; }
  echo "# virtxend journal since mark"; journalctl -u virtxend --since "$MARK" --no-pager -o short-precise 2>/dev/null | tail -15 | cut -c1-300
  echo "# libxl-driver.log tail"; tail -n 8 /var/log/libvirt/libxl/libxl-driver.log 2>/dev/null | cut -c1-300
  MARK=$(date '+%Y-%m-%d %H:%M:%S')
}
VPID0=$(pgrep -x virtxend | tr '\n' ' ')
MARK=$(date '+%Y-%m-%d %H:%M:%S')
FEID=$(xid $FE); NETID=$(xid $NET)
echo "start: FE=$FE($FEID) NET=$NET($NETID) virtxend=$VPID0"
case "$T" in
t0-baseline)
  obs before
  d0 "qvm-prefs $FE netvm $NET"; obs after-attach
  d0 "qvm-prefs $FE netvm ''"; obs after-detach
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  vm $FE "ip -br addr; ping -c1 -W2 \$(ip route | awk '/default/ {print \$3}') | tail -2"
  ;;
t1-fe-oversized)
  obs before
  vm $FE "big=\$(head -c 2000 /dev/zero | tr '\\0' A); D=/local/domain/\$(xenstore-read domid)/device/vif/0; for n in event-channel-tx event-channel-rx tx-ring-ref rx-ring-ref handle mac backend-id; do xenstore-write \$D/\$n \$big; done; xenstore-write \$D/state 99999999999999999999999; xenstore-write \$D/trusted -1; xenstore-write \$D/u29-extra-\$RANDOM \$big; xenstore-ls \$D | cut -c1-80"
  obs after-fe-garbage
  d0 "qvm-prefs $FE netvm ''"; obs after-detach
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t2-fe-rm-frontend)
  obs before
  vm $FE "D=/local/domain/\$(xenstore-read domid)/device/vif/0; xenstore-rm \$D; xenstore-ls /local/domain/\$(xenstore-read domid)/device 2>&1 | head"
  obs after-fe-rm
  d0 "qvm-prefs $FE netvm ''"; obs after-detach
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t3-fe-backend-pointer)
  FW=$(xid sys-firewall)
  obs before
  echo "# sys-firewall backends before"; xenstore-ls -f /local/domain/$FW/backend/vif 2>/dev/null | grep -c . 
  vm $FE "D=/local/domain/\$(xenstore-read domid)/device/vif/0; xenstore-write \$D/backend /local/domain/$FW/backend/vif/$NETID/0; xenstore-write \$D/backend-id $FW; xenstore-read \$D/backend"
  obs after-fe-pointer
  d0 "qvm-prefs $FE netvm ''"; obs after-detach
  echo "# sys-firewall backend/vif after (must be unchanged)"; xenstore-ls -f /local/domain/$FW/backend/vif 2>/dev/null | grep -c .
  xenstore-ls -fp /local/domain/$FW/backend/vif/$NETID 2>&1 | head -5
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t5a-net-stall-state)
  obs before
  vm $NET "export B=/local/domain/\$(xenstore-read domid)/backend/vif/$FEID/0; nohup sh -c 'for i in \$(seq 1 400); do xenstore-write \$B/state 4 2>/dev/null; sleep 0.1; done' >/dev/null 2>&1 & echo stalling \$B"
  s=$(date +%s.%N); d0 "qvm-prefs $FE netvm ''"; e=$(date +%s.%N); echo "detach took $(echo "$e - $s" | bc) s"
  obs after-detach-under-stall
  sleep 45
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t5b-net-rm-backend)
  obs before
  vm $NET "B=/local/domain/\$(xenstore-read domid)/backend/vif/$FEID/0; xenstore-rm \$B; xenstore-ls /local/domain/\$(xenstore-read domid)/backend 2>&1 | head"
  obs after-net-rm
  s=$(date +%s.%N); d0 "qvm-prefs $FE netvm ''"; e=$(date +%s.%N); echo "detach took $(echo "$e - $s" | bc) s"
  obs after-detach
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t5c-net-garbage)
  FW=$(xid sys-firewall)
  obs before
  vm $NET "big=\$(head -c 2000 /dev/zero | tr '\\0' B); B=/local/domain/\$(xenstore-read domid)/backend/vif/$FEID/0; xenstore-write \$B/frontend /local/domain/$FW/device/vif/0; xenstore-write \$B/frontend-id $FW; xenstore-write \$B/hotplug-status \$big; xenstore-write \$B/type \$big; xenstore-write \$B/online \$big; xenstore-write \$B/u29-\$RANDOM \$big; xenstore-ls \$B | cut -c1-80"
  obs after-net-garbage
  s=$(date +%s.%N); d0 "qvm-prefs $FE netvm ''"; e=$(date +%s.%N); echo "detach took $(echo "$e - $s" | bc) s"
  obs after-detach
  echo "# sys-firewall own frontend vif/0 must be intact"; xenstore-ls -fp /local/domain/$FW/device/vif/0 2>&1 | head -6 | cut -c1-160
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t6-fe-flap-devd)
  obs before
  vm $NET "pgrep -a xl; journalctl -b --no-pager | grep -c 'vif-route-qubes' ; journalctl -b --no-pager -o short-precise | grep -i -E 'libxl|devd|vif-route' | tail -5"
  vm $FE "D=/local/domain/\$(xenstore-read domid)/device/vif/0; for i in \$(seq 1 60); do for s in 5 6 1 3 4; do xenstore-write \$D/state \$s; done; done; xenstore-read \$D/state"
  sleep 5
  vm $NET "pgrep -a xl; journalctl -b --no-pager | grep -c 'vif-route-qubes'; journalctl -b --no-pager -o short-precise | grep -i -E 'libxl|devd|vif-route|netback' | tail -12 | cut -c1-220"
  obs after-flap
  d0 "qvm-prefs $FE netvm ''"; obs after-detach
  vm $NET "pgrep -a xl; xenstore-ls /local/domain/\$(xenstore-read domid)/backend 2>&1 | head -3"
  d0 "qvm-prefs $FE netvm $NET"; obs after-reattach
  ;;
t8-shutdown-under-stall)
  obs before
  vm $NET "export B=/local/domain/\$(xenstore-read domid)/backend/vif/$FEID/0; nohup sh -c 'for i in \$(seq 1 600); do xenstore-write \$B/state 4 2>/dev/null; sleep 0.1; done' >/dev/null 2>&1 & echo stalling \$B"
  s=$(date +%s.%N); d0 "qvm-shutdown --wait --timeout 240 $FE"; e=$(date +%s.%N); echo "shutdown took $(echo "$e - $s" | bc) s"
  obs after-shutdown
  echo "# leftovers for old FE id $FEID"; xenstore-ls -f /libxl/$FEID 2>&1 | head -5; xenstore-ls -f /local/domain/$NETID/backend/vif/$FEID 2>&1 | head -5
  ;;
*) echo "unknown test $T";;
esac
echo "=== test $T end $(ts)"
