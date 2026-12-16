#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
cd "$d"
exec > "$d/logs/dom0-install.log" 2>&1
set -x
rpm -K rpms/qubes-ansible-1.4.3-1.fc41.noarch.rpm deps41/*.rpm
need=""
for f in deps41/*.rpm; do
    n=$(rpm -qp --qf '%{NAME}' "$f")
    rpm -q "$n" >/dev/null 2>&1 || need="$need $f"
done
rpm -ivh $need rpms/qubes-ansible-1.4.3-1.fc41.noarch.rpm rpms/qubes-ansible-tests-1.4.3-1.fc41.fix.noarch.rpm
rpm -qa | sort > logs/after-install-rpm-qa.txt
comm -13 logs/baseline/rpm-qa.txt logs/after-install-rpm-qa.txt > logs/installed-by-lane.txt
comm -23 logs/baseline/rpm-qa.txt logs/after-install-rpm-qa.txt > logs/removed-by-install.txt
cat logs/installed-by-lane.txt logs/removed-by-install.txt
cat /etc/ansible/ansible.cfg
ansible --version
