#!/bin/bash
# on|off: glibc MALLOC_PERTURB_ for virtxend (fills freed heap memory with a byte pattern)
D=/etc/systemd/system/virtxend.service.d
if [ "$1" = on ]; then
  mkdir -p $D
  printf '[Service]\nEnvironment=MALLOC_PERTURB_=165\n' > $D/90-e2e-u4lv-perturb.conf
else
  rm -f $D/90-e2e-u4lv-perturb.conf; rmdir $D 2>/dev/null
fi
systemctl daemon-reload
systemctl restart virtxend; sleep 2
systemctl show -p MainPID,ActiveState virtxend
tr '\0' '\n' < /proc/$(systemctl show -p MainPID --value virtxend)/environ | grep MALLOC || echo "no MALLOC_ env"
virsh -c xen:/// list
