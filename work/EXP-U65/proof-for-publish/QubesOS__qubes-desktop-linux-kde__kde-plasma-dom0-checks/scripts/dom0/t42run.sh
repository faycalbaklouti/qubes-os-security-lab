#!/bin/bash
# qubes-gui-daemon#193 sequence on KWin (lab-assisted: root in the test qube stops its GUI agent and runs the protocol harness).
set -u
B=/root/completion-20261212/EXP-U65/prompt
O=/root/completion-20261212/EXP-U65/t42-kwin
ATT=untrusted
mkdir -p $O/shots; chown -R user:user $O
XID=$(qvm-prefs $ATT xid)
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) att_xid=$XID"
rpm -q qubes-gui-daemon kwin-x11; sha256sum /usr/bin/qubes-guid
qvm-run -p -u root --no-gui $ATT "cat > /tmp/t42g_guest && chmod 0755 /tmp/t42g_guest && printf '#!/bin/sh\nexec /tmp/t42g_guest\n' > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && systemctl stop qubes-gui-agent.service && printf '#!/bin/sh\nexit 0\n' > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout && sha256sum /tmp/t42g_guest && echo guest-ready" < $B/t42g_guest
cp $B/t42_measure_kwin.py /var/tmp/u65/ && chown user:user /var/tmp/u65/t42_measure_kwin.py
cd /var/tmp/u65 && timeout 900 python3 t42_measure_kwin.py $ATT $XID QVM_START_DAEMON 193-kwin $O/shots 5 2>&1 | tee $O/t42-193-kwin.log
qvm-run -p -u root --no-gui $ATT "umount /etc/qubes-rpc/qubes.SetMonitorLayout; rm -f /tmp/t42g_guest /tmp/t42_guest_icccm /tmp/stub; systemctl start qubes-gui-agent.service; systemctl is-active qubes-gui-agent"
pkill -f "qubes-guid -N $ATT " ; sleep 1; rm -f /var/run/qubes/guid-running.$XID
cd /tmp && runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority /usr/bin/qvm-start-daemon --kde $ATT; sleep 1
pgrep -af "qubes-guid -N $ATT " | cut -c1-200
echo "T42_DONE $(date -u +%FT%TZ)"
