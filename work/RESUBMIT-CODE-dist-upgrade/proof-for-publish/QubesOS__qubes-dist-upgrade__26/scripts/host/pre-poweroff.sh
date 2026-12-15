#!/bin/bash
# Host side, first KVM host: last steps in the lab's dom0 before the reboot that follows stage 3.
set -u
W=/lab; B=$W/bin
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
timeout 300 $B/push-file.py lab-upgrade $W/dom0/finalize-cases.sh /root/t/finalize-cases.sh
sha256sum $W/dom0/finalize-cases.sh
cat > /tmp/lab-upgrade-d0-q.sh <<'EOF_D0_3K'
cd /root/t && chmod +x finalize-cases.sh
# Lab transport only: keep the root console on hvc1 across the upgrade's preset run.
mkdir -p /etc/systemd/system/getty.target.d
printf '[Unit]\nWants=serial-getty@hvc1.service\n' > /etc/systemd/system/getty.target.d/lab-transport.conf
cat /etc/systemd/system/getty.target.d/lab-transport.conf
systemctl is-enabled serial-getty@hvc1.service
sha256sum /root/t/*.sh /root/t/*.py /root/t/qube-rc.local /root/t/*.rpm /root/t/*.img | sed 's#/root/t/##'
EOF_D0_3K
timeout 100 $B/d0.py lab-upgrade 60 /tmp/lab-upgrade-d0-q.sh; echo "[d0 rc=$?]"; rm -f /tmp/lab-upgrade-d0-q.sh
timeout 900 $B/d0.py lab-upgrade 600 --get /root/t/run/s123.clean $W/logs/lab-upgrade-s123-upgrade-output.txt; echo "[get rc=$?]"
ls -la $W/logs/lab-upgrade-s123-upgrade-output.txt; sha256sum $W/logs/lab-upgrade-s123-upgrade-output.txt
echo "## local copies"; cd $W/dom0 && sha256sum *.sh *.py qube-rc.local *.rpm
echo PRE_POWEROFF_DONE
