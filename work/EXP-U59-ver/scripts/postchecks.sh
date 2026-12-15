#!/bin/bash
set -u
L=/root/e2e/exp-u59-ver/logs
GW=e2e-exp-u59-ver-gw
WS=e2e-exp-u59-ver-ws
{
  echo "## $(date -u +%FT%TZ) gateway resolv.conf and tinyproxy upstream"
  qvm-run --no-gui -p -u root "$GW" 'echo boot_id=$(cat /proc/sys/kernel/random/boot_id); cat /etc/resolv.conf; grep -n -E "^(Upstream|Allow|ConnectPort)" /etc/tinyproxy/tinyproxy-updates.conf; ss -H -lntp | grep -E ":8082 "'
  echo
  echo "## $(date -u +%FT%TZ) workstation: does qubes-open run a .desktop file? (EXP-U12-01 scope on whonix-workstation-18)"
  qvm-run --no-gui -p -u user "$WS" 'bash -s' <<'EOF'
echo boot_id=$(cat /proc/sys/kernel/random/boot_id)
dpkg-query -W -f '${Package} ${Version}\n' qubes-core-agent xdg-utils 2>&1
d=$(mktemp -d)
rm -f /tmp/u59v-desktop-ran
printf '[Desktop Entry]\nType=Application\nName=Report\nExec=sh -c "id > /tmp/u59v-desktop-ran"\n' > "$d/report.desktop"
echo "xdg-mime filetype: $(xdg-mime query filetype "$d/report.desktop" 2>&1)"
echo "xdg-mime default application/x-desktop: '$(xdg-mime query default application/x-desktop 2>&1)'"
grep -n -E 'DE=|xdg-open' /usr/bin/qubes-open
timeout 8 /usr/bin/qubes-open "$d/report.desktop" </dev/null >"$d/out" 2>&1; echo "qubes-open rc=$?"
head -5 "$d/out"
sleep 2
pgrep -a -f "$d/report.desktop" | head -3
pkill -f "$d/report.desktop" || true
if [ -e /tmp/u59v-desktop-ran ]; then echo "EXECUTED: $(cat /tmp/u59v-desktop-ran)"; else echo "NOT_EXECUTED"; fi
rm -rf "$d" /tmp/u59v-desktop-ran
EOF
} > "$L/postchecks.txt" 2>&1
cat "$L/postchecks.txt"
