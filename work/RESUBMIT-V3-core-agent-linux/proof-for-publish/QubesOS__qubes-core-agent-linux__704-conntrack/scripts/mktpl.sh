#!/bin/bash
# Throwaway template for one arm: a clone of fedora-44-xfce with our qubes-core-agent RPMs upgraded in place,
# or a clone of debian-13-xfce with one qubesagent/firewall.py copied over the packaged one.
# usage: mktpl.sh fedora <new-template> <rpm-dir>  |  mktpl.sh debian <new-template> <firewall.py>
set -u
KIND=$1 T=$2 SRC=$3
qr() { timeout 900 qvm-run -q -p --no-gui -u root "$T" "$@"; }
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
if [ "$KIND" = fedora ]; then
    qvm-clone -q fedora-44-xfce "$T" || exit 1
    qvm-start -q "$T" || { echo START_FAILED; exit 1; }
    qr 'rm -rf /root/rv3rpms; mkdir /root/rv3rpms'
    for f in "$SRC"/*.rpm; do qr "cat > /root/rv3rpms/$(basename "$f")" < "$f"; done
    qr 'cd /root/rv3rpms && L=""; for f in *.rpm; do n=$(rpm -qp --qf "%{NAME}" $f); rpm -q $n >/dev/null && L="$L ./$f"; done; echo "upgrading:$L"; dnf -y -q --disablerepo="*" upgrade $L > /root/rv3-install.log 2>&1; echo "dnf rc=$?"; rpm -qa "qubes-core-agent*" | sort; rpm -V qubes-core-agent | grep firewall.py; sha256sum /usr/lib/python3*/site-packages/qubesagent/firewall.py'
else
    qvm-clone -q debian-13-xfce "$T" || exit 1
    qvm-start -q "$T" || { echo START_FAILED; exit 1; }
    qr 'f=/usr/lib/python3/dist-packages/qubesagent/firewall.py; dpkg -S $f; sha256sum $f; cat > $f.rv3 && cp $f.rv3 $f && rm $f.rv3 && sha256sum $f' < "$SRC"
fi
qvm-shutdown -q --wait --timeout 300 "$T"
echo "MKTPL_DONE $T"
