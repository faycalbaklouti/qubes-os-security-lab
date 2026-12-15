echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-run -q -p -u root --no-gui sys-net 'ethtool -K eth0 sg off; ethtool -k eth0 | grep -E "^scatter-gather:"; mkdir -p /rw/config/rc.local.d; printf "#!/bin/sh\nethtool -K eth0 sg off\n" > /rw/config/rc.local.d/lab-sg-off.rc; chmod +x /rw/config/rc.local.d/lab-sg-off.rc' < /dev/null
qvm-run -q -p --no-gui a20-relay 'timeout 25 curl -s -o /dev/null -w "a20-relay https: %{http_code} %{time_total}s\n" https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml; echo "curl rc=$?"' < /dev/null
( setsid nohup bash -c 'qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only > /root/adv20/update-check2.log 2>&1; echo "rc=$?" >> /root/adv20/update-check2.log' > /dev/null 2>&1 < /dev/null & )
echo update-check restarted
