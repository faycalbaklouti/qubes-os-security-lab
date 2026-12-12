#!/bin/sh
# prep_tpl.sh fc|deb : clone template, install the fix (fc: built RPM, deb: overlay of qubes-open)
set -e
D=/root/e2e/exp-u12-ver
case $1 in
fc) BASE=fedora-44-xfce; T=e2e-u12v-tpl-fc;;
deb) BASE=debian-13-xfce; T=e2e-u12v-tpl-deb;;
esac
qvm-kill $T 2>/dev/null || true; qvm-remove -f $T >/dev/null 2>&1 || true
qvm-clone $BASE $T
qvm-prefs $T memory 800; qvm-prefs $T maxmem 0 2>/dev/null || true
qvm-start $T
if [ $1 = fc ]; then
  qvm-run --pass-io -u root $T 'cat > /tmp/qca.rpm' < $D/qubes-core-agent-4.3.48-1.u12v.fc44.x86_64.rpm
  qvm-run --pass-io -u root $T 'rpm -q qubes-core-agent; rpm -Uvh --force /tmp/qca.rpm 2>&1 | tail -2; rpm -q qubes-core-agent; rpm -V qubes-core-agent && echo rpm-V-clean; sha256sum /usr/bin/qubes-open'
else
  qvm-run --pass-io -u root $T 'cat > /tmp/qubes-open.new' < $D/qubes-open.fixed
  qvm-run --pass-io -u root $T 'dpkg-query -W qubes-core-agent; sha256sum /usr/bin/qubes-open; install -m 0755 /tmp/qubes-open.new /usr/bin/qubes-open; sha256sum /usr/bin/qubes-open; dpkg -V qubes-core-agent'
fi
qvm-shutdown --wait $T
