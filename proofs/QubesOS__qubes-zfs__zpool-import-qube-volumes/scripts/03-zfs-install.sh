#!/bin/bash
echo "### 03-zfs-install $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
mkdir -p /root/zfs-test/run /root/zfs-test/logs
rpm -q kernel kernel-devel qubes-core-dom0 qubes-core-dom0-linux systemd-udev xen-hypervisor util-linux-core
qvm-start --skip-if-running sys-firewall
qvm-run -u root -p sys-net 'ethtool -K eth0 sg off; ethtool -k eth0 | grep "^scatter-gather:"'
for i in $(seq 1 10); do
  code=$(timeout 90 qvm-run -p sys-firewall 'curl -s -o /dev/null -w "%{http_code}" --max-time 60 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>/dev/null)
  echo "net check $i: $code"
  [ "$code" = 200 ] && break
  sleep 10
done
cat > /root/zfs-test/run/zfs-install-job.sh <<'EOF'
#!/bin/bash
exec > /root/zfs-test/logs/zfs-install.log 2>&1 < /dev/null
echo "start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing zfs zfs-dkms
echo "INSTALL_RC=$?"
date -u +%FT%TZ
rpm -q zfs zfs-dkms zfs-dracut libzfs7 libzpool7 libnvpair3 dkms kernel-devel
dkms status
modprobe zfs && echo "MODPROBE_OK $(cat /sys/module/zfs/version)"
echo INSTALL_DONE
EOF
chmod +x /root/zfs-test/run/zfs-install-job.sh
setsid nohup /root/zfs-test/run/zfs-install-job.sh > /dev/null 2>&1 < /dev/null &
echo "zfs install job started pid $!"
