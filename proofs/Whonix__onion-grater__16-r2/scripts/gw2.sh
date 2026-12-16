#!/bin/bash
# Runs as root inside the throwaway gateway e2e-d4-gw.
#   gw.sh info | wait-tor | install <shipped|stock|fix|reverted> <bisq|onionshare|none> [complain]
set -u
B=/root/d4
EX=/usr/share/doc/onion-grater-merger/examples
case "$1" in
info)
  cat /etc/os-release | grep PRETTY; cat /etc/whonix_version 2>/dev/null
  dpkg -l onion-grater tor python3-stem | grep '^ii'
  dpkg -S /usr/lib/onion-grater /usr/lib/onion-grater-merger 2>&1
  sha256sum /usr/lib/onion-grater /usr/lib/onion-grater-merger $EX/40_bisq.yml $EX/40_onionshare.yml
  systemctl cat onion-grater | grep -E '^(# |ExecStart|ExecStartPre)'
  systemctl show onion-grater -p ExecStart --value
  ls -l /etc/onion-grater.d/ /etc/onion-grater-merger.d/ 2>&1
  command -v onion-grater-add onion-grater-remove
  grep -rs DisableNetwork /usr/local/etc/torrc.d/ /etc/torrc.d/ /usr/share/tor/tor-service-defaults-torrc
  ss -ltnp | grep -E ':(9051|9050|9100) ' ;;
wait-tor)
  for i in $(seq 120); do
    b=$(grep -ho 'Bootstrapped [0-9]*%.*' /run/tor/log 2>/dev/null | tail -1)
    case "$b" in "Bootstrapped 100%"*) echo "$b"; exit 0;; esac
    sleep 5
  done
  echo "TOR NOT BOOTSTRAPPED: $b"; exit 1 ;;
install)
  v=$2; p=$3; mode=${4:-normal}
  if [ ! -d $B/shipped ]; then
    mkdir -p $B/shipped
    cp -a /usr/lib/onion-grater /usr/lib/onion-grater-merger $EX/40_bisq.yml $EX/40_onionshare.yml $B/shipped/
  fi
  install -m 0755 $B/$v/onion-grater /usr/lib/onion-grater
  install -m 0755 $B/$v/onion-grater-merger /usr/lib/onion-grater-merger
  install -m 0644 $B/$v/40_bisq.yml $EX/40_bisq.yml
  install -m 0644 $B/$v/40_onionshare.yml $EX/40_onionshare.yml
  onion-grater-remove 40_bisq >/dev/null 2>&1; onion-grater-remove 40_onionshare >/dev/null 2>&1
  rm -f /etc/onion-grater-merger.d/40_bisq.yml /etc/onion-grater-merger.d/40_onionshare.yml
  rm -f /etc/onion-grater.d/40_bisq.yml /etc/onion-grater.d/40_onionshare.yml
  if [ "$p" = none ]; then
    echo "+ no opt-in profile (default profile only)"
  elif command -v onion-grater-add >/dev/null; then
    echo "+ onion-grater-add 40_$p"; onion-grater-add 40_$p 2>&1 | tail -3
  else
    echo "+ cp $EX/40_$p.yml /etc/onion-grater.d/"; cp $EX/40_$p.yml /etc/onion-grater.d/
  fi
  rm -f /run/systemd/system/onion-grater.service.d/99-d4-complain.conf
  systemctl daemon-reload
  if [ "$mode" = complain ] || [ "$mode" = debug ]; then
    cmd=$(systemctl show onion-grater -p ExecStart --value | sed -n 's/.*argv\[\]=\([^;]*\) ;.*/\1/p')
    mkdir -p /run/systemd/system/onion-grater.service.d
    printf '[Service]\nExecStart=\nExecStart=%s --%s\n' "$cmd" "$mode" > /run/systemd/system/onion-grater.service.d/99-d4-complain.conf
  fi
  systemctl daemon-reload
  systemctl reset-failed onion-grater 2>/dev/null; systemctl restart onion-grater; sleep 3
  echo "variant=$v profile=40_$p mode=$mode active=$(systemctl is-active onion-grater)"
  sha256sum /usr/lib/onion-grater /usr/lib/onion-grater-merger
  ls /etc/onion-grater-merger.d/ /etc/onion-grater.d/ 2>/dev/null | tr '\n' ' '; echo
  echo "ExecStart: $(systemctl show onion-grater -p ExecStart --value | sed -n 's/.*argv\[\]=\([^;]*\) ;.*/\1/p')" ;;
esac
