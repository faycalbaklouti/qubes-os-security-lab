#!/bin/bash
# K1b e2e: unman/shaker qubes-doc / qubes-builder gh key, nested Qubes OS 4.3.2 lab (e2e1 lab2) with internet.
# usage: gh-run.sh setup | dnf stock|patched | state stock|patched | cleanup
set -u
D=/root/completion-20261212/K1b; Q=e2e-k1b-gh
run() { echo "+ [$Q] $1"; qvm-run -q --pass-io --no-gui -u root $Q "$1" < /dev/null; echo "  (rc=$?)"; }
case $1 in
setup)
  qvm-create -q --class AppVM --template fedora-44-xfce --label red $Q && qvm-prefs -q $Q netvm sys-firewall && qvm-prefs -q $Q memory 1500 && qvm-prefs -q $Q maxmem 2000
  qvm-start -q $Q; run 'cat /etc/fedora-release; rpm -q dnf5 rpm; curl -sSI https://cli.github.com/packages/rpm/ | head -1'
  ;;
dnf)
  K=$2
  run 'rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc; rpm -q gh && dnf -y -q remove gh; for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{PACKAGER}\n" | grep -i github | cut -d" " -f1); do rpm -e $k; done; echo clean'
  qvm-run -q --pass-io -u root $Q 'cat > /etc/yum.repos.d/gh-cli.repo' < $D/xfer-gh/$K/gh-cli.repo
  qvm-run -q --pass-io -u root $Q 'cat > /etc/pki/rpm-gpg/gh.asc' < $D/xfer-gh/$K/gh.asc
  run 'sha256sum /etc/pki/rpm-gpg/gh.asc; cat /etc/yum.repos.d/gh-cli.repo; gpg --show-keys --with-colons /etc/pki/rpm-gpg/gh.asc 2>/dev/null | grep -E "^(pub|fpr)" | cut -d: -f1,2,5,6,7,10 | paste - - '
  echo "=== [$K] the formula's step: rpm --import /etc/pki/rpm-gpg/gh.asc"
  run 'rpm --import /etc/pki/rpm-gpg/gh.asc; echo import-rc=$?'
  echo "=== [$K] dnf install gh"
  run 'timeout 600 dnf -y --setopt=install_weak_deps=False install gh 2>&1 | grep -vE "^\[|MiB/s|KiB/s" | tail -12; echo "dnf-rc=${PIPESTATUS[0]}"; gh --version 2>&1 | head -1; rpm -q gh'
  ;;
state)
  K=$2
  run 'rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc; rpm -q gh && dnf -y -q remove gh; for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{PACKAGER}\n" | grep -i github | cut -d" " -f1); do rpm -e $k; done; echo clean'
  test -e /srv/salt/qubes-doc && { echo "/srv/salt/qubes-doc exists"; exit 1; }
  mkdir -p /srv/salt/qubes-doc && cp $D/xfer-gh/$K/gh.asc $D/xfer-gh/$K/gh-cli.repo $D/shaker-$K/qubes-doc/install.sls /srv/salt/qubes-doc/
  echo "=== [$K] qubesctl --skip-dom0 --targets=$Q state.apply qubes-doc.install"
  timeout 1500 qubesctl --skip-dom0 --show-output --targets=$Q state.apply qubes-doc.install 2>&1 | grep -vE "^\s*$" | grep -E "ID:|Result|Comment|Signature|signature|key|gh|Succeeded|Failed|Total|Error|error" | head -40
  rm -rf /srv/salt/qubes-doc
  run 'gh --version 2>&1 | head -1; rpm -q gh podman ruby nodejs; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -i github'
  ;;
cleanup)
  qvm-kill -q $Q 2>/dev/null; qvm-remove -q -f $Q; rm -rf /srv/salt/qubes-doc
  ;;
esac
