#!/bin/bash
# r44-audit regression run of qubes-gui-daemon#193 on the R4.4 development lab (installed qubes-gui-daemon, main here),
# adapted from the L2 t193.sh: the t42 guest harness speaks the GUI protocol in a throwaway qube (its GUI agent
# stopped, standing in for a compromised qube); t42_dom0_measure.py starts qubes-guid through qvm-start-daemon and
# measures whether xfwm4-managed windows end up override-redirect over their frame. Needs the lab user logged in.
K=/root/completion-20261212/r44-audit/193; S=$K/shots; mkdir -p $S
exec > >(tee $K/t193-r44.log) 2>&1
VM=test-app
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (nested lab r44, KSM on at L0)"
rpm -q qubes-gui-daemon qubes-gui-dom0 xfwm4 xorg-x11-server-Xorg python3-xlib; sha256sum /usr/bin/qubes-guid
qvm-check -q $VM 2>/dev/null || qvm-create -q -t fedora-44-xfce -l red --prop netvm= --prop memory=800 --prop maxmem=800 $VM
qvm-start --skip-if-running $VM; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D"
sha256sum $K/t42_guest_icccm $K/t42_dom0_measure.py
qvm-run -p -u root --no-gui $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && systemctl stop qubes-gui-agent.service && printf "#!/bin/sh\nexit 0\n" > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout && echo guest-ready' < $K/t42_guest_icccm
echo; echo "######## installed build (R4.4 stock)"
python3 $K/t42_dom0_measure.py $VM $D QVM_START_DAEMON 193-r44stock $S 5 2>&1 | grep -vE '^\s*$'
echo; echo "######## regression: the qube's normal GUI agent, a normal xterm must be managed (framed, not override-redirect)"
pkill -f "qubes-guid -N $VM " ; sleep 1
qvm-run -p -u root --no-gui $VM 'umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; systemctl is-active qubes-gui-agent'
runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority /usr/bin/qvm-start-daemon $VM; sleep 5
pgrep -af "qubes-guid -N $VM" | cut -c1-120
qvm-run -q $VM 'xterm -geometry 70x12+150+150 -title L2E-193-regress -e "echo normal managed window; sleep 90"' & sleep 25
DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority python3 - <<'PY'
from Xlib import display
d = display.Display(); root = d.screen().root
def walk(w):
    for c in w.query_tree().children:
        try:
            name = c.get_wm_name()
        except Exception:
            name = None
        if name and "L2E-193-regress" in str(name):
            a = c.get_attributes(); parent = c.query_tree().parent
            print("xterm window %s name=%r override_redirect=%d map_state=%d reparented_by_wm=%s" % (hex(c.id), name, a.override_redirect, a.map_state, parent.id != root.id))
        walk(c)
walk(root)
PY
touch $K/REGRESSION-WINDOW-UP; sleep 20
wait
qvm-kill $VM >/dev/null 2>&1; sleep 3; qvm-remove -f $VM >/dev/null 2>&1
echo "== done $(date -u +%FT%TZ); qube removed: $(qvm-check $VM >/dev/null 2>&1 && echo no || echo yes)"
