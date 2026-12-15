set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=U2-install-patched-again-and-start-stage456"
echo "## stage 3 distro-sync replaced the patched package with the R4.3 repository build:"; rpm -q qubes-dist-upgrade
sha256sum /root/u25/qubes-dist-upgrade-4.2.5-1.1.u25.fc41.noarch.rpm
rpm -Uvh /root/u25/qubes-dist-upgrade-4.2.5-1.1.u25.fc41.noarch.rpm 2>&1 | tail -2
rpm -q qubes-dist-upgrade; rpm -V qubes-dist-upgrade && echo "rpm -V clean"
grep -n 'import_lvm_devices' /usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
echo "## running before stage 4-6: $(qvm-ls --running --raw-list | paste -sd' ')"
cat > /root/u25/upg2-stage456.sh <<'EOF'
#!/bin/bash
exec > /root/u25/upg2-stage456.out 2>&1
echo "start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qubes-dist-upgrade --releasever=4.3 --all-post-reboot --assumeyes < /dev/null
rc=$?
echo "stage456 rc=$rc $(date -u +%FT%TZ)"
echo $rc > /root/u25/upg2-stage456.rc
EOF
chmod +x /root/u25/upg2-stage456.sh; rm -f /root/u25/upg2-stage456.rc
systemd-run --unit=u25-upg2-456 --collect /root/u25/upg2-stage456.sh
sleep 3; systemctl is-active u25-upg2-456
