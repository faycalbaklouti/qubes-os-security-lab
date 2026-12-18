#!/bin/bash
set -u
qvm-create --class DispVM --template e2e-tbf-dvm --label red e2e-tbf-probe1
qvm-start --no-guid e2e-tbf-probe1
Q='export DISPLAY=:0; for i in $(seq 30); do xrandr -q >/dev/null 2>&1 && break; sleep 0.5; done; xrandr --query --verbose | grep -E "^Screen|connected|^  [0-9]|WIDTH_MM|HEIGHT_MM|current" | head -20; xrandr --listmonitors; xdpyinfo | grep -E "dimensions|resolution"; cat /var/run/qubes/gui-agent-status 2>/dev/null; ls /var/run/qubes-service/ | tr "\n" " "'
echo "=== before guid"; qvm-run -p --no-gui e2e-tbf-probe1 "$Q"
sudo -u user DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority qvm-start-daemon e2e-tbf-probe1 2>&1 | tail -3
sleep 6
echo "=== after guid"; qvm-run -p --no-gui e2e-tbf-probe1 "$Q"
qvm-kill e2e-tbf-probe1; sleep 3; qvm-remove -f e2e-tbf-probe1 2>&1 | tail -1
qvm-check e2e-tbf-probe1 2>&1 | tail -1
