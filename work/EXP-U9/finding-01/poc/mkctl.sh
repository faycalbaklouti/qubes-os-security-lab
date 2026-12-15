#!/bin/bash
# Make the control package: the same devel RPM with its signature removed.
set -eu
cd /srv/qubes-lab/runs/EXP-U9/f1/rpms
mkdir -p ../control
cp -f qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm ../control/qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
cd ../control
if command -v rpmsign >/dev/null; then rpmsign --delsign qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm; else echo "no rpmsign on $(hostname)"; fi
rpm -qp --nosignature --qf 'control: %{NEVRA} sig=[%{RSAHEADER:pgpsig}][%{DSAHEADER:pgpsig}][%{SIGPGP:pgpsig}][%{SIGGPG:pgpsig}]\n' qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
sha256sum qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm ../rpms/qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
