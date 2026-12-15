#!/bin/bash
# Create the two throwaway qubes for the EXP-U50 prompt run and install the test client.
set -eu
B=/root/e2e/EXP-U50/prompt
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for q in e2e-exp-u50-att:red e2e-exp-u50-vault:black; do
  n=${q%%:*}; l=${q##*:}
  if ! qvm-check -q "$n" 2>/dev/null; then
    qvm-create --class AppVM --template fedora-44-xfce --label "$l" "$n"
  fi
  qvm-prefs "$n" netvm ''
  qvm-prefs "$n" memory 600
  qvm-prefs "$n" maxmem 900
done
qvm-start --skip-if-running e2e-exp-u50-att e2e-exp-u50-vault
qvm-run -p -u user e2e-exp-u50-att 'mkdir -p /home/user/u50 && cat > /home/user/u50/u50att && chmod 755 /home/user/u50/u50att && sha256sum /home/user/u50/u50att' < $B/u50att
qvm-run -p -u user e2e-exp-u50-att 'rpm -q qubes-gui-agent qubes-core-agent libX11; cat /etc/fedora-release; uname -r'
rpm -q qubes-gui-daemon qubes-core-qrexec-dom0 qubes-core-dom0 xfwm4 python3-xlib
for n in e2e-exp-u50-att e2e-exp-u50-vault; do echo "$n: $(qvm-prefs $n label) netvm=$(qvm-prefs $n netvm) guivm=$(qvm-prefs $n guivm) gui-override-redirect=$(qvm-features $n gui-override-redirect 2>/dev/null || echo default)"; done
