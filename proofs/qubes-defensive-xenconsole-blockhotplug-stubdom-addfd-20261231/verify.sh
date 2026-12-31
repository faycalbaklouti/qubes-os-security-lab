#!/bin/bash
# Re-checks the patch bundle against clean checkouts of the base commits.
#   QUBES_REPOS_DIR  directory with qubes-vmm-xen and
#                    qubes-vmm-xen-stubdom-linux clones
#   XEN_TARBALL      optional path of the Xen release tarball (else downloaded)
set -euo pipefail
OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-xenconsole-stubdom.XXXXXX)"
trap 'rm -rf "$RUN"' EXIT
export OUT REPOS_DIR RUN

for step in apply_series xenconsole hotplug_block stubdom_mdev add_fd; do
    echo "##### $step"
    bash "$OUT/harnesses/$step.sh"
done
echo "ALL CHECKS PASSED"
