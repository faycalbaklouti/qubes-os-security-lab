#!/bin/bash
set -u
D=/root/test
V=$1
echo "== $(date -u +%FT%TZ) installing the rcw2$V set"
rpm -Uvh --oldpackage $D/rpms/$V/*.rpm 2>&1 | grep -v -E '^\s*$' | tail -16
rpm -qa 'xen*' 'python3-xen*' | grep -v stubdom | sort
rpm -V xen xen-hypervisor xen-libs xen-licenses xen-runtime python3-xen && echo "rpm -V: clean"
echo "$(date -u +%FT%TZ) installed rcw2$V set" >> $D/lab-changes.log
