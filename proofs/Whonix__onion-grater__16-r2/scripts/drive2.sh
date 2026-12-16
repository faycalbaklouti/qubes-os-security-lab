#!/bin/bash
# Driver on the KVM host: real Whonix 18 KVM gateway (gw, 10.152.152.10) and two real
# Whonix 18 KVM workstations (wsa 10.152.152.11 = qube A, wsb 10.152.152.12 = qube B).
# Usage: drive.sh <logdir> all | test <tag> <variant> <profile> [complain] | watch <tag> <variant> | browse <tag>
K=$(cd "$(dirname "$0")" && pwd)
D=$1; shift; mkdir -p "$D"; cd "$D"
H=10.152.152.10
DDG=duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad
NX=am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid
TPO=2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid
log(){ echo "[$(date -u +%FT%TZ)] $*"; }
vm(){ # vm <name> <timeout> <command string>
  printf '%s\n' "$3" | python3 "$K/vmrun.py" "$1" "$2" -
}
asuser(){ vm "$1" "$2" "runuser -u user -- bash -c '$3'"; }
waitfile(){ for i in $(seq $(( $3 / 2 ))); do vm "$1" 20 "test -f $2" >/dev/null && return 0; sleep 2; done; return 1; }

test1(){
  tag=$1; v=$2; p=$3; mode=${4:-normal}; f=/home/user/A-$tag.json
  log "=== $tag: variant=$v profile=40_$p mode=$mode"
  since=$(vm gw 20 "date '+%F %T'")
  vm gw 120 "bash /root/d4/gw2.sh install $v $p $mode"
  vm wsa 20 "rm -f $f $f.stop"
  log "A (10.152.152.11): subscribe to HS_DESC"
  asuser wsa 30 "setsid nohup python3 /usr/local/bin/og_client.py listen $H 1200 $f > $f.out 2>&1 < /dev/null &"
  sleep 8
  log "B (10.152.152.12): run the client"
  if [ "$p" = bisq ]; then
    asuser wsb 900 "python3 /usr/local/bin/og_client.py bisq $H /home/user/B-$tag.json $DDG $NX" 2>&1 | tee $tag.B.out
  else
    asuser wsb 600 "python3 /usr/local/bin/og_client.py share $H /home/user/B-$tag.json" 2>&1 | tee $tag.B.out
  fi
  sleep 5
  vm wsa 20 "touch $f.stop"; waitfile wsa $f 60
  vm wsa 30 "cat $f.out" | tee $tag.A.out
  vm wsa 30 "cat $f" > $tag.A.json
  vm wsb 30 "cat /home/user/B-$tag.json" > $tag.B.json
  vm gw 60 "journalctl -u onion-grater --no-pager --since '$since'" > $tag.onion-grater.journal
}

watchtest(){
  # Known limit: A looks up X once, sends SIGNAL NEWNYM, and later sees B's visit of X.
  tag=$1; v=$2; f=/home/user/A-$tag.json
  log "=== $tag: variant=$v profile=40_bisq merged with 30_whonix-default, HSFETCH + SIGNAL NEWNYM check"
  since=$(vm gw 20 "date '+%F %T'")
  vm gw 120 "bash /root/d4/gw2.sh install $v bisq"
  vm wsa 20 "rm -f $f $f.sub $f.go $f.ready $f.stop"
  asuser wsa 30 "setsid nohup python3 /usr/local/bin/og_client.py watch $H $f $DDG > $f.out 2>&1 < /dev/null &"
  waitfile wsa $f.sub 120 || log "A did not subscribe"
  log "control: B visits an onion that A never looked up ($TPO)"
  asuser wsb 200 "date -u +%T; curl -sS -m 150 -o /dev/null -w \"tpo onion HTTP %{http_code} in %{time_total}s\n\" http://$TPO.onion/" 2>&1 | tee $tag.B.out
  sleep 15
  log "A: HSFETCH $DDG, then SIGNAL NEWNYM"
  vm wsa 20 "touch $f.go"
  waitfile wsa $f.ready 300 || log "A not ready"
  log "B visits the onion A looked up before ($DDG)"
  asuser wsb 200 "date -u +%T; curl -sS -m 150 -o /dev/null -w \"ddg onion HTTP %{http_code} in %{time_total}s\n\" https://$DDG.onion/" 2>&1 | tee -a $tag.B.out
  sleep 20
  vm wsa 20 "touch $f.stop"; waitfile wsa $f 60
  vm wsa 30 "cat $f.out" | tee $tag.A.out
  vm wsa 30 "cat $f" > $tag.A.json
  vm gw 60 "journalctl -u onion-grater --no-pager --since '$since'" > $tag.onion-grater.journal
}

defaultstest(){
  # The default profile alone: the commands every workstation uses keep working; HS_DESC stays filtered.
  tag=$1; v=$2; f=/home/user/A-$tag.json
  log "=== $tag: variant=$v default profile only"
  vm gw 120 "bash /root/d4/gw2.sh install $v none"
  asuser wsa 120 "python3 /usr/local/bin/og_client.py defaults $H $f" 2>&1 | tee $tag.A.out
  vm wsa 30 "cat $f" > $tag.A.json
}

browse(){
  tag=$1
  log "=== $tag: normal browsing from both workstations through the gateway"
  for w in wsa wsb; do
    echo "--- $w"
    asuser $w 300 "curl -sS -m 120 https://check.torproject.org/api/ip; echo; curl -sS -m 120 -o /dev/null -w \"www.torproject.org HTTP %{http_code}\n\" https://www.torproject.org/" 2>&1
  done | tee $tag.browse.out
}

versions(){
  log "versions"
  echo "--- host"; uname -r; qemu-system-x86_64 --version | head -1; cat /sys/kernel/mm/ksm/run
  for v in gw wsa wsb; do echo "--- $v"; vm $v 60 "cat /etc/whonix_version; uname -r; dpkg -l onion-grater tor python3-stem 2>/dev/null | grep ^ii; ip -4 -br addr | grep -v lo"; done
  echo "--- gw onion-grater as shipped"; vm gw 60 "bash /root/d4/gw2.sh info"
}

case "$1" in
test) shift; test1 "$@" ;;
watch) watchtest "$2" "$3" ;;
defaults) defaultstest "$2" "$3" ;;
browse) browse "$2" ;;
versions) versions ;;
extra)
  for i in 1 2 3; do test1 fix-bisq-debug$i fix bisq debug; done
  test1 fix-share-debug1 fix onionshare debug
  log "EXTRA DONE" ;;
all)
  versions 2>&1 | tee versions.out
  test1 shipped-bisq shipped bisq
  test1 stock-bisq stock bisq
  test1 fix-bisq fix bisq
  test1 reverted-bisq reverted bisq
  test1 stock-share stock onionshare
  test1 fix-share fix onionshare
  test1 reverted-share reverted onionshare
  watchtest stock-newnym stock
  watchtest fix-newnym fix
  test1 fix-bisq-complain fix bisq complain
  defaultstest stock-defaults stock
  defaultstest fix-defaults fix
  browse stock-browse
  vm gw 120 "bash /root/d4/gw2.sh install fix bisq"
  browse fix-browse
  log "ALL DONE" ;;
esac
