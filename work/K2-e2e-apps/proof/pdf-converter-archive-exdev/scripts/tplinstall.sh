#!/bin/bash
# usage: tplinstall.sh <rpm file names in /root/e2e/K2/art>...  installs into e2e-k2-tpl offline, shuts it down,
# recreates the pdf client qube so every phase starts from an empty home.
T=e2e-k2-tpl; D=/root/e2e/K2
{
echo "## tplinstall $* $(date -u)"
timeout 300 qvm-start $T >/dev/null 2>&1
tar cf - -C $D/art "$@" | timeout 120 qvm-run -p --no-gui -u root $T "mkdir -p /root/k2/art && tar xf - -C /root/k2/art"
args=""; for r in "$@"; do args="$args ./$r"; done
timeout 400 qvm-run -p --no-gui -u root $T "cd /root/k2/art && dnf -y --disablerepo='*' install $args 2>&1 | tail -3; rpm -q qubes-pdf-converter qubes-split-ssh qpdf"
timeout 200 qvm-shutdown --wait $T
qvm-remove -f e2e-k2-pdfc >/dev/null 2>&1
qvm-create --class AppVM --template $T --label red --property netvm= e2e-k2-pdfc && qvm-prefs e2e-k2-pdfc default_dispvm e2e-k2-pdfdvm
} 2>&1 | tee -a $D/tplinstall.log
