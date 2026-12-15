#!/bin/bash
set -eu
B=/root/e2e/EXP-U50/gui
TPL=e2e-exp-u50-gtpl; GUI=e2e-exp-u50-gui; ATT=e2e-exp-u50-att; VAULT=e2e-exp-u50-vault
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
qvm-check -q $TPL 2>/dev/null || qvm-clone fedora-44-xfce $TPL
qvm-prefs $TPL netvm ''
qvm-start --skip-if-running $TPL
qvm-run -p -u root --no-gui $TPL 'rm -rf /tmp/u50rpms && mkdir /tmp/u50rpms && tar -C /tmp/u50rpms -xf -' < $B/rpms.tar
qvm-run -p -u root --no-gui $TPL 'rpm -K /tmp/u50rpms/*.rpm | grep -vc "digests signatures OK"; dnf -y -q install --disablerepo="*" --setopt=install_weak_deps=False /tmp/u50rpms/*.rpm; rpm -q qubes-vm-guivm qubes-gui-daemon qubes-gui-vnc x11vnc xfce4-screensaver qubes-core-admin-client qubes-core-qrexec'
qvm-run -p -u root --no-gui $TPL 'mkdir -p /etc/lightdm/lightdm.conf.d /etc/systemd/system/lightdm.service.d
printf "[Seat:*]\nautologin-user=user\nautologin-session=xfce\n" > /etc/lightdm/lightdm.conf.d/50-test-autologin.conf
printf "[Unit]\nConditionPathExists=/var/run/qubes-service/lightdm\n[Install]\nWantedBy=multi-user.target\n" > /etc/systemd/system/lightdm.service.d/qubes.conf
getent group autologin >/dev/null || groupadd -r autologin; usermod -aG autologin user
systemctl enable lightdm 2>&1 | tail -1; ls /usr/share/xsessions/; ls -l /usr/bin/X; ls /etc/xdg/autostart | grep -E "qvm-start|policy-agent|screensaver|qui"'
qvm-shutdown --wait $TPL
qvm-check -q $GUI 2>/dev/null || qvm-create --class AppVM --template $TPL --label black $GUI
qvm-prefs $GUI netvm ''; qvm-prefs $GUI audiovm ''; qvm-prefs $GUI guivm ''
qvm-prefs $GUI memory 1500; qvm-prefs $GUI maxmem 3000
for s in lightdm guivm guivm-vnc; do qvm-service $GUI $s on; done
qvm-shutdown --wait $ATT $VAULT 2>/dev/null || true
for n in $ATT $VAULT; do qvm-prefs $n guivm $GUI; done
qubes-policy-lint $B/29-e2e-exp-u50-gui.policy || { echo "policy lint failed, not installing"; exit 1; }
install -m 664 $B/29-e2e-exp-u50-gui.policy /etc/qubes/policy.d/29-e2e-exp-u50-gui.policy
qvm-start $GUI
for n in $GUI $ATT $VAULT; do echo "$n: label=$(qvm-prefs $n label) guivm=$(qvm-prefs $n guivm) tags=$(qvm-tags $n list | tr '\n' ' ') services=$(qvm-service $n | tr '\n' ' ')"; done
echo "gui xid $(qvm-prefs $GUI xid)"
