cd /root/adv20/logs
tail -n 3 phase2.progress
echo "===== arm2 regression-test.txt"; cat arm2-fixed/regression-test.txt | cut -c1-200
echo "===== arm2 remotevm-cases.txt"; grep -v -E '^(boot_id|qubes-core|[0-9a-f]{64})' arm2-fixed/remotevm-cases.txt | cut -c1-200
echo "===== arm2 must-keep-working (short)"; grep -E '^(###|== )|ran-in|refused|exit code|      /' arm2-fixed/must-keep-working.txt | cut -c1-150
echo "===== qubes.ReceiveUpdates in dom0"
cat /etc/qubes-rpc/qubes.ReceiveUpdates 2>/dev/null | head -20
F=$(grep -o '/usr[^ ]*' /etc/qubes-rpc/qubes.ReceiveUpdates | head -1); echo "script: $F"; rpm -qf $F
grep -n -i -E 'updatevm|REMOTE_DOMAIN|source|not allowed|sys.argv|def main' $F | head -40
qubes-prefs updatevm