echo "### 04-post-reboot-start-zfs-install $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

uname -r; xl info | grep -E "xen_version|free_memory"; xl list
lsblk -d -o NAME,SIZE,SERIAL,TYPE | grep -v loop
for i in $(seq 1 30); do qvm-check --running sys-net >/dev/null 2>&1 && qvm-check --running sys-firewall >/dev/null 2>&1 && break; sleep 5; done
qvm-run -u root -p sys-net 'mkdir -p /rw/config/rc.local.d; printf "#!/bin/sh\nethtool -K eth0 sg off\n" > /rw/config/rc.local.d/lab-e1000e-sg-off.rc; chmod +x /rw/config/rc.local.d/lab-e1000e-sg-off.rc; ethtool -K eth0 sg off; ethtool -k eth0 | grep "^scatter-gather:"'
timeout 90 qvm-run -p sys-firewall 'curl -s -o /dev/null -w "%{http_code}\n" --max-time 60 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>&1 | tail -1
mkdir -p /root/exp-u49/logs
nohup sh -c 'date -u +%FT%TZ; qubes-dom0-update -y zfs zfs-dkms; echo "INSTALL_RC=$?"; date -u +%FT%TZ; rpm -q zfs zfs-dkms libzfs7 dkms; dkms status; echo INSTALL_DONE' > /root/exp-u49/logs/zfs-install.log 2>&1 < /dev/null &
echo started pid $!

