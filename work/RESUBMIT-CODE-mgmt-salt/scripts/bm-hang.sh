date -u +%FT%TZ
cd /root/e2e/RESUBMIT-CODE-mgmt-salt/logs
echo "--- step log"; cut -c1-300 interrupt-main-while-salt-runs.log | tail -n 30
echo "--- interrupted run output"; cat interrupt-main-while-salt-runs.out 2>/dev/null | cut -c1-300 | tail -n 20
echo "--- processes"
ps -eo pid,ppid,pgid,stat,etimes,args --forest | grep -E 'qubesctl|RESUBMIT|qrexec-client|interrupt|salt' | grep -v grep | cut -c1-220
echo "--- qubes"
qvm-ls --raw-data --fields NAME,STATE,CLASS | grep -E '^(disp-mgmt-)?e2e-rcms' 
echo "--- policy"; cat /run/qubes/policy.d/30-qubesctl-salt.policy 2>&1 | head
echo "--- qubesd journal (last lines about the DispVM)"
journalctl -u qubesd --since '-6min' --no-pager -o short | grep -E 'disp-mgmt-e2e-rcms' | grep -v appmenus | tail -n 12 | cut -c1-220
