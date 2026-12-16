pgrep -x kloak-e2e.sh >/dev/null && pkill -x kloak-e2e.sh; for p in $(pgrep -f '^/bin/bash /root/l5/kloak'); do kill $p; done
sleep 1; pkill -9 -u user -x labwc; pkill -9 -u user -x foot; systemctl stop kloak
echo == labwc.log; tail -30 /tmp/labwc.log; ls -la /tmp/foot_typed.txt
echo == kloak journal; journalctl -u kloak --no-pager -o cat | tail -12
echo == fonts; fc-list 2>/dev/null | head -3; dpkg -l | grep -c -i font
