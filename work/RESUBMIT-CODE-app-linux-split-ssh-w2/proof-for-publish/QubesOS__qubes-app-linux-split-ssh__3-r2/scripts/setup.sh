#!/bin/bash
. /root/proof/scripts/lib.sh
{
hdr setup
echo "== lab-only: stop the system qubes this test doesn't use (saves memory in the nested lab)"
timeout 300 qvm-shutdown --wait sys-whonix sys-usb 2>&1 | tail -2
echo "== dom0: the test package built from the commit (the shipped 1.1.0 package has 8 tests, this one 10)"
cd $D/pkgs && rpm -Uvh qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch.rpm 2>&1 | tail -2
rpm -q qubes-split-ssh-dom0; rpm -ql qubes-split-ssh-dom0 | grep -v pycache
cat /etc/qubes/policy.d/90-qubes-split-ssh.policy
for T in fedora-44-xfce debian-13-xfce; do
  echo "== template $T"
  timeout 600 qvm-start $T || echo "start failed: $T"
  case $T in
    fedora*) vrun -u root $T 'grep PRETTY /etc/os-release; rpm -q socat openssh-clients qubes-core-agent qubes-core-agent-qrexec selinux-policy-targeted qubes-core-agent-selinux audit qubes-split-ssh; getenforce; ls -l /bin/sh' ;;
    debian*) vrun -u root $T 'grep PRETTY /etc/os-release; dpkg-query -W socat openssh-client qubes-core-agent qubes-split-ssh 2>&1; ls -l /bin/sh; command -v getenforce || echo "no SELinux tools"' ;;
  esac
done
xl list
hdr "setup done"
} 2>&1 | tee $D/logs/setup.log
echo SETUP_DONE >> $D/logs/setup.log
