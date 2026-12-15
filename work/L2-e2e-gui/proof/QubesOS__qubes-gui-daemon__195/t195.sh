#!/bin/bash
# #195 selinux module: (A) dom0 install of qubes-gui-daemon-selinux, (B) SELinux-enforcing Fedora 44 qube: X server (xserver_t) with shmoverride creating /run/qubes/shm.id.4
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-sel"
Q=e2e-l2-sel
hdr "qubes-gui-daemon#195 head 987b810bc7aa"
echo; echo "######## (A) dom0: install qubes-gui-daemon-selinux (dom0 SELinux state: $(getenforce 2>/dev/null || echo n/a); selinux-policy: $(rpm -q selinux-policy-targeted))"
for b in stock gdmain gd195; do
  f=$(ls $B/$( [ $b = stock ] && echo stock || echo rpms/$b )/qubes-gui-daemon-selinux-*.rpm)
  echo "-- $b: rpm -Uvh --oldpackage --replacepkgs $(basename $f)"
  rpm -Uvh --oldpackage --replacepkgs $f 2>&1 | sed 's/^/   /'
  echo "   module in the targeted store: $(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$') (semodule -l | grep qubes-gui-daemon)"
done
echo "-- restore stock selinux subpackage"; rpm -Uvh --oldpackage --replacepkgs $B/stock/qubes-gui-daemon-selinux-*.rpm >/dev/null 2>&1; bash $B/pkg.sh check stock '^qubes-gui-daemon-selinux$'; rpm -V qubes-gui-daemon-selinux && echo "   rpm -V clean"
echo; echo "######## (B) enforcing qube $Q (fedora-44-xfce, qubes-misc module from qubes-core-agent-selinux)"
qvm-start -q $Q 2>/dev/null
cd $B; tar -cf - rpms/gdvmmain/qubes-gui-daemon-4*.rpm rpms/gdvmmain/qubes-gui-daemon-selinux*.rpm rpms/gdvm195/qubes-gui-daemon-4*.rpm rpms/gdvm195/qubes-gui-daemon-selinux*.rpm vmextra3/*.rpm vmextra/libconfig-1.8.2-2.fc44.x86_64.rpm | qvm-run -p -u root --no-gui $Q 'mkdir -p /root/s && cd /root/s && tar -xf - && rpm -Uvh vmextra3/*.rpm vmextra/*.rpm 2>&1 | tail -1'
qvm-run -p -u root --no-gui $Q 'cat > /root/s/dummy.conf <<EOC
Section "Device"
  Identifier "d"
  Driver "dummy"
  VideoRam 32000
EndSection
EOC
getenforce; rpm -q selinux-policy-targeted qubes-core-agent-selinux xorg-x11-server-Xorg xorg-x11-drv-dummy; semodule -l | grep -E "^qubes"'
xcase(){ # $1 label
  qvm-run -p -u root --no-gui $Q "rm -f /run/qubes/shm.id.4; T=\$(date '+%H:%M:%S'); (LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so /usr/libexec/Xorg :4 -config /root/s/dummy.conf -nolisten tcp -noreset > /tmp/x4.log 2>&1 &) ; sleep 6;
    echo \"   [$1] X server :4 context: \$(ps -eZ | grep 'Xorg' | grep -v grep | awk '\$NF==\"Xorg\"' | tail -1 | awk '{print \$1}')\";
    echo \"   [$1] /run/qubes/shm.id.4: \$(ls -Z /run/qubes/shm.id.4 2>&1)\";
    echo \"   [$1] shmoverride/X log: \$(grep -iE 'shm|privcmd|xc_|error' /tmp/x4.log | head -3 | tr '\n' ' ')\";
    echo \"   [$1] AVC denials for xserver_t since \$T: \$(ausearch -m AVC -ts \$T 2>/dev/null | grep -c 'scontext=.*xserver_t') \$(ausearch -m AVC -ts \$T 2>/dev/null | grep -o 'avc:  denied .*tclass=[a-z_]*' | sort -u | head -2 | cut -c1-200)\";
    pkill -f 'Xorg :4'; sleep 1"
}
echo "-- (B1) gui-daemon main build, no selinux module installed yet"
qvm-run -p -u root --no-gui $Q 'cd /root/s && rpm -Uvh --nodeps rpms/gdvmmain/qubes-gui-daemon-4*.rpm 2>&1 | tail -1; echo "   (--nodeps: qubes-notification-daemon is not needed for this check)"'
xcase "no module"
for b in gdvmmain gdvm195; do
  echo "-- (B2) qubes-gui-daemon-selinux from $b"
  qvm-run -p -u root --no-gui $Q "cd /root/s && rpm -Uvh --oldpackage --replacepkgs rpms/$b/qubes-gui-daemon-selinux*.rpm 2>&1 | sed 's/^/   /'; semodule -l | grep -c '^qubes-gui-daemon$' | sed 's/^/   module loaded: /'; sesearch -T -s xserver_t -t qubes_var_run_t -c file 2>/dev/null | sed 's/^/   sesearch: /'"
  xcase "$b"
done
qvm-shutdown --wait $Q; echo "$Q shut down (non-persistent root discarded)"
