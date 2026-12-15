#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
T=openbsd-8

say "put the template's /etc/rc.conf.local back to the shipped content (the agent added ntpd_flags=NO on the first complete boot)"
run cat /proc/sys/kernel/random/boot_id
run date -u
run qvm-run -p -u root $T 'cat /etc/rc.conf.local; sha256 -q /etc/rc.conf.local'
run qvm-run -p -u root $T 'cp -p /etc/rc.conf.local /root/rc.conf.local.audit-before && grep -v "^ntpd_flags=NO$" /root/rc.conf.local.audit-before > /etc/rc.conf.local; cat /etc/rc.conf.local; sha256 -q /etc/rc.conf.local; rcctl ls on | grep -x ntpd; echo "ntpd enabled: rc=$?"'
echo "sha256 of /etc/rc.conf.local in the shipped image: 7785135a7b98561b79bc2c898c0df2e1777813f3d59eb9b8fc2e08c9034b6ce6"
echo "G1-RESULT done"
