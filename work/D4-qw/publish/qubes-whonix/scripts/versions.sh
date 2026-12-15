#!/bin/bash
# Lane D4-qw: record versions and KSM state (perf3bm dom0, after the runs)
echo "== dom0"
date -u
echo "hostname $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q xen-hypervisor qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-gui-daemon kernel-latest 2>/dev/null
uname -r
xl info | grep -E 'xen_version|nr_cpus|total_memory'
echo "dom0 KSM: /sys/kernel/mm/ksm/run=$(cat /sys/kernel/mm/ksm/run) pages_sharing=$(cat /sys/kernel/mm/ksm/pages_sharing)"
echo "Xen has no page sharing enabled for these PVH qubes (no mem-sharing / tmem in use)"
qvm-template list --installed | grep -E 'whonix'
for q in e2e-d4qw-gw e2e-d4qw-wsa e2e-d4qw-wsb; do
  echo "== $q: $(qvm-prefs $q template) netvm=$(qvm-prefs $q netvm) provides_network=$(qvm-prefs $q provides_network) virt_mode=$(qvm-prefs $q virt_mode) kernel=$(qvm-prefs $q kernel) ip=$(qvm-prefs $q ip) tags=$(qvm-tags $q | tr '\n' ' ')"
  qvm-run -p --no-gui -u root $q 'cat /etc/whonix_version 2>/dev/null; uname -r; dpkg-query -W -f "\${Package} \${Version}\n" tor onion-grater python3-stem qubes-whonix qubes-core-agent whonix-firewall uwt curl 2>/dev/null'
done
echo "== gateway Tor uplink (lab-only, no sys-net on this host)"
qvm-run -p --no-gui -u root e2e-d4qw-gw 'grep -v "^#" /usr/local/etc/torrc.d/50_user.conf | grep -v "^$"; systemctl is-active d4qw-uplink.socket; grep -c "Bootstrapped 100" /run/tor/log'
cat /etc/qubes/policy.d/29-e2e-d4qw.policy
sha256sum /etc/qubes-rpc/e2e_d4qw.Socks
