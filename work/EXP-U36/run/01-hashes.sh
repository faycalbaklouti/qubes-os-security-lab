#!/bin/bash
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
P=/usr/lib/python3.13/site-packages
[ -d $P/qubes ] || P=$(python3 -c 'import qubes,os;print(os.path.dirname(os.path.dirname(qubes.__file__)))')
echo "path=$P"
cd $P
for f in qubes/vm/appvm.py qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py qubes/vm/mix/net.py qubes/features.py qubes/api/admin.py qubes/api/__init__.py qubes/api/internal.py qubes/api/misc.py qubes/ext/vm_config.py qubes/ext/admin.py qubes/vm/qubesvm.py qubes/app.py qubes/vm/__init__.py qubes/ext/core_features.py qubes/firewall.py; do
  printf "%s  %s\n" "$(git hash-object $f 2>/dev/null || sha1sum $f | cut -d' ' -f1)" "$f"
done
rpm -q --qf '%{NAME} %{VERSION}-%{RELEASE} built %{BUILDTIME:date} vendor %{VENDOR}\n' qubes-core-dom0 qubes-core-admin-addon-whonix
rpm -q --changelog qubes-core-dom0 | head -30
python3 -c 'import qubeswhonix,hashlib;p=qubeswhonix.__file__;print(p, hashlib.sha1(open(p,"rb").read()).hexdigest())'
which git || echo no-git
