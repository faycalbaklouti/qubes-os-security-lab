#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/12-custom-persist.log 2>&1
echo "=== EXP-U51 12-custom-persist $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
while [ ! -f /root/completion-20261212/EXP-U51/logs/82-vmupdate-arms.done ]; do sleep 15; done; echo "(queued: started after 82-vmupdate-arms finished, $(date -u +%T))"
set -u
Q=e2e-exp-u51-cp
qvm-create -t fedora-44-xfce -l red $Q; qvm-prefs $Q netvm ''; qvm-prefs $Q qrexec_timeout 600; qvm-prefs $Q memory 1000; qvm-prefs $Q maxmem 0
qvm-start $Q 2>&1 | tail -1
echo "### the qube sets up three ways to run or keep things across restarts"
timeout 600 qvm-run -p --no-gui -u root $Q 'printf "#!/bin/sh\ntouch /run/u51-rclocal-ran\n" > /rw/config/rc.local; chmod +x /rw/config/rc.local
mkdir -p /rw/config/qubes-bind-dirs.d /rw/bind-dirs/etc/u51; echo "binds+=( /etc/u51 )" > /rw/config/qubes-bind-dirs.d/50_user.conf; mkdir -p /etc/u51; echo kept > /rw/bind-dirs/etc/u51/marker
echo kept > /home/user/u51-home-marker; echo kept > /usr/local/u51-usrlocal-marker; ls -l /rw/config/rc.local /rw/config/qubes-bind-dirs.d/50_user.conf' 2>&1
check() { timeout 600 qvm-run -p --no-gui -u root $Q 'for f in /run/u51-rclocal-ran /etc/u51/marker /home/user/u51-home-marker /usr/local/u51-usrlocal-marker; do [ -e $f ] && echo "present  $f" || echo "absent   $f"; done; findmnt -n -o TARGET,SOURCE /home /usr/local /etc/u51 2>/dev/null' 2>&1; }
restart() { qvm-shutdown --wait $Q; qvm-start $Q 2>&1 | tail -1; }
echo "##### control: restart without custom-persist"; restart; check
echo "##### page: qvm-service -e $Q custom-persist, then restart"; qvm-service -e $Q custom-persist; restart; check
echo "##### page: qvm-features $Q custom-persist.home /home/user (re-enable /home), restart"; qvm-features $Q custom-persist.home /home/user; restart; check
echo "##### custom-persist off again"; qvm-service -D $Q custom-persist; qvm-features -D $Q custom-persist.home; restart; check
qvm-shutdown --wait $Q; qvm-remove -f $Q

echo "=== END 12-custom-persist $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/12-custom-persist.done
