#!/bin/bash
echo "### 01-net-and-update $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
rpm -q qubes-core-dom0 qubes-core-dom0-linux kernel xen-hypervisor systemd-udev lvm2 util-linux
qubes-prefs updatevm; qubes-prefs default_netvm
qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE | column -t -s'|'
qvm-prefs sys-net virt_mode pvh
for q in sys-net sys-firewall; do qvm-prefs $q qrexec_timeout 600; done
for q in sys-usb sys-whonix; do qvm-check -q $q 2>/dev/null && qvm-prefs $q autostart False; done
qvm-start --skip-if-running sys-firewall
qvm-run -u root -p sys-net 'mkdir -p /rw/config/rc.local.d; printf "#!/bin/sh\nethtool -K eth0 sg off\n" > /rw/config/rc.local.d/lab-e1000e-sg-off.rc; chmod +x /rw/config/rc.local.d/lab-e1000e-sg-off.rc; ethtool -K eth0 sg off; ethtool -k eth0 | grep "^scatter-gather:"'
for i in $(seq 1 10); do
  code=$(timeout 90 qvm-run -p sys-firewall 'curl -s -o /dev/null -w "%{http_code}" --max-time 60 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>/dev/null)
  echo "net check $i: $code"
  [ "$code" = 200 ] && break
  sleep 10
done
cat > /root/exp-u49-ver/run/update-job.sh <<'EOF'
#!/bin/bash
exec > /root/exp-u49-ver/logs/dom0-update.log 2>&1 < /dev/null
echo "start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing
echo "UPDATE_RC=$?"
date -u +%FT%TZ
rpm -q kernel kernel-devel qubes-core-dom0 qubes-core-dom0-linux systemd-udev xen-hypervisor
echo UPDATE_DONE
EOF
chmod +x /root/exp-u49-ver/run/update-job.sh
setsid nohup /root/exp-u49-ver/run/update-job.sh > /dev/null 2>&1 < /dev/null &
echo "update job started pid $!"
