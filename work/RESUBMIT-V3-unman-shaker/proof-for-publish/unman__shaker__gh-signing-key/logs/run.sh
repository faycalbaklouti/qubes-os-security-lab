#!/bin/bash
# K1b e2e: unman/shaker qubes-doc/qubes-builder GitHub CLI key, on bare-metal Qubes OS 4.3.2 (bare-metal host).
# bare-metal host qubes have no network; the throwaway qube reaches the internet through a SOCKS proxy that an
# ssh reverse forward provides on dom0's 127.0.0.1:18080, reached with qvm-connect-tcp (qubes.ConnectTCP).
# usage: gh-bm.sh setup | dnf stock|patched | state stock|patched | cleanup
set -u
D=/root/e2e/K1b/gh; Q=e2e-k1b-gh; POL=/etc/qubes/policy.d/29-e2e-k1b-gh.policy
run() { echo "+ [$Q] $1"; qvm-run -q --pass-io --no-gui -u root $Q "$1" < /dev/null; echo "  (rc=$?)"; }
clean_gh() { run 'rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc; rpm -q gh >/dev/null && rpm -e gh; for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{PACKAGER}\n" | grep -i github | cut -d" " -f1); do rpm -e $k; done; rpm -q gh; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -ci github'; }
case $1 in
setup)
  echo "qubes.ConnectTCP +18080 $Q dom0 allow" > $POL
  qvm-create -q --class AppVM --template fedora-44-xfce --label red $Q; qvm-prefs -q $Q netvm ''; qvm-prefs -q $Q management_dispvm default-dvm
  qvm-start -q $Q
  # same socat line qvm-connect-tcp 18080:dom0:18080 runs, kept alive as a transient unit
  run 'systemd-run --unit k1b-ctcp2 socat TCP-LISTEN:18080,bind=127.0.0.1,reuseaddr,fork "EXEC:qrexec-client-vm dom0 qubes.ConnectTCP+18080"; sleep 2'
  run 'echo "proxy=socks5h://127.0.0.1:18080" >> /etc/dnf/dnf.conf; tail -1 /etc/dnf/dnf.conf; cat /etc/fedora-release; rpm -q dnf5 rpm; curl -sS --max-time 30 -x socks5h://127.0.0.1:18080 -o /dev/null -w "cli.github.com: HTTP %{http_code}\n" https://cli.github.com/packages/rpm/repodata/repomd.xml'
  ;;
dnf)
  K=$2; clean_gh
  qvm-run -q --pass-io -u root $Q 'cat > /etc/yum.repos.d/gh-cli.repo' < $D/xfer-gh/$K/gh-cli.repo
  qvm-run -q --pass-io -u root $Q 'cat > /etc/pki/rpm-gpg/gh.asc' < $D/xfer-gh/$K/gh.asc
  run 'sha256sum /etc/pki/rpm-gpg/gh.asc; cat /etc/yum.repos.d/gh-cli.repo; gpg --show-keys --with-colons /etc/pki/rpm-gpg/gh.asc 2>/dev/null | grep -E "^(pub|fpr)" | cut -d: -f1,2,5,6,7,10 | paste - -'
  echo "=== [$K] the formula's step: rpm --import /etc/pki/rpm-gpg/gh.asc"
  run 'rpm --import /etc/pki/rpm-gpg/gh.asc; echo import-rc=$?'
  echo "=== [$K] dnf install gh"
  run 'timeout 1200 dnf -y --setopt=install_weak_deps=False install gh > /tmp/dnf.out 2>&1; echo "dnf-rc=$?"; grep -vE "MiB/s|KiB/s|B/s \|" /tmp/dnf.out | tail -15; gh --version 2>&1 | head -1; rpm -q gh'
  ;;
state)
  K=$2; clean_gh
  test -e /srv/salt/qubes-doc && { echo "/srv/salt/qubes-doc exists"; exit 1; }
  mkdir -p /srv/salt/qubes-doc && cp $D/xfer-gh/$K/gh.asc $D/xfer-gh/$K/gh-cli.repo $D/shaker-$K/qubes-doc/install.sls /srv/salt/qubes-doc/
  echo "=== [$K] qubesctl --skip-dom0 --targets=$Q state.apply qubes-doc.install"
  timeout 2400 qubesctl --skip-dom0 --show-output --targets=$Q state.apply qubes-doc.install > $D/state-$K-full.out 2>&1; echo "qubesctl-rc=$?"
  rm -rf /srv/salt/qubes-doc
  grep -E "ID:|Result:|Comment:|Signature|signature|OpenPGP|Succeeded|Failed|Total" $D/state-$K-full.out | head -60
  run 'gh --version 2>&1 | head -1; rpm -q gh podman ruby nodejs; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -i github'
  ;;
cleanup)
  qvm-kill -q $Q 2>/dev/null; qvm-remove -q -f $Q; rm -f $POL; rm -rf /srv/salt/qubes-doc
  ;;
esac
