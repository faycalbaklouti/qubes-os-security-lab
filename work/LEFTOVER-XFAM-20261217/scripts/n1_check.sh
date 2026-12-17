#!/bin/bash
set -u
D=/root/e2e/LEFTOVER-XFAM-20261217
T=$(mktemp -d "$D/n1.XXXX")
F=xen-libs-5.0-1.fc41.x86_64.rpm
echo "=== N1 check $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-admin-linux)"
cp "$D/signed.rpm" "$T/$F"
python3 -c '
import re
r = re.compile(r"\A[A-Za-z0-9][A-Za-z0-9._+^~-]{0,255}\.rpm\Z")
print("qubes-receive-updates package_regex accepts name:", bool(r.match("xen-libs-5.0-1.fc41.x86_64.rpm")))'
rpmkeys -K --define="_pkgverify_level all" "$T/$F"
rpm -qp --qf 'header NAME-VERSION: %{NAME}-%{VERSION}\n' "$T/$F"
echo "parsed xen_in_update: $(ls "$T"/xen-libs-[1-9]* | sed -e 's/.*xen-libs-//' | cut -f 1,2 -d . | uniq)"
echo "xen_running: $(xl info xen_version | cut -f 1,2 -d .)"
echo "running domains line count (xl list | wc -l): $(xl list | wc -l)"
grep -n 'xen-libs-\[1-9\]\|read answer\|FORCE_XEN_UPGRADE" = 1' /usr/bin/qubes-dom0-update
rm -rf "$T" "$D/signed.rpm"
echo "cleaned: $(ls "$D")"
