#!/bin/bash
# on|off: run virtxend with libasan preloaded (heap checks: double-free / invalid free / quarantine)
D=/etc/systemd/system/virtxend.service.d
A=/root/completion-20261212/EXP-U4-lv-e2e/libasan.so.8
rm -f $D/90-e2e-u4lv-perturb.conf $D/91-e2e-u4lv-asan.conf
if [ "$1" = on ]; then
  mkdir -p $D
  sha256sum $A
  printf '[Service]\nEnvironment=LD_PRELOAD=%s\nEnvironment=ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:log_path=/var/log/libvirt/u4lv-asan\n' $A > $D/91-e2e-u4lv-asan.conf
  cat $D/91-e2e-u4lv-asan.conf
fi
rmdir $D 2>/dev/null
systemctl daemon-reload
systemctl restart virtxend; sleep 3
systemctl show -p MainPID,ActiveState virtxend
grep -c libasan /proc/$(systemctl show -p MainPID --value virtxend)/maps | sed 's/^/libasan mappings in virtxend: /'
virsh -c xen:/// list
