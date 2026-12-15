for i in $(seq 1 100); do grep -q 'exit code' /root/adv20/logs/other-findings-ask-offers-denied-dispvm-template.out 2>/dev/null && break; sleep 1; done
sleep 1
bash /root/adv20/run/gui-evidence.sh other-findings other-findings-ask-offers-denied-dispvm-template a20-work "Disposable VM (a20-dvm)" no qrexec-client-vm a20-vault test.Where+h0204b1
n=$(sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority timeout 5 wmctrl -l 2>/dev/null | grep -c 'Operation execution'); [ "$n" -gt 0 ] && echo "WARNING: dialog still open"; true
