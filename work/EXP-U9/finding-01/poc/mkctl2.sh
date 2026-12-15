#!/bin/bash
# Control package 2: the same devel RPM, re-signed with a throwaway key that no dom0 trusts.
set -eu
L=/srv/qubes-lab/runs/EXP-U9/f1
P=qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
mkdir -p "$L/control-otherkey" "$L/gnupg-throwaway"
chmod 700 "$L/gnupg-throwaway"
export GNUPGHOME="$L/gnupg-throwaway"
if ! gpg --list-secret-keys 2>/dev/null | grep -q "EXP-U9 throwaway"; then
  gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "EXP-U9 throwaway test key (not trusted anywhere)" ed25519 sign 1d
fi
gpg --list-keys --keyid-format long | grep -A1 "^pub"
cp -f "$L/control/$P" "$L/control-otherkey/$P"
rpmsign --define "_gpg_name EXP-U9 throwaway" --define "_gpg_path $GNUPGHOME" --addsign "$L/control-otherkey/$P"
rpm -qp --nosignature --qf 'control-otherkey: %{NEVRA} sig=[%{RSAHEADER:pgpsig}][%{DSAHEADER:pgpsig}]\n' "$L/control-otherkey/$P"
sha256sum "$L/control-otherkey/$P"
which podman docker 2>/dev/null; podman --version 2>/dev/null
