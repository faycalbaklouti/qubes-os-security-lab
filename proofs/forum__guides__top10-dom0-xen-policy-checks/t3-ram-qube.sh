#!/bin/bash
# forum-guides T3: guide 21532 "Really disposable (RAM based) qubes", first script, run verbatim as the dom0 user.
# Harness only: notify-send is stubbed (no desktop session over ssh) and /run/user/1000 is created (no login session).
set -u
L=/root/completion-20261212/forum-guides/t3; mkdir -p $L/stub
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
printf '#!/bin/sh\nexit 0\n' > $L/stub/notify-send; chmod 755 $L/stub/notify-send; chmod 755 $L $L/stub /root /root/completion-20261212 /root/completion-20261212/forum-guides
install -d -o user -g user -m 700 /run/user/1000
install -D -o user -g user -m 755 $L/ram-qube.sh /home/user/bin/ram-qube
sha256sum /home/user/bin/ram-qube
echo '### before'; swapon --show; free -m | head -2; qvm-pool list
sudo -u user -H env PATH=$L/stub:/usr/local/bin:/usr/bin:/bin bash /home/user/bin/ram-qube -p template=default-dvm -p qrexec_timeout=600 -c 'sleep 240' > $L/ram-qube.out 2>&1 &
SPID=$!
Q=""
for i in $(seq 1 150); do Q=$(qvm-ls --raw-data --fields NAME,STATE | awk -F'|' '/^rdisp[0-9]+\|Running/ {print $1}'); [ -n "$Q" ] && break; sleep 2; done
echo "### RAM qube running: [$Q] after $((i*2))s"
TD=/home/user/tmp/$Q
echo '### dom0 swap while it runs:'; swapon --show; echo "(swapon lines: $(swapon --show --noheadings | wc -l))"
echo '### pool mount:'; findmnt -T "$TD" -o TARGET,FSTYPE,OPTIONS; stat -c 'mode=%a owner=%U' "$TD"
echo '### pool and volumes:'; qvm-pool info ram_pool_$Q | grep -E 'driver|dir_path|ephemeral|size|usage'; for v in root private volatile; do echo "$v: pool=$(qvm-volume info $Q:$v pool) rw=$(qvm-volume info $Q:$v rw) size=$(qvm-volume info $Q:$v size)"; done
echo '### log files replaced by /dev/null symlinks:'; ls -la /var/log/qubes/guid.$Q.log /var/log/qubes/qrexec.$Q.log /var/log/qubes/qubesdb.$Q.log /var/log/libvirt/libxl/$Q.log /var/log/xen/console/guest-$Q.log 2>&1
echo '### qube writes 1500 MiB to its private volume (pool is a 1G tmpfs in dom0 RAM):'
B=$(free -m | awk '/^Mem:/ {print $5}')
qvm-run -p $Q 'dd if=/dev/zero of=/home/user/fill bs=1M count=1500 2>&1 | tail -1; df -m /home/user | tail -1' 2>&1 | tail -3
A=$(free -m | awk '/^Mem:/ {print $5}')
echo "dom0 shared (tmpfs) memory before=${B}MiB after=${A}MiB"; df -m "$TD" | tail -1
wait $SPID; echo "### script exit $?"; tail -5 $L/ram-qube.out
echo '### after the script cleaned up:'; swapon --show; echo "(swapon lines: $(swapon --show --noheadings | wc -l))"
qvm-check $Q 2>&1; qvm-pool list | grep -c ram_pool_ ; findmnt -T /home/user/tmp 2>&1 | tail -1
echo '### restore swap (lab only)'; swapon -a; systemctl start dev-zram0.swap 2>/dev/null; swapon --show
