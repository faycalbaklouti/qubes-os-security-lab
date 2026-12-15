#!/bin/bash
# How long the stock package keeps an expired rule: accept icmp for 40 s, qubesd restarted before it expires,
# then checks 1, 5 and 10 minutes after the expiry time. usage: hold.sh (as root in dom0, after run.sh)
source /root/e2e/REV-999-DEDUP/lib.sh
ARM=stock-hold
exec > >(tee -a $L/hold.log) 2>&1
echo "=== hold start $(ts) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
[ "$(rpm -q qubes-core-dom0)" = qubes-core-dom0-4.3.53-1.fc41.noarch ] || { echo "dom0 does not run the stock package"; exit 1; }
bed
header
lock; quiet_host
say "running qube, rules: accept icmp for 40 s, then drop"
rules_expiring $WORK 40; EXP=$(expiry_of $WORK)
[ -n "$EXP" ] || { echo "cannot read the expiry time"; exit 1; }
list $WORK; qdbfw $WORK; probe $WORK
restart_qubesd; TR=$(date +%s)
unlock
note "qubesd was restarted $(( EXP - TR )) s before the rule expires"
for after in 60 300 600; do
  sleep_until $(( EXP + after ))
  say "$(( $(date +%s) - EXP )) s after the rule expired"
  list $WORK; qdbfw $WORK; probe $WORK
done
say "cleanup"
for vm in $WORK $DVM $FW $UP; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
echo "qubes left: $(qvm-ls --raw-list | grep -c "^$P")"; echo "package: $(rpm -q qubes-core-dom0); qubesd $(systemctl is-active qubesd)"
echo "=== HOLD-FINISHED $(ts)"
