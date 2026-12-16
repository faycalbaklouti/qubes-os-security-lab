#!/bin/bash
# pytest.sh <ref> <tag>: the repository guide's unit tests (qubesguidaemon/tests) for one ref (inside the container, /w = build dir)
set -uo pipefail
ref=$1 tag=$2
rpm -q python3-lxml python3-libvirt python3-docutils python3-jinja2 python3-pyyaml > /dev/null 2>&1 || dnf -y -q install python3-lxml python3-libvirt python3-docutils python3-jinja2 python3-pyyaml > /dev/null 2>&1
d=$(mktemp -d)
git -C /w/qubes-gui-daemon archive "$ref" | tar -x -C "$d"
cd "$d"
echo "== $tag $(git -C /w/qubes-gui-daemon rev-parse "$ref"), qubes-core-admin $(git -C /w/core-admin/qubes-core-admin rev-parse --short HEAD)"
PYTHONPATH=/w/core-admin/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v 2>&1 | tail -n 6
rm -rf "$d"
