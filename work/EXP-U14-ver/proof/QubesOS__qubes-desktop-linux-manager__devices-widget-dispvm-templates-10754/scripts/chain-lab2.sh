#!/bin/bash
# chain-lab2.sh: second lab: desktop session, one backend qube with a loop device, then the
# tray-menu steps of qubes-issues#10754 on the official 4.3.24 and 4.3.26 packages (lane EXP-U14-ver)
D=/root/completion-20261212/EXP-U14-ver; U=/home/user/exp-u14-ver; O=$D/official
mkdir -p $D /etc/lightdm/lightdm.conf.d /home/user/exp-u14-ver-shots; chown user:user /home/user/exp-u14-ver-shots
{
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; uname -r; xl info | grep -E "xen_version|xen_extra"
rpm -q qubes-desktop-linux-manager qubes-manager qubes-core-dom0 python3-qubesadmin
rpm -V qubes-desktop-linux-manager && echo "rpm -V qubes-desktop-linux-manager: no differences"
cat > /etc/lightdm/lightdm.conf.d/50-e2e-exp-u14-ver-autologin.conf <<'EOF'
# lab-only (lane EXP-U14-ver): autologin so GUI tests run in a real XFCE session
[Seat:*]
autologin-user=user
autologin-session=xfce
EOF
systemctl restart lightdm
cat > $D/u.sh <<'EOF'
#!/bin/bash
# run a command inside the user's XFCE session (lab lane EXP-U14-ver)
exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user "$@"
EOF
chmod +x $D/u.sh
qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 e2e-u14-back
qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 e2e-u14-a
qvm-start e2e-u14-back
qvm-run -u root -p e2e-u14-back 'truncate -s 16M /tmp/d1.img; losetup /dev/loop0 /tmp/d1.img; losetup -a' < /dev/null
sleep 20
# lab-only: no blanking, no locker during GUI tests
$D/u.sh xset s off; $D/u.sh xset s noblank; $D/u.sh xset -dpms
$D/u.sh xfconf-query -c xfce4-screensaver -p /saver/enabled -n -t bool -s false
$D/u.sh xfconf-query -c xfce4-screensaver -p /lock/enabled -n -t bool -s false
$D/u.sh xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/dpms-enabled -n -t bool -s false
$D/u.sh xdotool mousemove 640 400 mousemove 660 420 key shift
loginctl list-sessions --no-legend; pgrep -af "/usr/bin/qui-devices" | cut -c1-70
qvm-device block list
} > $D/setup2.log 2>&1
echo SETUP > $D/chain-lab2.stage
{ for r in $O/qubes-desktop-linux-manager-*.rpm; do echo "\$ rpm -K $(basename $r)"; rpm -K $r | sed 's/^.*\//  /'; sha256sum $r | sed 's/ .*\// /'; done
  echo "\$ rpm -Uvh --oldpackage qubes-desktop-linux-manager-4.3.24-1.fc41.noarch.rpm"; rpm -Uvh --oldpackage $O/qubes-desktop-linux-manager-4.3.24-1.fc41.noarch.rpm 2>&1 | grep -v "^$" | tail -5
  echo "$(date -u +%FT%TZ) EXP-U14-ver installed: qubes-desktop-linux-manager-4.3.24-1.fc41.noarch.rpm (official)" >> $D/SWAP.log
  bash $U/tray10754.sh 4.3.24
} > $D/tray10754-4.3.24.log 2>&1
echo OLD > $D/chain-lab2.stage
{ echo "\$ rpm -Uvh --oldpackage qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm"; rpm -Uvh --oldpackage $O/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm 2>&1 | grep -v "^$" | tail -5
  echo "$(date -u +%FT%TZ) EXP-U14-ver installed: qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm (official, restored)" >> $D/SWAP.log
  bash $U/tray10754.sh 4.3.26
  echo "\$ rpm -V qubes-desktop-linux-manager"; rpm -V qubes-desktop-linux-manager && echo "  (no differences)"
} > $D/tray10754-4.3.26.log 2>&1
echo DONE > $D/chain-lab2.stage
