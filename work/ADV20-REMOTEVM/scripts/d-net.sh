echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-prefs sys-net | grep -E 'virt_mode|netvm|provides_network|kernel |qrexec_timeout|memory|maxmem|vcpus'
qvm-pci ls 2>&1 | head -12
echo "--- sys-net inside"
qvm-run -q -p -u root --no-gui sys-net 'ip -br a; ip r; for i in $(ls /sys/class/net | grep -v -e lo -e vif); do echo "== $i"; ethtool -k $i 2>/dev/null | grep -E "scatter-gather:|tcp-segmentation-offload:|generic-segmentation"; ethtool -i $i | head -2; done; ls /rw/config/rc.local.d/ 2>/dev/null; timeout 10 curl -s -o /dev/null -w "sys-net https yum.qubes-os.org: %{http_code} %{time_total}s\n" https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml; echo "curl rc=$?"' < /dev/null
echo "--- sys-firewall"
qvm-run -q -p -u root --no-gui sys-firewall 'timeout 15 curl -s -o /dev/null -w "sys-firewall https: %{http_code} %{time_total}s\n" https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml; echo "curl rc=$?"' < /dev/null
echo "--- a20-relay (behind sys-firewall)"
qvm-run -q -p --no-gui a20-relay 'timeout 15 curl -s -o /dev/null -w "relay https: %{http_code} %{time_total}s\n" https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml; echo "curl rc=$?"; timeout 5 bash -c "echo > /dev/tcp/10.0.2.2/22" && echo "host loopback :22 reachable" || echo "host :22 not reachable rc=$?"' < /dev/null
