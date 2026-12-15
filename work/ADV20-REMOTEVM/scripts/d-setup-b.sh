mkdir -p /root/adv20
cat > /root/adv20/setup-b.sh <<'EOS'
#!/bin/bash
# ADV20-REMOTEVM lab B (Remote-QubesOS) setup: throwaway qubes only
exec >> /root/adv20/setup-b.log 2>&1
set -x
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-shutdown --wait --timeout 120 sys-whonix
qvm-prefs sys-whonix autostart False
T=fedora-44-xfce
mk() { qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template $T --label red "$1"
  qvm-prefs "$1" memory 500; qvm-prefs "$1" maxmem 500; qvm-prefs "$1" vcpus 1; qvm-prefs "$1" netvm "$2"; }
mk air-relay sys-firewall
mk air-vault ''
mk air-drop ''
# the calling qube of the other Qubes OS, as this system sees it
qvm-check -q a20-work 2>/dev/null || qvm-create --class RemoteVM --label red --property relayvm=air-relay --property transport_rpc=qubesair.SSHProxy a20-work
qvm-prefs a20-work | grep -E 'relayvm|transport_rpc|remote_name|klass'; qvm-tags a20-work list
for q in air-relay air-vault air-drop; do qvm-start --skip-if-running $q; done
qvm-ls --running --raw-data --fields NAME,STATE,MEMORY
echo SETUP_B_DONE $(date -u +%FT%TZ)
EOS
chmod +x /root/adv20/setup-b.sh
setsid nohup /root/adv20/setup-b.sh > /dev/null 2>&1 < /dev/null &
echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-qrexec-dom0 qubes-core-dom0; echo started
