echo "### 05-start-zfs-install $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

mkdir -p /root/exp-u49/logs
cat > /root/exp-u49/run/zfs-install-job.sh <<'EOF'
#!/bin/bash
exec > /root/exp-u49/logs/zfs-install.log 2>&1 < /dev/null
echo "start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
qvm-start --skip-if-running sys-firewall
for i in $(seq 1 10); do
  code=$(timeout 90 qvm-run -p sys-firewall 'curl -s -o /dev/null -w "%{http_code}" --max-time 60 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>/dev/null)
  echo "net check $i: $code"
  [ "$code" = 200 ] && break
  sleep 10
done
qubes-dom0-update -y zfs zfs-dkms
echo "INSTALL_RC=$?"
date -u +%FT%TZ
rpm -q zfs zfs-dkms libzfs7 libzpool7 libnvpair3 libuutil3 dkms
dkms status
echo INSTALL_DONE
EOF
chmod +x /root/exp-u49/run/zfs-install-job.sh
setsid nohup /root/exp-u49/run/zfs-install-job.sh > /dev/null 2>&1 < /dev/null &
echo "job started"
xl list

