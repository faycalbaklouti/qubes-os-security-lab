export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
for i in $(seq 1 90); do grep -q 'exit code' /root/adv20/logs/H0204b1-ask-pick-denied-dispvm.out 2>/dev/null && break; sleep 1; done
echo "### H0204b1-ask-pick-denied-dispvm"
echo "  [a20-work]\$ qrexec-client-vm a20-vault test.Where+h0204b1"
echo "  [dom0 dialog] typed: Disposable VM (a20-dvm), then Enter"
sed 's/^/    /' /root/adv20/logs/H0204b1-ask-pick-denied-dispvm.out
show_logs H0204b1-ask-pick-denied-dispvm

n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution'); [ "$n" -gt 0 ] && echo "  WARNING: dialog still open"
