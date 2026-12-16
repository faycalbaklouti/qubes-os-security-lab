#!/bin/bash
# usage: tplinstall.sh <rpm file name in /root/e2e/RV3PDF5/art>  installs it into e2e-rv3pdf-tpl offline,
# shuts the template down and recreates the client qube so every phase starts from an empty home.
T=e2e-rv3pdf-tpl; D=/root/e2e/RV3PDF5
{
echo "## tplinstall $1 $(date -u)"
timeout 300 qvm-start $T >/dev/null 2>&1
timeout 120 qvm-run -p --no-gui -u root $T "cat > /root/$1" < $D/art/$1
timeout 400 qvm-run -p --no-gui -u root $T "rpm -Uvh --oldpackage /root/$1 2>&1 | tail -2; rm -f /root/$1; rpm -q qubes-pdf-converter"
timeout 200 qvm-shutdown --wait $T
qvm-remove -f e2e-rv3pdf-c >/dev/null 2>&1
qvm-create --class AppVM --template $T --label red --property netvm= e2e-rv3pdf-c && qvm-prefs e2e-rv3pdf-c default_dispvm e2e-rv3pdf-dvm
} 2>&1 | tee -a $D/tplinstall.log
