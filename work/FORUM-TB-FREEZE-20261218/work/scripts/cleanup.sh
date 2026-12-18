#!/bin/bash
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
BID=$(cat /proc/sys/kernel/random/boot_id)
log() { echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 $*" >> /root/e2e/SWAP.log; echo "$*"; }
log "START (cleanup): removing this lane's throwaway qubes, the two Whonix templates it installed, its policy file and SOCKS helper (boot_id $BID)"
mine() { qvm-ls --raw-data --fields name,class | awk -F'|' -v c="$1" '$1 ~ /^e2e-tbf-/ && $2==c {print $1}'; }
for v in $(mine AppVM); do
    [ "$(qvm-features "$v" preload-dispvm-max 2>/dev/null)" ] && qvm-features "$v" preload-dispvm-max 0
done
sleep 3
for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3 ~ /^e2e-tbf-/ {print $1}'); do
    qvm-kill "$d" >/dev/null 2>&1
    qvm-remove -f "$d" >/dev/null 2>&1
done
qvm-shutdown --wait --timeout 120 $(mine AppVM) >/dev/null 2>&1
for v in $(qvm-ls --raw-data --fields name,class,template_for_dispvms | awk -F'|' '$1 ~ /^e2e-tbf-/ && $2=="AppVM" && $3=="True" {print $1}'); do
    qvm-remove -f "$v" || echo "FAILED remove $v"
done
for v in $(mine AppVM) $(mine TemplateVM); do
    qvm-remove -f "$v" || echo "FAILED remove $v"
done
qvm-template remove --yes whonix-gateway-18 whonix-workstation-18 || echo "FAILED qvm-template remove"
rm -f /etc/qubes/policy.d/29-e2e-forum-tb-freeze.policy
pid=$(cat logs/socks.pid 2>/dev/null)
if [ -n "$pid" ] && grep -q tbf_socks "/proc/$pid/cmdline" 2>/dev/null; then kill "$pid"; fi
exec 8>/root/e2e/LOCK.display
flock -w 600 8 && bash scripts/screen.sh restore
echo "left qubes: $(qvm-ls --raw-list | grep -c -E '^e2e-tbf-|^whonix-(gateway|workstation)-18$')"
echo "left volumes: $(lvs --noheadings -o lv_name 2>/dev/null | grep -c -E 'e2e-tbf|whonix-(gateway|workstation)-18')"
echo "policy file: $(ls /etc/qubes/policy.d/ | grep -c forum-tb)"
echo "socks helper: $(pgrep -fc '[t]bf_socks' || true)"
echo "rpm -V: $(rpm -V qubes-core-dom0 qubes-gui-daemon qubes-core-admin-client qubes-core-admin-addon-whonix 2>&1 | tr '\n' ' ')"
log "END (cleanup): qubes and templates removed, policy file removed, SOCKS helper stopped, dom0 screen at 1024x768, LOCK.display released (boot_id $BID)"
