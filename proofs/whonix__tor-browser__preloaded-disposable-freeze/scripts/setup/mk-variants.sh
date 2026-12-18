#!/bin/bash
set -u
qvm-check -q ws-dvm-noletterbox 2>/dev/null || qvm-create --class AppVM --template ws-template --label red --prop template_for_dispvms=True --prop netvm=gw-tor ws-dvm-noletterbox
qvm-features ws-dvm-noletterbox appmenus-dispvm 1
qvm-start --skip-if-running ws-dvm-noletterbox; sleep 6
qvm-run -u root -p --no-gui ws-dvm-noletterbox 'bash -s' <<'EOF'
mkdir -p /rw/usrlocal/etc/torbrowser.d
printf '%s\n' 'user_pref("privacy.resistFingerprinting.letterboxing", false);' > /rw/usrlocal/etc/torbrowser.d/user.js
cat /usr/local/etc/torbrowser.d/user.js
EOF
qvm-shutdown --wait --timeout 120 ws-dvm-noletterbox
qvm-check -q ws-dvm-nosoftrender 2>/dev/null || qvm-create --class AppVM --template ws-template --label red --prop template_for_dispvms=True --prop netvm=gw-tor ws-dvm-nosoftrender
qvm-features ws-dvm-nosoftrender appmenus-dispvm 1
qvm-features ws-dvm-nosoftrender service.software-rendering 0
qvm-start --skip-if-running ws-dvm-nosoftrender; sleep 6
qvm-run -u root -p --no-gui ws-dvm-nosoftrender 'ls /var/run/qubes-service/ | tr "\n" " "'
qvm-shutdown --wait --timeout 120 ws-dvm-nosoftrender
for v in ws-dvm-noletterbox ws-dvm-nosoftrender ws-dvm-firefox-esr debian-dvm; do echo "$v netvm=$(qvm-prefs $v netvm) $(qvm-features $v | grep -E 'preload|service' | tr '\n' ' ')"; done
