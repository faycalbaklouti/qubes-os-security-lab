#!/bin/bash
# usage: sanitize-proof.sh <proof dir>
# Replaces names that belong to our shared test systems in every text file of a proof folder that is
# meant for publication: the build host, the lane's working directory and the qube-name prefix.
# The raw copies stay in the lane dir. Fails if a host name or address is left.
set -eu
d=$1
find "$d" -type f ! -name README.md -print0 | xargs -0 -r sed -i \
  -e 's/qubes-lab-aws2/build-host/g' \
  -e 's|/root/completion-20261212/RESUBMIT-CODE-core-admin|/root/test-run|g' \
  -e 's|/srv/lanes/RESUBMIT-CODE-core-admin/work|/work|g' \
  -e 's/RESUBMIT-CODE-core-admin/core-admin-revision/g' \
  -e 's/completion-20261212/test-run/g' \
  -e 's/e2e-rcca-/test-/g' \
  -e 's/e2e-rcca/test/g'
find "$d" -depth -name '*e2e-rcca-*' | while read -r p; do mv "$p" "$(dirname "$p")/$(basename "$p" | sed 's/e2e-rcca-/test-/g')"; done
if find "$d" | grep -i -E 'e2e-|RESUBMIT|aws[0-9]'; then echo "SANITIZE: file names left, see above"; exit 1; fi
if grep -rn -i -E 'aws[0-9]|172\.31\.|ip-172|i-0[0-9a-f]{8,}|e2e-|RESUBMIT|completion-2026' "$d"; then
  echo "SANITIZE: names left, see above"; exit 1
fi
echo "sanitized: $(find "$d" -type f | wc -l) files, no host name, address, lane name or shared-system qube prefix left"
