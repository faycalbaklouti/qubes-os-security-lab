#!/bin/bash
# unman/shaker#37 live check on Qubes OS 4.3.2: the qubes-doc and qubes-builder install states on fresh clones of the templates these formulas clone.
# usage: t37.sh templates | apply qubes-doc|qubes-builder main|pr37 | cleanup
set -u
D=/root/e2e/RCUSW2/t37
case "$1" in
templates)
  for spec in fedora-42:e2e-rcw2-f42 fedora-43-minimal:e2e-rcw2-f43m; do
    t=${spec%%:*}; n=${spec##*:}
    echo "+ qvm-template install --name $n $t"
    qvm-template install --name $n $t 2>&1 | tail -3
    qvm-check -q $n && echo "$n: template-name $(qvm-features $n template-name 2>/dev/null), version $(qvm-features $n template-version 2>/dev/null)-$(qvm-features $n template-release 2>/dev/null)"
  done
  ;;
apply)
  F=$2; A=$3
  case $F in qubes-doc) T=e2e-rcw2-f42; TS=fedora-42; C=e2e-rcw2-doc-$A;; qubes-builder) T=e2e-rcw2-f43m; TS=fedora-43-minimal; C=e2e-rcw2-bld-$A;; esac
  test -e /srv/salt/$F && { echo "/srv/salt/$F exists, refusing"; exit 1; }
  qvm-clone -q $T $C || exit 1
  cp -a $D/xfer/$A/srv/salt/$F /srv/salt/$F
  echo "/srv/salt/$F from the built 3isec-$F package ($A):"; sha256sum /srv/salt/$F/gh.asc /srv/salt/$F/gh-cli.repo
  echo "+ qubesctl --skip-dom0 --show-output --targets=$C state.apply $F.install   ($C is a fresh clone of $TS, as template-$F is)"
  qubesctl --skip-dom0 --show-output --targets=$C state.apply $F.install > $D/logs/state-$F-$A-full.out 2>&1; echo "qubesctl-rc=$?"
  grep -E "^ +ID:|Result:|Comment:|failed to install|Signature verification|OpenPGP check|wrong key|Public key|Not enough memory|Succeeded|Failed:|Total states" $D/logs/state-$F-$A-full.out | head -60
  rm -rf /srv/salt/$F
  echo "+ [$C] release, gh, the packages behind the failing names, GitHub keys"
  qvm-run -q --pass-io --no-gui -u root $C 'cat /etc/fedora-release; gh --version 2>&1 | head -1; rpm -q gh nodejs pacman 2>&1; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -i github'
  qvm-shutdown -q --wait --timeout 180 $C
  for q in $C $(qvm-ls --raw-data --fields NAME | grep -x "disp-mgmt-$C"); do qvm-remove -q -f $q && echo "removed $q"; done
  ;;
cleanup)
  for q in $(qvm-ls --raw-data --fields NAME | grep -E '^(disp-mgmt-)?e2e-rcw2-(doc|bld)-'); do qvm-kill -q $q 2>/dev/null; qvm-remove -q -f $q && echo "removed $q"; done
  rm -rf /srv/salt/qubes-doc /srv/salt/qubes-builder
  for n in e2e-rcw2-f42 e2e-rcw2-f43m; do
    qvm-check -q $n 2>/dev/null || continue
    qvm-shutdown -q --wait --timeout 120 $n 2>/dev/null
    echo y | qvm-template remove $n 2>&1 | tail -2
    qvm-check -q $n 2>/dev/null && qvm-remove -q -f $n
    qvm-check -q $n 2>/dev/null && echo "$n still present" || echo "removed $n"
  done
  echo "qubes left: $(qvm-ls --raw-data --fields NAME | grep -c e2e-rcw2-)"; ls /srv/salt/qubes-doc /srv/salt/qubes-builder 2>&1
  ;;
esac
