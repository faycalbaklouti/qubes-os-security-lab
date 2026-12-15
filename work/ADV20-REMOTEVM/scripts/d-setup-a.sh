mkdir -p /root/adv20
cat > /root/adv20/setup-a.sh <<'EOS'
#!/bin/bash
# ADV20-REMOTEVM lab A (Local-QubesOS) setup: throwaway qubes only
exec >> /root/adv20/setup-a.log 2>&1
set -x
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-shutdown --wait --timeout 120 sys-whonix
qvm-prefs sys-whonix autostart False
T=fedora-44-xfce
mk() { # name netvm
  qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template $T --label red "$1"
  qvm-prefs "$1" memory 500; qvm-prefs "$1" maxmem 500; qvm-prefs "$1" vcpus 1
  qvm-prefs "$1" netvm "$2"
}
mk a20-work ''
mk a20-relay sys-firewall
mk a20-vault ''
mk a20-drop ''
mk a20-dvm ''
qvm-prefs a20-dvm template_for_dispvms True
qvm-features a20-dvm appmenus-dispvm 1
qvm-prefs a20-work default_dispvm a20-dvm
# RemoteVMs, loopback transport as in upstream's TC_10_RemoteVM test (test.Relay)
for r in a20-vault-remote a20-drop-remote a20-work-remote; do
  qvm-check -q $r 2>/dev/null || qvm-create --class RemoteVM --label red --property relayvm=a20-relay --property transport_rpc=test.Relay $r
done
# RemoteVMs for the documented SSH transport to the second Qubes OS
for r in air-vault air-drop; do
  qvm-check -q $r 2>/dev/null || qvm-create --class RemoteVM --label red --property relayvm=a20-relay --property transport_rpc=qubesair.SSHProxy $r
done
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM | grep -E '^(a20|air)-'
for r in a20-vault-remote a20-drop-remote a20-work-remote air-vault air-drop; do echo "== $r"; qvm-prefs $r | grep -E 'relayvm|transport_rpc|remote_name|uuid|klass'; qvm-tags $r list; done
for q in a20-relay a20-work a20-vault a20-drop; do qvm-start --skip-if-running $q; done
qvm-ls --running --raw-data --fields NAME,STATE,MEMORY
echo SETUP_A_DONE $(date -u +%FT%TZ)
EOS
chmod +x /root/adv20/setup-a.sh
setsid nohup /root/adv20/setup-a.sh > /dev/null 2>&1 < /dev/null &
( setsid nohup bash -c 'qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only > /root/adv20/update-check.log 2>&1; echo "rc=$?" >> /root/adv20/update-check.log' > /dev/null 2>&1 < /dev/null & )
getent group qubes; getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1, $3, $6}'
echo started
