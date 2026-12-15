#!/bin/bash
cd /tmp && rm -rf src && git clone -q /w/src/qubes-desktop-linux-manager src && cd src
export PYTHONPATH=/root/cac-r43:/root/qrexec:/tmp/src
for c in $(git rev-list --reverse v4.3.26..origin/u14ver/r43 | head -6); do
  git checkout -q $c
  R=$(xvfb-run -a dbus-run-session -- python3 -m pytest -q -p no:cacheprovider qubes_config/tests/test_device_attachments.py 2>&1 | tail -1)
  echo "$(git log -1 --format='%h %s' | cut -c1-70) => $R"
done
git checkout -q origin/u14ver/r43
xvfb-run -a dbus-run-session -- python3 -m pytest -q -p no:cacheprovider "qubes_config/tests/test_device_attachments.py::test_req_get_unsaved" 2>&1 | grep -v "^dbus-daemon" | tail -45
