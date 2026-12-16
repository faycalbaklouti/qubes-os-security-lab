
systemctl stop r32-e2e; sleep 2
for q in r32-sa r32-ws r32-dvm r32-wst; do timeout 120 qvm-shutdown --wait --force $q >/dev/null 2>&1; done
rpm -Uvh --oldpackage --force /var/tmp/r32/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm >/dev/null 2>&1
systemctl restart qubesd; for i in $(seq 60); do qvm-ls >/dev/null 2>&1 && break; sleep 1; done
rpm -q qubes-core-admin-addon-whonix; rpm -V qubes-core-admin-addon-whonix && echo RPMV-CLEAN
timedatectl set-timezone UTC; timedatectl | grep "Time zone"
for q in r32-sa r32-ws r32-dvm r32-wst; do qvm-check -q $q 2>/dev/null && qvm-remove -f $q; done
echo "left: $(qvm-ls --raw-list | grep -c "^r32-")"
B=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-admin-addon-whonix: END (aborted: Xen free memory too low to boot the Whonix clone): stock 4.3.7-1.fc41 restored, rpm -V clean, dom0 timezone UTC, r32-* qubes removed (boot_id $B)" >> /root/e2e/SWAP.log
xl list; xl info | grep free_memory
