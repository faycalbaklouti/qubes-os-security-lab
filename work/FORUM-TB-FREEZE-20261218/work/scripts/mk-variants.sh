#!/bin/bash
set -u
qvm-check -q e2e-tbf-dvm-nolb 2>/dev/null || qvm-create --class AppVM --template e2e-tbf-ws --label red --prop template_for_dispvms=True --prop netvm=e2e-tbf-gw2 e2e-tbf-dvm-nolb
qvm-features e2e-tbf-dvm-nolb appmenus-dispvm 1
qvm-start --skip-if-running e2e-tbf-dvm-nolb; sleep 6
qvm-run -u root -p --no-gui e2e-tbf-dvm-nolb 'bash -s' <<'EOF'
mkdir -p /rw/usrlocal/etc/torbrowser.d
printf '%s\n' 'user_pref("privacy.resistFingerprinting.letterboxing", false);' > /rw/usrlocal/etc/torbrowser.d/user.js
cat /usr/local/etc/torbrowser.d/user.js
EOF
qvm-shutdown --wait --timeout 120 e2e-tbf-dvm-nolb
qvm-check -q e2e-tbf-dvm-hw 2>/dev/null || qvm-create --class AppVM --template e2e-tbf-ws --label red --prop template_for_dispvms=True --prop netvm=e2e-tbf-gw2 e2e-tbf-dvm-hw
qvm-features e2e-tbf-dvm-hw appmenus-dispvm 1
qvm-features e2e-tbf-dvm-hw service.software-rendering 0
qvm-start --skip-if-running e2e-tbf-dvm-hw; sleep 6
qvm-run -u root -p --no-gui e2e-tbf-dvm-hw 'ls /var/run/qubes-service/ | tr "\n" " "'
qvm-shutdown --wait --timeout 120 e2e-tbf-dvm-hw
for v in e2e-tbf-dvm-nolb e2e-tbf-dvm-hw e2e-tbf-dvm-ff e2e-tbf-deb-dvm; do echo "$v netvm=$(qvm-prefs $v netvm) $(qvm-features $v | grep -E 'preload|service' | tr '\n' ' ')"; done
