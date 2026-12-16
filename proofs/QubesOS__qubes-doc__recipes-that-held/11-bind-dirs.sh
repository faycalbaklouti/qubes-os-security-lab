#!/bin/bash
exec 2>&1
echo "=== 11-bind-dirs $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested Qubes OS 4.3.2 lab, KSM on at L0)"

set -u
Q=test-bind
qvm-create -t fedora-44-xfce -l red $Q; qvm-prefs $Q netvm ''; qvm-prefs $Q maxmem 0; qvm-prefs $Q memory 800
qvm-start $Q
echo "### page steps 1-5, in the app qube, as written (binds /var/lib/tor and /etc/tor/torrc)"
qvm-run -p -u root $Q 'set -x; mkdir -p /rw/config/qubes-bind-dirs.d; touch /rw/config/qubes-bind-dirs.d/50_user.conf; echo "binds+=( '"'"'/var/lib/tor'"'"' )" >> /rw/config/qubes-bind-dirs.d/50_user.conf; echo "binds+=( '"'"'/etc/tor/torrc'"'"' )" >> /rw/config/qubes-bind-dirs.d/50_user.conf; cat /rw/config/qubes-bind-dirs.d/50_user.conf; ls -ld /var/lib/tor /etc/tor/torrc 2>&1; mkdir -p /rw/bind-dirs/var/lib/tor; ls -la /rw/bind-dirs'
qvm-shutdown --wait $Q; qvm-start $Q
echo "### after reboot: mounts and persistence"
qvm-run -p -u root $Q 'findmnt -n -o TARGET,SOURCE | grep -E "var/lib/tor|torrc" ; echo persist-test > /var/lib/tor/test-file; ls -la /rw/bind-dirs/var/lib/tor; ls -la /rw/bind-dirs/etc/tor 2>&1'
qvm-shutdown --wait $Q; qvm-start $Q
qvm-run -p -u root $Q 'echo "after second reboot:"; cat /var/lib/tor/test-file 2>&1; ls -la /etc/tor 2>&1 | head'
echo "### boundary check: an app qube persisting a template path that runs at boot (custom unit via bind-dirs)"
qvm-run -p -u root $Q 'echo "binds+=( '"'"'/etc/systemd/system/multi-user.target.wants'"'"' )" >> /rw/config/qubes-bind-dirs.d/50_user.conf; cat /rw/config/qubes-bind-dirs.d/50_user.conf'
qvm-shutdown --wait $Q; qvm-start $Q
qvm-run -p -u root $Q 'printf "[Unit]\nDescription=test marker\n[Service]\nType=oneshot\nExecStart=/bin/sh -c \"echo bind-dirs-persisted-unit-ran > /run/test-unit\"\n[Install]\nWantedBy=multi-user.target\n" > /rw/test.service; ln -sf /rw/test.service /etc/systemd/system/multi-user.target.wants/test.service; ls -la /rw/bind-dirs/etc/systemd/system/multi-user.target.wants/ | tail -3'
qvm-shutdown --wait $Q; qvm-start $Q
qvm-run -p -u root $Q 'cat /run/test-unit 2>&1; systemctl is-enabled test.service 2>&1 | head -2'
echo "### the same with the custom-persist service (page section) enabled from dom0"
qvm-shutdown --wait $Q; qvm-service -e $Q custom-persist; qvm-start $Q
qvm-run -p -u root $Q 'cat /run/test-unit 2>&1; findmnt -n -o TARGET | grep -E "var/lib/tor|multi-user" ; ls /rw/config/qubes-bind-dirs.d/; echo "home persistent?"; findmnt -n /home -o SOURCE,FSTYPE'
echo "### custom-persist dir from dom0 (page example)"; qvm-shutdown --wait $Q; qvm-features $Q custom-persist.downloads dir:user:user:0755:/home/user/Downloads; qvm-start $Q
qvm-run -p -u root $Q 'findmnt -n /home/user/Downloads -o TARGET,SOURCE; stat -c "%U:%G %a %n" /rw/bind-dirs/home/user/Downloads'
qvm-shutdown --wait $Q

