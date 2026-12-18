#!/bin/bash
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
{
hdr setup
echo "== packages for the run"
cd $W/pkgs && sha256sum -c SHA256SUMS
echo "== thin pool before: $(lvs --noheadings -o data_percent qubes_dom0/vm-pool | tr -d ' ')% used"
for T in $TF $TD; do
  SRC=fedora-44-xfce; [ $T = $TD ] && SRC=debian-13-xfce
  echo "== template clone $T of $SRC"
  qvm-check -q $T 2>/dev/null || qvm-clone $SRC $T
  timeout 600 qvm-start $T || echo "start failed: $T"
  case $T in
    $TF) vrun -u root $T 'grep PRETTY /etc/os-release; rpm -q socat openssh-clients python3 qubes-core-agent qubes-core-agent-qrexec selinux-policy-targeted audit qubes-split-ssh 2>&1; getenforce; systemctl is-active auditd; ls -l /bin/sh' ;;
    $TD) vrun -u root $T 'grep PRETTY /etc/os-release; dpkg-query -W socat openssh-client python3 qubes-core-agent qubes-split-ssh 2>&1; python3 --version; ls -l /bin/sh; command -v getenforce || echo "no SELinux tools"' ;;
  esac
  timeout 300 qvm-shutdown --wait $T
done
echo "== policy for the lane's qubes"
printf 'qubes.SshAgent +work e2e-rvss-client-f e2e-rvss-vault-f allow\nqubes.SshAgent +work e2e-rvss-client-d e2e-rvss-vault-d allow\n' > $POL
cat $POL
echo "== thin pool after: $(lvs --noheadings -o data_percent qubes_dom0/vm-pool | tr -d ' ')% used"
xl list
hdr "setup done"
} 2>&1 | tee $W/logs/setup.log
