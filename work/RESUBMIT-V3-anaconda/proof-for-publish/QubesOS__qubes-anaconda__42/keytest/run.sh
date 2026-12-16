#!/bin/bash
# usage: run.sh <dir with the built RPMs> <label> <expected: "4.3=id,id;devel=id,id">
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
rpms=$1; label=$2; expected=$3
echo "### $label"
( cd "$rpms" && sha256sum anaconda-core-*.x86_64.rpm anaconda-tui-*.x86_64.rpm | grep -v debuginfo )
nice -n 19 podman run --rm -v "$rpms":/rpms:ro,z -v "$here":/kt:ro,z localhost/keytest-f41 bash -c '
set -e -o pipefail
rpm -i --nosignature $(ls /rpms/anaconda-core-*.x86_64.rpm /rpms/anaconda-tui-*.x86_64.rpm | grep -v debuginfo)
python3 /kt/keytest.py /mnt/base "$0" /kt/dl/qubes-release-4.3-6.fc41.noarch.rpm /kt/dl/qubes-release-4.4-0.1.9.fc41.noarch.rpm 2>&1 | grep -v "failed to load module"
' "$expected"
