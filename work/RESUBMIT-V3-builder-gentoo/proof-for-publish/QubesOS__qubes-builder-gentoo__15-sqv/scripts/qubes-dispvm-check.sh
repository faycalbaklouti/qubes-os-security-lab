#!/bin/bash
# Run in dom0 of a Qubes OS 4.3 host: copies the payload (sequoia-sqv RPM from
# Fedora 44, the new Gentoo key file, Gentoo's Portage snapshot and its
# signature, qubes-dispvm-inside.sh) into a new disposable of default-dvm and
# runs the check there. The disposable is removed when qvm-run returns.
# usage: qubes-dispvm-check.sh <payload dir in dom0>
set -u
D=$1
echo "### dom0: $(cat /etc/qubes-release), boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "### disposable template: default-dvm, template $(qvm-prefs default-dvm template), net qube '$(qvm-prefs default-dvm netvm)'"
echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
before=$(qvm-ls --raw-list | sort)
tar c -C "$D" . | qvm-run --dispvm=default-dvm --pass-io -- 'mkdir -p /tmp/p && tar x -C /tmp/p && bash /tmp/p/qubes-dispvm-inside.sh'
echo "### qvm-run exit code: $?"
after=$(qvm-ls --raw-list | sort)
echo "### qubes left over: $(comm -13 <(echo "$before") <(echo "$after") | tr '\n' ' ')(none if empty)"
