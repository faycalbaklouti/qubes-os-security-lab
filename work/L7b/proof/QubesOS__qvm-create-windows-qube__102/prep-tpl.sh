#!/bin/bash
# prep-tpl.sh <tampered|clonefail|real>: set the git URL redirect in template e2e-l7-tpl (inherited by the resources qube)
M=$1; Q=/root/e2e/L7/qw; T=e2e-l7-tpl
$Q qvm-start --skip-if-running $T
# this host has no uplink: the template's repo files are parked so dnf works offline (the three packages install.sh asks for are already installed),
# and the clone URL is served from local copies: the genuine upstream mirror (real), a mirror with one extra
# unsigned commit (tampered), or a missing path (clonefail)
$Q qvm-run -q -u root --pass-io $T 'mkdir -p /etc/yum.repos.d/l7b-off; mv /etc/yum.repos.d/*.repo /etc/yum.repos.d/l7b-off/ 2>/dev/null; rm -f /etc/gitconfig; echo repos parked in /etc/yum.repos.d/l7b-off'
if true; then
  case $M in tampered) src=file:///opt/l7b/tampered.git;; real) src=file:///opt/l7b/real.git;; *) src=file:///opt/l7b/missing.git;; esac
  cat /root/e2e/L7/l7b-102/real.git.tgz | $Q qvm-run -q -u root --pass-io $T 'mkdir -p /opt/l7b && tar xzf - -C /opt/l7b'
  cat /root/e2e/L7/l7b-102/tampered.git.tgz | $Q qvm-run -q -u root --pass-io $T 'mkdir -p /opt/l7b && tar xzf - -C /opt/l7b && git config --system --add safe.directory "*"'
  $Q qvm-run -q -u root --pass-io $T "git config --system url.$src.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube && cat /etc/gitconfig && git -C /opt/l7b/tampered.git log --oneline -2"
fi
$Q qvm-shutdown --wait $T
