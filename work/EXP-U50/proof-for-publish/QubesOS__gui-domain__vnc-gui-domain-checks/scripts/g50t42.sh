#!/bin/bash
set -u
B=/root/e2e/EXP-U50/gui; GUI=e2e-exp-u50-gui; ATT=e2e-exp-u50-att
GX=$(qvm-prefs $GUI xid); AX=$(qvm-prefs $ATT xid)
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) gui_xid=$GX att_xid=$AX $(date -u +%FT%TZ)"
# Lab assist (not a default rule): lets the driver in the GUI domain start the protocol harness in the test qube.
printf 'qubes.VMShell * %s %s allow\n' $GUI $ATT > /etc/qubes/policy.d/28-e2e-exp-u50-assist.policy
qvm-run -p -u root --no-gui $ATT "cat > /tmp/t42g_guest && chmod 0755 /tmp/t42g_guest && printf '#!/bin/sh\nT42_PEER=$GX exec /tmp/t42g_guest\n' > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && systemctl stop qubes-gui-agent.service && printf '#!/bin/sh\nexit 0\n' > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout && sha256sum /tmp/t42g_guest && echo guest-ready" < $B/t42g_guest
qvm-run -p -u root --no-gui $GUI "mkdir -p /home/user/u50/t42/shots && cat > /home/user/u50/t42/t42_dom0_measure.py" < $B/t42_dom0_measure.py
qvm-run -p -u root --no-gui $GUI "cat > /home/user/u50/t42/t42_crash.py && chown -R user:user /home/user/u50/t42" < $B/t42_crash.py
qvm-run -p -u root --no-gui $GUI "rpm -q qubes-gui-daemon xfwm4; sha256sum /usr/bin/qubes-guid; cd /home/user/u50/t42 && timeout 600 python3 t42_dom0_measure.py $ATT $AX QVM_START_DAEMON 193-guivm /home/user/u50/t42/shots 5" 2>&1 | tee $B/t42-193-guivm.log
qvm-run -p -u root --no-gui $GUI "cd /home/user/u50/t42 && timeout 300 python3 t42_crash.py $ATT $AX /home/user/u50/t42/shots" 2>&1 | tee $B/t42-crash-guivm.log
rm -f /etc/qubes/policy.d/28-e2e-exp-u50-assist.policy
qvm-run -p -u root --no-gui $ATT "umount /etc/qubes-rpc/qubes.SetMonitorLayout; rm -f /tmp/t42g_guest /tmp/t42_guest_icccm /tmp/stub; systemctl start qubes-gui-agent.service; systemctl is-active qubes-gui-agent"
qvm-run -p -u root --no-gui $GUI "pkill -f 'qubes-guid -N $ATT '; sleep 1; rm -f /var/run/qubes/guid-running.$AX; runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority qvm-start-daemon $ATT; sleep 1; pgrep -af 'qubes-guid -N $ATT ' | cut -c1-120"
qvm-run -p -u root --no-gui $GUI "tar -C /home/user/u50/t42 -cf - shots" > $B/t42-shots.tar
ls /etc/qubes/policy.d/ | grep -c e2e-exp-u50-assist || echo "assist rule removed"
