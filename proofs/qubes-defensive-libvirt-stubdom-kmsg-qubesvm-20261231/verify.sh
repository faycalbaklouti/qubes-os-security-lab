#!/bin/bash
# Re-checks the patch bundle against clean checkouts of the base commits.
#   QUBES_REPOS_DIR  directory with qubes-core-admin, qubes-core-libvirt,
#                    qubes-vmm-xen, qubes-vmm-xen-stubdom-linux,
#                    qubes-core-qrexec and a libvirt clone with tag v12.8.0
#   XEN_TARBALL      optional path of the Xen release tarball (else downloaded)
set -euo pipefail
OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-vmm-libvirt-stubdom.XXXXXX)"
trap 'rm -rf "$RUN"' EXIT
export OUT REPOS_DIR RUN

for step in apply_series core_admin stubdom_kmsg libvirt_schema xen_suspend; do
    echo "##### $step"
    bash "$OUT/harnesses/$step.sh"
done
echo "ALL CHECKS PASSED"
