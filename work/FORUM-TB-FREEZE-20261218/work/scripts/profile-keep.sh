#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
qvm-run -q -a --service --dispvm=e2e-tbf-dvm -- qubes.StartApp+janondisttorbrowser > /dev/null 2>&1 &
H=$!
for i in $(seq 90); do D=$(qvm-ls --raw-data --fields name,class,state,template | awk -F'|' '$2=="DispVM" && $3=="Running" && $4=="e2e-tbf-dvm" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'pgrep -f "firefox.real --allow-remote"' >/dev/null 2>&1 && break; sleep 1; done
sleep 15
qvm-run -u user --pass-io --no-gui --no-autostart $D 'bash -s' > logs/healthy-profile.json.gz <<'EOF'
P=$(pgrep -f 'firefox.real --allow-remote' | head -1)
kill -USR1 $P; sleep 8; kill -USR2 $P
for i in $(seq 30); do F=$(ls /home/user/.tb/tor-browser/Browser/Downloads/profile_0_$P.json 2>/dev/null) && [ -s "$F" ] && break; sleep 1; done
sleep 3; gzip -c "$F"
EOF
ls -la logs/healthy-profile.json.gz
qvm-kill $D >/dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
