#!/bin/bash
# Clone fedora-44-xfce into a throwaway template and upgrade its installed qubes-core-agent*
# packages to the RPMs in <rpmdir> (a dom0 path). usage: mktpl.sh <new-template> <rpmdir>
set -u
. /root/e2e/RV3CAL2/lib.sh
T=$1 R=$2
say "template $T from fedora-44-xfce with $(ls "$R"/*.rpm | wc -l) RPMs from $R"
gone "$T"
qvm-clone -q fedora-44-xfce "$T" || exit 1
qvm-prefs "$T" qrexec_timeout 900
start "$T"
r "$T" 'rm -rf /root/rpms; mkdir /root/rpms'
for f in "$R"/*.rpm; do r "$T" "cat > /root/rpms/$(basename "$f")" < "$f"; done
RT=1200 r "$T" 'cd /root/rpms; sha256sum *.rpm; echo "[before]"; rpm -qa "qubes-core-agent*" | sort
L=""; for f in *.rpm; do n=$(rpm -qp --qf "%{NAME}" "$f"); rpm -q "$n" >/dev/null && L="$L ./$f"; done
echo "upgrading:$L"; dnf -y -q --disablerepo="*" upgrade $L > /root/install.log 2>&1; echo "dnf rc=$?"
echo "[after]"; rpm -qa "qubes-core-agent*" | sort
echo "[rpm -V, config and timestamp lines left out]"; rpm -V $(rpm -qa "qubes-core-agent*") | grep -v "^.......T" | grep -v " c /"; echo "[end]"'
qvm-shutdown --wait --timeout 600 -q "$T"
echo "MKTPL_DONE $T"
