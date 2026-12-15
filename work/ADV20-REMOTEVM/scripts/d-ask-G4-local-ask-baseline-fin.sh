export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
for i in $(seq 1 90); do grep -q 'exit code' /root/adv20/logs/G4-local-ask-baseline.out 2>/dev/null && break; sleep 1; done
echo "### G4-local-ask-baseline"
echo "  [a20-work]\$ qrexec-client-vm a20-vault test.Where+localask"
echo "  [dom0 dialog] typed: a20-drop, then Enter"
sed 's/^/    /' /root/adv20/logs/G4-local-ask-baseline.out
show_logs G4-local-ask-baseline

n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution'); [ "$n" -gt 0 ] && echo "  WARNING: dialog still open"
