#!/bin/bash
# run the repository's own microphone unit tests (the guide's Test command) on main and on both branches
cd /w/qubes-gui-daemon
for ref in origin/main fix/pacat-record-nonblocking fix/framed-window-override-redirect; do
  rm -rf /tmp/t && mkdir -p /tmp/t && git archive $ref | tar -x -C /tmp/t
  echo "== $ref $(git rev-parse $ref)"
  (cd /tmp/t && PYTHONPATH=/w/core-admin/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v 2>&1 | tail -n 25)
done
