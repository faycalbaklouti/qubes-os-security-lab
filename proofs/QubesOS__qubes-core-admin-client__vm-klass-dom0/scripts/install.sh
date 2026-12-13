#!/bin/bash
# lane IF1: install a test build of qubes-core-admin-client in the lab dom0. usage: bash -s <release-tag>
D=/root/completion-20261212/IF1/rpms
echo "### host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) (nested Qubes OS 4.3.2 lab if1 on lab host, KSM on at L0)"
echo "installed before:"; rpm -q qubes-core-admin-client python3-qubesadmin
rpm -V qubes-core-admin-client python3-qubesadmin && echo "rpm -V before: clean"
cd $D && sha256sum *.$1.*.rpm
rpm -Uvh --oldpackage python3-qubesadmin-4.3.36-1.$1.fc41.noarch.rpm qubes-core-admin-client-4.3.36-1.$1.fc41.noarch.rpm; echo "rpm -U rc=$?"
echo "installed after:"; rpm -q qubes-core-admin-client python3-qubesadmin
rpm -V qubes-core-admin-client python3-qubesadmin && echo "rpm -V after: clean"
