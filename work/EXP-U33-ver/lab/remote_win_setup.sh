#!/usr/bin/env bash
# EXP-U33-ver: build a throwaway Windows 11 + stock QWT 4.3.0-1 qube on perf3bm.
# Same unattended media and steps as the finder (EXP-U33), own qube names.
set -euo pipefail
ts() { date -u +%FT%TZ; }
qw() {
  local n=0
  until "$@"; do
    n=$((n + 1))
    if [ "$n" -ge 15 ]; then echo "$(ts) FAILED: $*"; return 1; fi
    sleep 3
  done
}
wait_halt() {
  local vm="$1"
  until qvm-check --running "$vm" >/dev/null 2>&1; do sleep 1; done
  while qvm-check --running "$vm" >/dev/null 2>&1; do
    if [ "$(qvm-features "$vm" os 2>/dev/null || true)" = "Windows" ]; then break; fi
    sleep 3
  done
}
W=e2e-u33v-win
M=e2e-u33v-mgmt
echo "$(ts) HOST=$(hostname) BOOT_ID=$(cat /proc/sys/kernel/random/boot_id) KSM_RUN=$(cat /sys/kernel/mm/ksm/run)"
if ! qvm-check "$W" >/dev/null 2>&1; then
  echo "$(ts) MILESTONE: creating $W"
  qw qvm-create --class StandaloneVM --label red "$W" -P vm-pool
  qw qvm-prefs "$W" virt_mode hvm
  qw qvm-prefs "$W" vcpus 4
  qw qvm-prefs "$W" memory 4096
  qw qvm-prefs "$W" maxmem 0
  qw qvm-prefs "$W" kernel ""
  qw qvm-prefs "$W" qrexec_timeout 999999
  qw qvm-prefs "$W" shutdown_timeout 600
  qw qvm-features "$W" video-model cirrus
  qw qvm-volume extend "$W":root 35GiB
  qw qvm-volume extend "$W":private 10GiB
  qw qvm-prefs "$W" netvm ""
  echo "$(ts) MILESTONE: $W part 1 (WinPE)"
  qw qvm-start --cdrom "$M":/home/user/win11-auto.iso "$W"
  wait_halt "$W"
  echo "$(ts) MILESTONE: $W part 1 halted; part 2 (specialize)"
  qw qvm-features --unset "$W" video-model
  qw qvm-start "$W"
  wait_halt "$W"
  echo "$(ts) MILESTONE: $W part 2 halted (pre-QWT base ready)"
fi
if [ "$(qvm-features "$W" os 2>/dev/null || true)" != "Windows" ]; then
  echo "$(ts) MILESTONE: installing stock QWT 4.3.0-1 in $W"
  qw qvm-start --cdrom "$M":/home/user/auto-qwt-430.iso "$W"
  wait_halt "$W"
  if [ "$(qvm-features "$W" os 2>/dev/null || true)" != "Windows" ]; then
    echo "$(ts) MILESTONE: $W stage 2 to complete QWT"
    qw qvm-start --cdrom "$M":/home/user/auto-qwt-430.iso "$W"
    for _ in $(seq 1 240); do
      if [ "$(qvm-features "$W" os 2>/dev/null || true)" = "Windows" ]; then break; fi
      sleep 3
    done
  fi
  sleep 10
  qvm-run -p "$W" "sc.exe config WLMS start= disabled & sc.exe stop WLMS & whoami" || true
  qw qvm-shutdown --wait "$W"
  echo "$(ts) MILESTONE: $W stock QWT 4.3.0-1 ready"
fi
if ! qvm-check e2e-u33v-win-snap >/dev/null 2>&1; then
  qw qvm-clone "$W" e2e-u33v-win-snap
  echo "$(ts) MILESTONE: e2e-u33v-win-snap clean snapshot cloned"
fi
echo "$(ts) PROVISION_DONE"
