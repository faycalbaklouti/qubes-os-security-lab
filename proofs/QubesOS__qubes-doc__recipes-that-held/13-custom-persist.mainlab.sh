set -u
echo "=== 13-custom-persist $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) (shared nested lab, KSM on at L0)"
set -u
Q=test-cp
qvm-create -t fedora-44-xfce -l red $Q; qvm-prefs $Q netvm ''; qvm-prefs $Q qrexec_timeout 900; qvm-prefs $Q memory 1000; qvm-prefs $Q maxmem 0
timeout 1200 qvm-start $Q 2>&1 | tail -1
echo "### the qube sets up three ways to run or keep things across restarts"
timeout 900 qvm-run -p --no-gui -u root $Q 'printf "#!/bin/sh\ntouch /run/test-rclocal-ran\n" > /rw/config/rc.local; chmod +x /rw/config/rc.local
mkdir -p /rw/config/qubes-bind-dirs.d /rw/bind-dirs/etc/test; echo "binds+=( /etc/test )" > /rw/config/qubes-bind-dirs.d/50_user.conf; echo kept > /rw/bind-dirs/etc/test/marker
echo kept > /home/user/test-home-marker; echo kept > /usr/local/test-usrlocal-marker; ls -l /rw/config/rc.local /rw/config/qubes-bind-dirs.d/50_user.conf' 2>&1
check() { timeout 900 qvm-run -p --no-gui -u root $Q 'for f in /run/test-rclocal-ran /etc/test/marker /home/user/test-home-marker /usr/local/test-usrlocal-marker; do [ -e $f ] && echo "present  $f" || echo "absent   $f"; done; findmnt -n -o TARGET,SOURCE /home /usr/local /etc/test 2>/dev/null' 2>&1; }
restart() { qvm-shutdown --wait --timeout 600 $Q; timeout 1200 qvm-start $Q 2>&1 | tail -1; }
echo "##### control: restart without custom-persist"; restart; check
echo "##### page: qvm-service -e $Q custom-persist, then restart"; qvm-service -e $Q custom-persist; restart; check
qvm-shutdown --wait --timeout 600 $Q; qvm-remove -f $Q

echo "=== END 13-custom-persist $(date -u +%FT%TZ)"
