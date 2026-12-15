U="sudo -u user env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
$U xfconf-query -c xfce4-screensaver -p /saver/enabled -n -t bool -s false 2>&1
$U xfconf-query -c xfce4-screensaver -p /lock/enabled -n -t bool -s false 2>&1
$U xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/dpms-enabled -n -t bool -s false 2>&1
$U xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/blank-on-ac -n -t int -s 0 2>&1
pkill -f xfce4-screensaver; sleep 1; pgrep -af 'xfce4-screensaver|light-locker|xscreensaver' || echo "no screensaver process"
timeout 5 $U xset s off -dpms; timeout 5 $U xset q | grep -A2 -E 'Screen Saver|DPMS' | head -8
pgrep -af 'qrexec-policy-agent' | cut -c1-160; ls -la /run/qubes/policy-agent.sock /var/run/qubes/policy-agent.sock 2>&1
echo "--- setup-a.log (tail)"; tail -n 25 /root/adv20/setup-a.log | cut -c1-220
echo "--- update-check"; cat /root/adv20/update-check.log 2>/dev/null | tail -n 12
