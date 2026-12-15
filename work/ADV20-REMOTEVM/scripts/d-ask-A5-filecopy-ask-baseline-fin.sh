export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
for i in $(seq 1 60); do grep -q 'exit code' /root/adv20/logs/A5-filecopy-ask-baseline.out 2>/dev/null && break; sleep 1; done
echo "### A5-filecopy-ask-baseline"
echo "  [a20-work]\$ qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt"
echo "  [dom0 dialog] user typed: a20-drop-remote, then Enter"
sed 's/^/    /' /root/adv20/logs/A5-filecopy-ask-baseline.out
show_logs A5-filecopy-ask-baseline
echo "  where the file landed:"
for q in a20-vault a20-drop; do echo "    [$q]\$ find /home/user/QubesIncoming -type f"; qvm-run -q -p --no-gui $q 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null; done
