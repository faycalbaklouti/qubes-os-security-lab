#!/bin/bash
# check-rerun.sh: runs check.sh for main and for the shipping branch in the Fedora 41 build image, printing each command
set -u
for args in "origin/main main" "fix/keep-managed-windows-non-or branch"; do
  cmd="podman run --rm -v /srv/build:/w:Z localhost/fedora41-gui-daemon-build bash /w/check.sh $args"
  echo "\$ $cmd"
  $cmd 2>&1
done
