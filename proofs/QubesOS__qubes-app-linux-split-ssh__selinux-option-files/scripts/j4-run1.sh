#!/bin/bash
# J4 run 1: shipped qubes-split-ssh 1.1.0, Fedora 44 vault, SELinux enforcing
D=/root/e2e/J4; V=e2e-j4-vault
vrun() { timeout 120 qvm-run -p --no-gui "$@"; }
{
echo "## run1 $(date -u)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), Xen $(xl info | awk '/xen_version/{print $3}')"
timeout 300 qvm-start $V
echo "### vault: versions"
vrun $V 'rpm -q qubes-split-ssh selinux-policy-targeted qubes-core-agent-selinux openssh-clients; getenforce; ls -Z /usr/lib/split-ssh/start-agent'
echo "### vault: create keys and option files (documented layout), boot hook as written by the Ansible role"
vrun $V 'sh -s' < $D/v-prep.sh
echo "### reboot the vault so the service loads the keys at boot"
timeout 200 qvm-shutdown --wait $V; timeout 300 qvm-start $V; sleep 45
echo "### A. after boot (keys loaded by split-ssh-agent@work.service), 45 s later"
vrun $V 'sh -s' < $D/v-obs.sh
vrun -u root $V 'sh -s' < $D/v-avc.sh
echo "### B. after the user runs: split-ssh reload work (and waits 35 s)"
vrun $V 'split-ssh reload work' 
sleep 35
vrun $V 'sh -s' < $D/v-obs.sh
echo "### C. after: sudo systemctl restart split-ssh-agent@work.service (and 35 s)"
vrun -u root $V 'systemctl restart split-ssh-agent@work.service'; sleep 35
vrun $V 'sh -s' < $D/v-obs.sh
echo "### D. control: setenforce 0, restart the service (and 35 s), then setenforce 1"
vrun -u root $V 'setenforce 0; systemctl restart split-ssh-agent@work.service'; sleep 35
vrun $V 'sh -s' < $D/v-obs.sh
vrun -u root $V 'setenforce 1; getenforce'
echo "## run1 done $(date -u)"
} 2>&1 | tee $D/run1-shipped-1.1.0.log
