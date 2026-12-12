#!/bin/bash
# #195 part B with the X server actually in xserver_t (started through runcon), enforcing Fedora 44 qube
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-sel"; Q=e2e-l2-sel
hdr "qubes-gui-daemon#195 head 987b810bc7aa, part B: X server in xserver_t creates /run/qubes/shm.id.4"
qvm-start -q $Q 2>/dev/null
cd $B; tar -cf - rpms/gdvmmain/qubes-gui-daemon-4*.rpm rpms/gdvmmain/qubes-gui-daemon-selinux*.rpm rpms/gdvm195/qubes-gui-daemon-selinux*.rpm vmextra3/*.rpm vmextra/libconfig-1.8.2-2.fc44.x86_64.rpm | qvm-run -p -u root --no-gui $Q 'mkdir -p /root/s && cd /root/s && tar -xf - && for f in vmextra3/*.rpm vmextra/*.rpm; do rpm -q $(rpm -qp --qf %{NAME} $f) >/dev/null 2>&1 || rpm -Uvh $f 2>&1 | tail -1; done; rpm -Uvh --nodeps rpms/gdvmmain/qubes-gui-daemon-4*.rpm 2>&1 | tail -1; printf "Section \"Device\"\n  Identifier \"d\"\n  Driver \"dummy\"\n  VideoRam 32000\nEndSection\n" > /root/s/dummy.conf; getenforce; rpm -q selinux-policy-targeted qubes-core-agent-selinux xorg-x11-server-Xorg xorg-x11-drv-dummy qubes-gui-daemon'
xcase(){ qvm-run -p -u root --no-gui $Q "rm -f /run/qubes/shm.id.4; T=\$(date '+%H:%M:%S'); (LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so runcon -t xserver_t -- /usr/bin/Xorg :4 -config /root/s/dummy.conf -nolisten tcp -noreset > /tmp/x4.log 2>&1 < /dev/null &); sleep 8
  P=\$(pgrep -f 'Xorg :4' | head -1); echo \"   [$1] X server :4 pid \$P context: \$(cat /proc/\$P/attr/current 2>/dev/null | tr -d '\\0')\"
  echo \"   [$1] /run/qubes/shm.id.4: \$(ls -Z /run/qubes/shm.id.4 2>&1)\"
  echo \"   [$1] AVC denials since \$T: \$(ausearch -m AVC -ts \$T 2>/dev/null | grep -c denied) \$(ausearch -m AVC -ts \$T 2>/dev/null | grep -o 'avc:  denied .*' | cut -c1-200 | sort -u | head -3)\"
  echo \"   [$1] X log: \$(grep -iE 'shmoverride|fatal|error' /tmp/x4.log | head -3 | tr '\\n' ' ' | cut -c1-250)\"
  pkill -f 'Xorg :4'; sleep 1"; }
echo "-- no qubes-gui-daemon module"; xcase "no module"
for b in gdvmmain gdvm195; do
  echo "-- qubes-gui-daemon-selinux from $b"
  qvm-run -p -u root --no-gui $Q "cd /root/s && rpm -Uvh --oldpackage --replacepkgs rpms/$b/qubes-gui-daemon-selinux*.rpm 2>&1 | grep -iE 'fail|error' ; semodule -l | grep -c '^qubes-gui-daemon$' | sed 's/^/   module loaded: /'"
  xcase $b
done
