#!/bin/bash
# Lane D4 driver, runs as root in the nested-lab dom0 (via systemd-run, logs in $D).
# Usage: run-d4.sh setup | test <tag> <variant> <profile> [complain] | browse <tag> | all
D=/root/e2e/d4qw
GW=e2e-d4qw-gw; A=e2e-d4qw-wsa; B=e2e-d4qw-wsb
DDG=duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad
NX=am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid
cd $D
log(){ echo "[$(date -u +%FT%TZ)] $*"; }
gw(){ qvm-run -p --no-gui -u root $GW "bash /root/d4/gw.sh $*"; }

start_vm(){
  for i in 1 2 3; do
    [ "$(qvm-ls --raw-data --fields STATE $1)" = Running ] && return 0
    timeout 60 qvm-run -q --no-gui -u root $1 true 2>/dev/null && { log "$1 already up (qrexec ok)"; return 0; }
    log "qvm-start $1 (try $i)"; timeout 600 qvm-start $1 && return 0; sleep 20
  done; return 1
}

setup(){
  log "versions dom0"; rpm -q qubes-core-dom0 xen; uname -r; xl info | grep -E 'xen_version'
  echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
  rpm -q qubes-template-whonix-gateway-18 qubes-template-whonix-workstation-18 qubes-core-dom0-linux qubes-core-qrexec-dom0
  qvm-check -q $GW 2>/dev/null || { qvm-create --class AppVM --template whonix-gateway-18 --label red --prop provides_network=True --prop netvm= --prop memory=1000 --prop maxmem=2000 --prop qrexec_timeout=300 $GW && qvm-tags $GW add anon-gateway && qvm-features $GW servicevm 1; }
  for w in $A $B; do qvm-check -q $w 2>/dev/null || { qvm-create --class AppVM --template whonix-workstation-18 --label red --prop netvm=$GW --prop memory=800 --prop maxmem=2000 --prop qrexec_timeout=300 $w && qvm-tags $w add anon-vm; }; done
  qvm-ls --raw-data --fields NAME,STATE whonix-gateway-18 whonix-workstation-18
  start_vm $GW || { log "gateway start failed"; exit 1; }
  for i in $(seq 60); do qvm-run -q -p --no-gui -u root $GW true 2>/dev/null && break; sleep 5; done
  qvm-run -p --no-gui -u root $GW 'mkdir -p /root/d4 && tar -xz -C /root/d4' < $D/bundle.tgz
  log "gateway info"; gw info
  log "Tor uplink (no sys-net on this host): Socks5Proxy via qrexec to dom0"
  qvm-run -p --no-gui -u root $GW 'cat > /root/d4/gw-uplink.sh && bash /root/d4/gw-uplink.sh' < $D/gw-uplink.sh
  log "waiting for Tor bootstrap"; gw wait-tor || exit 1
  for w in $A $B; do
    start_vm $w || { log "$w start failed"; exit 1; }
    for i in $(seq 60); do qvm-run -q -p --no-gui $w true 2>/dev/null && break; sleep 5; done
    qvm-run -p --no-gui -u root $w 'mkdir -p /root/d4 && tar -xz -C /root/d4 && cp /root/d4/og_client.py /home/user/ && chown user /home/user/og_client.py; python3 -c "import stem" 2>/dev/null && echo "stem already installed" || { ls /root/d4/python3-stem_*.deb >/dev/null 2>&1 && dpkg -i /root/d4/python3-stem_*.deb >/dev/null || timeout 900 apt-get install -y python3-stem 2>&1 | tail -2; }; dpkg -l python3-stem tor 2>/dev/null | grep "^ii"; ip -4 -o addr show | grep -v " lo "; ip route' < $D/bundle.tgz
  done
  vg=$(qvm-prefs $A visible_gateway); gip=$(qvm-prefs $GW ip)
  for h in $vg $gip; do
    if qvm-run -q -p --no-gui $A "timeout 10 bash -c '</dev/tcp/$h/9051'"; then echo $h > $D/ctlhost; break; fi
  done
  log "control port host seen from workstations: $(cat $D/ctlhost 2>/dev/null) (visible_gateway=$vg gw ip=$gip)"
  log "workstation IPs: A=$(qvm-prefs $A ip) B=$(qvm-prefs $B ip)"
}

test1(){
  tag=$1; v=$2; p=$3; mode=${4:-normal}; H=$(cat $D/ctlhost)
  log "=== $tag: variant=$v profile=40_$p mode=$mode"
  since=$(date '+%F %T')
  gw install $v $p $mode
  qvm-run -q -p --no-gui $A "rm -f /home/user/A-$tag.json /home/user/A-$tag.json.stop"
  qvm-run -p --no-gui $A "python3 /home/user/og_client.py listen $H 900 /home/user/A-$tag.json" > $D/$tag.A.out 2>&1 &
  apid=$!
  sleep 8
  if [ $p = bisq ]; then
    timeout 900 qvm-run -p --no-gui $B "python3 /home/user/og_client.py bisq $H /home/user/B-$tag.json $DDG $NX" > $D/$tag.B.out 2>&1
  else
    timeout 600 qvm-run -p --no-gui $B "python3 /home/user/og_client.py share $H /home/user/B-$tag.json" > $D/$tag.B.out 2>&1
  fi
  sleep 5
  qvm-run -q -p --no-gui $A "touch /home/user/A-$tag.json.stop"
  wait $apid
  qvm-run -p --no-gui $A "cat /home/user/A-$tag.json" > $D/$tag.A.json
  qvm-run -p --no-gui $B "cat /home/user/B-$tag.json" > $D/$tag.B.json
  qvm-run -p --no-gui -u root $GW "journalctl -u onion-grater --no-pager --since '$since'" > $D/$tag.onion-grater.journal
  cat $D/$tag.A.out $D/$tag.B.out
}

waitfile(){ # waitfile <qube> <path> <seconds>
  for i in $(seq $(( $3 / 3 ))); do qvm-run -q --no-gui $1 "test -f $2" && return 0; sleep 3; done; return 1
}

watchtest(){
  # Known limit: A looks up X once, sends SIGNAL NEWNYM, and later sees B's visit of X.
  tag=$1; v=$2; H=$(cat $D/ctlhost); f=/home/user/A-$tag.json
  TPO=2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid
  log "=== $tag: variant=$v profile=40_bisq (merged with the default profile), NEWNYM check"
  since=$(date '+%F %T')
  gw install $v bisq
  qvm-run -q -p --no-gui $A "rm -f $f $f.sub $f.go $f.ready $f.stop"
  qvm-run -p --no-gui $A "python3 /home/user/og_client.py watch $H $f $DDG" > $D/$tag.A.out 2>&1 &
  apid=$!
  waitfile $A $f.sub 120 || log "A did not subscribe"
  log "control: B visits an onion that A never looked up"
  qvm-run -p --no-gui $B "date -u +%T; curl -sS -m 150 -o /dev/null -w 'tpo onion HTTP %{http_code} in %{time_total}s\n' http://$TPO.onion/" > $D/$tag.B.out 2>&1
  sleep 15
  log "A: HSFETCH $DDG, then SIGNAL NEWNYM"
  qvm-run -q --no-gui $A "touch $f.go"
  waitfile $A $f.ready 300 || log "A not ready"
  log "B visits the onion A looked up before"
  qvm-run -p --no-gui $B "date -u +%T; curl -sS -m 150 -o /dev/null -w 'ddg onion HTTP %{http_code} in %{time_total}s\n' https://$DDG.onion/" >> $D/$tag.B.out 2>&1
  sleep 20
  qvm-run -q --no-gui $A "touch $f.stop"
  wait $apid
  qvm-run -p --no-gui $A "cat $f" > $D/$tag.A.json
  qvm-run -p --no-gui -u root $GW "journalctl -u onion-grater --no-pager --since '$since'" > $D/$tag.onion-grater.journal
  cat $D/$tag.A.out $D/$tag.B.out
}

browse(){
  tag=$1
  log "=== $tag: normal browsing from both workstations through the gateway"
  for w in $A $B; do
    qvm-run -p --no-gui $w 'curl -sS -m 120 https://check.torproject.org/api/ip; echo; curl -sS -m 120 -o /dev/null -w "torproject.org HTTP %{http_code}\n" https://www.torproject.org/' 2>&1
  done > $D/$tag.browse.out
  cat $D/$tag.browse.out
}

case "$1" in
setup) setup ;;
test) shift; test1 "$@" ;;
browse) browse "$2" ;;
watch) watchtest "$2" "$3" ;;
cleanup)
  for q in $A $B $GW; do qvm-shutdown --wait --timeout 120 $q 2>/dev/null; done
  for q in $A $B $GW; do qvm-remove --force $q; done
  qvm-ls --raw-data --fields NAME | grep e2e-d4qw || echo "no e2e-d4qw qubes left" ;;
all)
  setup || exit 1
  test1 shipped-bisq shipped bisq
  test1 pr16-bisq pr16 bisq
  browse pr16-browse
  test1 fixed-bisq fixed bisq
  browse fixed-browse
  test1 pr16-share pr16 onionshare
  test1 fixed-share fixed onionshare
  watchtest pr16-newnym pr16
  watchtest fixed-newnym fixed
  test1 pr16-bisq-complain pr16 bisq complain
  test1 fixed-bisq-complain fixed bisq complain
  gw install fixed bisq > $D/final-restore.out 2>&1
  log "ALL DONE" ;;
esac
