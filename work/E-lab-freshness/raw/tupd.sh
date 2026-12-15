#!/bin/bash
# usage: tupd.sh <template> ; log -> /root/completion-20261212/tupd-<template>.log
t=$1; L=/root/completion-20261212/tupd-$t.log
was=$(qvm-check --running $t >/dev/null 2>&1 && echo run || echo halt)
echo "== $(date -u +%FT%TZ) start $t (was $was)"
qvm-run --no-gui -p -u root $t 'bash -s' > $L 2>&1 <<'IN'
set -x
if [ -f /etc/fedora-release ]; then
  dnf -q repolist --all 2>/dev/null | grep -i qubes
  dnf -q --refresh check-update --enablerepo='qubes-vm-*-security-testing'; echo CHECK_RC=$?
  dnf -y upgrade --enablerepo='qubes-vm-*-security-testing'; echo UPG_RC=$?
else
  grep -rn . /etc/apt/sources.list.d/qubes*.list /etc/apt/sources.list.d/*.sources 2>/dev/null | grep -i -E 'qubes|securitytesting'
  tmp=/etc/apt/sources.list.d/zz-lab-securitytesting.list
  if ! grep -rqs -E '^[^#]*securitytesting' /etc/apt/sources.list.d/qubes*.list; then
    sed -n 's/^#[[:space:]]*\(deb .*securitytesting.*\)$/\1/p' /etc/apt/sources.list.d/qubes-r4.list > $tmp
    echo TEMP_LIST:; cat $tmp
  fi
  apt-get update; echo UPD_RC=$?
  apt list --upgradable 2>/dev/null; echo
  DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold dist-upgrade; echo UPG_RC=$?
  rm -f $tmp
fi
IN
echo "== $(date -u +%FT%TZ) qvm-run rc=$?"
[ $was = halt ] && qvm-shutdown --wait $t
echo "== $(date -u +%FT%TZ) done $t"
