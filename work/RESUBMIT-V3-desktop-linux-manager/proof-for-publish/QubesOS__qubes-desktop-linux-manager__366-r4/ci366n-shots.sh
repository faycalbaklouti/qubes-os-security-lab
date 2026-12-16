#!/bin/bash
# ci366n-shots.sh: the repository's checks:screenshots job (SCREENSHOT_DIR set as .gitlab-ci.yml does) on each new commit of rv3/366n
W=/srv/lanes/RESUBMIT-V3-desktop-linux-manager/tmp; IMG=localhost/rv3dlm-f41; B=rv3/366n
for c in $(git -C $W/dlm rev-parse $B~1) $(git -C $W/dlm rev-parse $B); do
  git -C $W/wtc checkout -q --detach $c
  echo "=== screenshot job on commit $(git -C $W/wtc log --oneline -1)"
  podman run --rm -v $W:/w -e SCREENSHOT_DIR=/w/wtc/screenshots $IMG bash -c 'cd /w/wtc && mkdir -p screenshots && PYTHONPATH=/w/core-admin-client:/w/core-qrexec xvfb-run -a python3 -m pytest -p no:cacheprovider -vv qubes_config/tests/test_screenshots.py 2>&1 | tail -n 3; echo "screenshots exit=${PIPESTATUS[0]}"; ls screenshots | wc -l; rm -rf screenshots'
done
