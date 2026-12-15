export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
for i in $(seq 1 90); do grep -q 'exit code' /root/adv20/logs/G3-two-systems-filecopy-baseline.out 2>/dev/null && break; sleep 1; done
echo "### G3-two-systems-filecopy-baseline"
echo "  [a20-work]\$ qvm-copy-to-vm air-vault /home/user/adv20-note.txt"
echo "  [dom0 dialog] typed: air-drop, then Enter"
sed 's/^/    /' /root/adv20/logs/G3-two-systems-filecopy-baseline.out
show_logs G3-two-systems-filecopy-baseline
# AIRFILES
n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution'); [ "$n" -gt 0 ] && echo "  WARNING: dialog still open"
