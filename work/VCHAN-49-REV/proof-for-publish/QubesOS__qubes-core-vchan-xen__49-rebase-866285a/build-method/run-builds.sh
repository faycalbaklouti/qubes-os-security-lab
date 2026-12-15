#!/bin/bash
# Build the three arms as RPMs for dom0 (fc41) and the template (fc44).
set -u
B=/srv/e2e-pr49/build
cd "$B/img"
for fv in 41 44; do
  podman build -q -t "localhost/v49-f$fv" -f "Containerfile.f$fv" . > "$B/img-f$fv.log" 2>&1 \
    && echo "IMAGE v49-f$fv OK" || { echo "IMAGE v49-f$fv FAIL"; tail -20 "$B/img-f$fv.log"; exit 1; }
done
for fv in 41 44; do
  "$B/build.sh" base 866285a "$fv" ".fc$fv.v49base" &
  "$B/build.sh" pr v49-rebased "$fv" ".fc$fv.v49pr" &
  "$B/build.sh" rev v49-revert "$fv" ".fc$fv.v49rev" &
  wait
done
echo ALL_BUILDS_DONE
