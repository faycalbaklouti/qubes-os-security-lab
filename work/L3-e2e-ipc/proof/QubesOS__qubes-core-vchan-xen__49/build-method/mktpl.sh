#!/bin/bash
# usage: mktpl.sh <new-template> <rpm-subdir under /root/e2e/L3/rpms> <rpm file glob>...
# Clones the stock e2e-l3-tpl and installs the given locally built RPMs (rpm -Uvh --oldpackage).
set -euo pipefail
t=$1 sub=$2; shift 2
R=/root/e2e/L3/rpms/$sub/rpms
qvm-shutdown --wait e2e-l3-tpl 2>/dev/null || true
qvm-check -q "$t" 2>/dev/null && { qvm-shutdown --wait "$t" || true; qvm-remove -f "$t"; }
qvm-clone -q e2e-l3-tpl "$t"
qvm-tags "$t" add e2e-l3 >/dev/null
qvm-start -q "$t"
files=()
for g in "$@"; do for f in $R/$g; do files+=("$(basename "$f")"); done; done
tar c -C "$R" "${files[@]}" | qvm-run -q -u root --pass-io "$t" 'rm -rf /root/l3rpms; mkdir -p /root/l3rpms; tar x -C /root/l3rpms'
qvm-run -q -u root --pass-io "$t" 'cd /root/l3rpms && sha256sum *.rpm && rpm -Uvh --oldpackage *.rpm 2>&1 | tail -n 5 && rpm -qa | grep -E "qrexec|qubes-db|libvchan|qubes-utils|split-gpg2" | sort'
qvm-shutdown --wait "$t"
