#!/bin/bash
# J4 run 2: the client's view through qrexec. Shipped 1.1.0 at boot, after the user's reload, then main + one-line fix (RPM) at boot.
D=/root/e2e/J4; V=e2e-j4-vault; C=e2e-j4-client; T=e2e-j4-tpl; P=/etc/qubes/policy.d/30-e2e-j4-split-ssh.policy
vrun() { timeout 120 qvm-run -p --no-gui "$@"; }
vault_state() { vrun $V 'echo "vault: $(rpm -q qubes-split-ssh), getenforce $(getenforce), agent service active since $(systemctl show -p ActiveEnterTimestamp --value split-ssh-agent@work.service), now $(date -u +%T)"; echo "\$ split-ssh list work"; split-ssh list work'; vrun -u root $V 'echo "AVC denials for start-agent this boot: $(journalctl -b --no-pager | grep AVC | grep -c start-agent)"'; }
{
echo "## run2 $(date -u)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), Xen $(xl info | awk '/xen_version/{print $3}')"
echo "qubes.SshAgent +work $C $V allow" > $P; echo "\$ cat $P"; cat $P
qvm-create --class AppVM --template $T --label red --property netvm= --property memory=600 --property maxmem=0 $C
timeout 300 qvm-start $V 2>/dev/null
# a host key for github.com so that "-h github.com" can be applied (GitHub's published ed25519 host key)
vrun $V 'echo "github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl" > ~/.ssh/known_hosts; cd ~/.ssh/identities.d/work; for k in id_confirm id_life id_dest; do echo "$k.ssh-add-option: $(cat $k.ssh-add-option)"; done'
timeout 300 qvm-start $C
vrun -u root $C "echo $V > /rw/config/split-ssh-vault; systemctl start split-ssh-forwarder@work.service; sleep 2; systemctl is-active split-ssh-forwarder@work.service"

echo; echo "### A. SHIPPED qubes-split-ssh-1.1.0-1.fc44: vault rebooted, keys loaded by the service at boot; 45 s later"
timeout 200 qvm-shutdown --wait $V; timeout 300 qvm-start $V; sleep 45
vault_state
vrun $C 'sh -s' < $D/c-obs.sh

echo; echo "### B. SHIPPED: after the user runs 'split-ssh reload work' in the vault; 40 s later"
vrun $V 'split-ssh reload work'; sleep 40
vault_state
vrun $C 'sh -s' < $D/c-obs.sh

echo; echo "### install main b7082e9 + one-line fix (qubes-split-ssh-1.1.0-1.j4.fix.fc44) in the template"
timeout 200 qvm-shutdown --wait $V $C
timeout 300 qvm-start $T
tar cf - -C $D/art qubes-split-ssh-1.1.0-1.j4.fix.fc44.noarch.rpm | vrun -u root $T "tar xf - -C /root/j4"
timeout 400 qvm-run -p --no-gui -u root $T "cd /root/j4 && dnf -y --disablerepo='*' install ./qubes-split-ssh-1.1.0-1.j4.fix.fc44.noarch.rpm 2>&1 | tail -2; rpm -q qubes-split-ssh; getenforce; ls -Z /usr/lib/split-ssh/start-agent; grep -n -A3 'No \"\\[ -r' /usr/lib/split-ssh/start-agent"
timeout 200 qvm-shutdown --wait $T

echo; echo "### C. FIXED package: vault booted, keys loaded by the service at boot; 10 s later"
timeout 300 qvm-start $V; timeout 300 qvm-start $C
vrun -u root $C "systemctl start split-ssh-forwarder@work.service"; sleep 10
vault_state
vrun $C 'sh -s' < $D/c-obs.sh
echo; echo "### C2. FIXED package: 40 s later (the -t 30 key should be gone)"
sleep 40
vault_state
vrun $C 'sh -s' < $D/c-obs.sh
echo; echo "### C3. FIXED package, regression: a key without an option file still loads at boot and signs"
vrun $V 'cd ~/.ssh/identities.d/work && ssh-keygen -q -t ed25519 -N "" -C no-options -f id_plain && rm -f id_confirm id_life id_dest; ls'
timeout 200 qvm-shutdown --wait $V; timeout 300 qvm-start $V; sleep 20
vault_state
vrun $C 'export SSH_AUTH_SOCK=$HOME/.split-ssh/work.sock; cd ~; ssh-add -L > k.pub; rm -f m.sig; timeout 20 ssh-keygen -Y sign -f k.pub -n j4 m </dev/null 2>&1 | grep -v "No private key"; [ -s m.sig ] && echo "  => SIGNED for the client" || echo "  => refused"'
vrun -u root $V 'echo "all AVC denials this boot: $(journalctl -b --no-pager | grep -c "AVC.*denied")"'
echo "## run2 done $(date -u)"
} 2>&1 | tee $D/run2-client-view-before-after.log
