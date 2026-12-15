export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
for i in $(seq 1 90); do grep -q 'exit code' /root/adv20/logs/G2-qvm-copy-default-target-baseline.out 2>/dev/null && break; sleep 1; done
echo "### G2-qvm-copy-default-target-baseline"
echo "  [a20-work]\$ qvm-copy /home/user/adv20-note.txt"
echo "  [dom0 dialog] typed: a20-drop-remote, then Enter"
sed 's/^/    /' /root/adv20/logs/G2-qvm-copy-default-target-baseline.out
show_logs G2-qvm-copy-default-target-baseline
echo "  where the file landed:"
for q in a20-vault a20-drop; do echo "    [$q]\$ find /home/user/QubesIncoming -type f"; qvm-run -q -p --no-gui $q 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null; done
n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution'); [ "$n" -gt 0 ] && echo "  WARNING: dialog still open"
