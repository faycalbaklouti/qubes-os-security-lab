#!/bin/bash
## EXP-U73-ver live checks on perf3bm (throwaway e2e-exp-u73-ver-* qubes only). Log: /root/e2e/exp-u73-ver/live.log
set -o nounset -o pipefail
L=/root/e2e/exp-u73-ver
GW=e2e-exp-u73-ver-gw
WS=e2e-exp-u73-ver-ws
exec >>"$L/live.log" 2>&1

log() { printf '\n##### %s %s\n' "$(date -u +%FT%TZ)" "$*"; }
r() { local vm="$1"; shift; timeout 240 qvm-run -q -u root -p --no-gui "$vm" "$*" 2>&1; printf '[rc=%s]\n' "$?"; }
ru() { local vm="$1"; shift; timeout 240 qvm-run -q -u user -p --no-gui "$vm" "$*" 2>&1; printf '[rc=%s]\n' "$?"; }
svc() { timeout 300 qvm-run -q -u root -p --no-gui --service "$1" "$2" </dev/null 2>&1; printf '[rc=%s]\n' "$?"; }

fw_state='journalctl -b --no-pager -o cat | grep -E "Running in (full|timesync-fail-closed) mode" | tail -1; nft list ruleset > /run/exp-nft.txt; printf "nft_sha=%s lines=%s gw_input_9150_9040_5300_accepts=%s output_reject_rules=%s\n" "$(sha256sum < /run/exp-nft.txt | cut -c1-16)" "$(wc -l < /run/exp-nft.txt)" "$(nft list chain inet filter input 2>/dev/null | grep -cE "dport (9150|9040|5300) .*accept")" "$(nft list chain inet filter output 2>/dev/null | grep -c reject)"'
synced='mkdir -p /run/sdwdate && touch /run/sdwdate/first_success /run/sdwdate/success && chown sdwdate:sdwdate /run/sdwdate/first_success /run/sdwdate/success && systemctl restart whonix-firewall && journalctl -u whonix-firewall -n 4 -o cat | grep -E "first_success|Running in"'
ensure_sdwdate='systemctl is-active sdwdate || { systemctl start sdwdate; sleep 3; systemctl is-active sdwdate; }'

log "START host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) xen=$(xl info | awk '/xen_version/{print $3}') ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-dom0-linux xen-hypervisor
qvm-start "$GW" && qvm-start "$WS"
for vm in "$GW" "$WS"; do
  r "$vm" 'for i in $(seq 1 60); do s=$(systemctl is-system-running 2>/dev/null); case "$s" in running|degraded) break;; esac; sleep 3; done; echo system=$s'
done

log "PHASE 1 versions and boot state"
for vm in "$GW" "$WS"; do
  echo "=== $vm"
  r "$vm" 'hostname; cat /proc/sys/kernel/random/boot_id; uname -r; date -u +%s; dpkg-query -W -f="\${Package} \${Version}\n" sdwdate whonix-firewall helper-scripts onion-grater tor anon-gw-anonymizer-config systemcheck desktop-config-dist privleap user-sysmaint-split anon-ws-disable-stacked-tor 2>/dev/null; grep -H "^firewall_mode" /etc/whonix_firewall.d/*.conf /usr/local/etc/whonix_firewall.d/*.conf 2>/dev/null; systemctl is-active sdwdate tor onion-grater whonix-firewall 2>&1 | tr "\n" " "; echo'
  r "$vm" "$fw_state"
done

log "PHASE 2 F02 arm D: default config, synced state, real qubes.SuspendPreAll"
for vm in "$GW" "$WS"; do
  echo "=== $vm"
  r "$vm" "$ensure_sdwdate"
  r "$vm" "$synced"
  r "$vm" "$fw_state"
  svc "$vm" qubes.SuspendPreAll
  r "$vm" "ls /run/sdwdate/; systemctl is-active sdwdate tor 2>&1 | tr '\n' ' '; echo; $fw_state"
  svc "$vm" qubes.SuspendPostAll
done

log "PHASE 3 F02 arm O: user opted in to timesync-fail-closed, synced state, real qubes.SuspendPreAll"
for vm in "$GW" "$WS"; do
  echo "=== $vm"
  r "$vm" 'mkdir -p /usr/local/etc/whonix_firewall.d && printf "firewall_mode=timesync-fail-closed\n" > /usr/local/etc/whonix_firewall.d/50_exp_u73_ver.conf'
  r "$vm" "$ensure_sdwdate"
  r "$vm" "$synced"
  r "$vm" "$fw_state"
  svc "$vm" qubes.SuspendPreAll
  r "$vm" "ls /run/sdwdate/; $fw_state"
  svc "$vm" qubes.SuspendPostAll
  r "$vm" "rm -f /usr/local/etc/whonix_firewall.d/50_exp_u73_ver.conf; $synced"
done

log "PHASE 4 F02 arm M: what each invocation form selects after suspend-pre removed the success files (dry-run)"
for vm in "$GW" "$WS"; do
  echo "=== $vm"
  r "$vm" 'rm -f /run/sdwdate/first_success /run/sdwdate/success; echo "-- env var form:"; firewall_mode=timesync-fail-closed whonix_firewall --dry-run 2>&1 | grep -E "Running in"; echo "-- --mode form:"; whonix_firewall --dry-run --mode timesync-fail-closed 2>&1 | grep -E "Running in"; echo "-- plain:"; whonix_firewall --dry-run 2>&1 | grep -E "Running in"'
  r "$vm" "$synced"
done

log "PHASE 5 F01 workstation side: what the workstation may ask the gateway Tor"
ru "$GW" 'for a in tor-circuit-established-check tor-dormant-check; do printf "%s: " "$a"; leaprun "$a" 2>&1 | tr "\n" " "; echo "rc=$?"; done'
ru "$WS" 'for a in tor-circuit-established-check tor-dormant-check; do printf "%s: " "$a"; leaprun "$a" 2>&1 | tr "\n" " "; echo "rc=$?"; done'
r "$WS" 'sudo -u sdwdate /usr/libexec/helper-scripts/onion-time-pre-script 2>&1 | grep -E "Tor Dormant|Tor circuit|Circuit confirmation|Conclusion|anondate_use|END"; echo "pre_script_rc=${PIPESTATUS[0]}"'
ru "$WS" 'python3 - <<PY
from stem.connection import connect
controller = connect()
for command in ("GETINFO status/circuit-established", "GETINFO dormant", "SIGNAL ACTIVE", "SIGNAL NEWNYM", "EXTENDCIRCUIT 0"):
    try:
        print(command, "->", str(controller.msg(command)).replace("\n", " | "))
    except Exception as error:
        print(command, "-> EXC", type(error).__name__, error)
PY'
r "$WS" 'journalctl -u sdwdate --no-pager -o cat | grep -E "PREPARATION RESULT|Tor Dormant|Circuit confirmation" | tail -4'
r "$GW" 'journalctl -u onion-grater --no-pager -o cat | grep -iE "dormant|ACTIVE|EXTENDCIRCUIT|filtered|denied|reject|not allowed" | tail -12'

log "PHASE 6 F03 reach in a Qubes VM"
for vm in "$GW" "$WS"; do
  echo "=== $vm"
  r "$vm" 'stat -c "%A %a %U:%G %n" /run/backlight-tool-dist; ls -la /sys/class/backlight/ | tail -n +2; id user; dpkg-query -W -f="\${Package} \${Version}\n" user-sysmaint-split 2>&1 | head -1'
  ru "$vm" 'leaprun backlight-tool-dist-handler-get 2>&1 | tail -2; echo "handler_rc=$?"; sudo -n true 2>&1 && echo user_has_passwordless_sudo'
done

log "PHASE 7 shutdown"
qvm-shutdown --wait --timeout 120 "$WS" "$GW"
qvm-ls --raw-data --fields name,state "$GW" "$WS"
log "END"
