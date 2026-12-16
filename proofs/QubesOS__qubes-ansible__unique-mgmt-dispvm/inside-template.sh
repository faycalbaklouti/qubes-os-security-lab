#!/bin/sh
set -eu
cd /home/user/QubesIncoming/dom0
rpm -K ./*.rpm
need=""
for f in ./*.rpm; do
    n=$(rpm -qp --qf '%{NAME}' "$f")
    rpm -q "$n" >/dev/null 2>&1 || need="$need $f"
done
echo "installing:$need"
rpm -ivh $need
rpm -q ansible ansible-core qubes-ansible qubes-ansible-vm qubes-core-admin-client python3-qubesadmin xterm
ls -la /etc/qubes-rpc/qubes.AnsibleVM
cd /
rm -rf /home/user/QubesIncoming
