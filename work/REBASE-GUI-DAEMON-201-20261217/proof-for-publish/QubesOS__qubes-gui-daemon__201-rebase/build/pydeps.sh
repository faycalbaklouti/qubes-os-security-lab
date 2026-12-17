#!/bin/bash
# pydeps.sh: find the Python modules that qubesguidaemon/tests need from qubes-core-admin (run in the build container)
dnf -y -q install python3-lxml python3-docutils python3-jinja2 python3-pyyaml python3-xcffib > /dev/null 2>&1; echo "dnf base deps: rc $?"
d=$(mktemp -d); git -C /w/qubes-gui-daemon worktree add -q --detach "$d" origin/main; cd "$d"
for i in 1 2 3 4 5 6 7 8; do
  out=$(PYTHONPATH=/w/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v 2>&1)
  m=$(printf '%s\n' "$out" | sed -n 's/.*No module named .\([A-Za-z0-9_.]*\).*/\1/p' | head -1)
  [ -z "$m" ] && break
  echo "missing: $m"; dnf -y -q install "python3-${m%%.*}" > /dev/null 2>&1 || pip install -q "${m%%.*}" > /dev/null 2>&1; echo "  installed: rc $?"
done
printf '%s\n' "$out" | tail -12
cd /; git -C /w/qubes-gui-daemon worktree remove --force "$d"
