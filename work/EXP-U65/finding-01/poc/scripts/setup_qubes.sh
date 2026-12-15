#!/bin/bash
# Prepare the two role-named test qubes of this private lab and install the test client.
set -eu
B=/root/completion-20261212/EXP-U65/prompt
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for q in untrusted vault; do
  qvm-prefs "$q" netvm ''
  qvm-prefs "$q" memory 600
  qvm-prefs "$q" maxmem 900
done
qvm-start --skip-if-running untrusted vault
qvm-run -p -u user untrusted 'mkdir -p /home/user/u50 && cat > /home/user/u50/u50att && chmod 755 /home/user/u50/u50att && sha256sum /home/user/u50/u50att' < $B/u50att
qvm-run -p -u user untrusted 'rpm -q qubes-gui-agent qubes-core-agent libX11 python3-xlib; cat /etc/fedora-release; uname -r'
rpm -q qubes-gui-daemon qubes-core-qrexec-dom0 qubes-core-dom0 kwin-x11 python3-xlib python3-gobject at-spi2-core
for n in untrusted vault; do echo "$n: label=$(qvm-prefs $n label) netvm=[$(qvm-prefs $n netvm)] guivm=$(qvm-prefs $n guivm) gui-override-redirect=$(qvm-features $n gui-override-redirect 2>/dev/null || echo default)"; done
ps -eo args | grep -E '^/usr/bin/qubes-guid' | cut -c1-400
