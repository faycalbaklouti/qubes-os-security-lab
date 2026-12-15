#!/bin/bash
set -u
T=/srv/qubes-lab/tracker
OUT=$(mktemp -d /tmp/qi7-raw.XXXXXX)
get() {
  local n=$1 sha=$2 path=$3
  mkdir -p "$OUT/$n"
  git -C $T show "$sha:$path" > "$OUT/$n/$(basename "$path")" 2>/dev/null || echo "MISSING $sha:$path"
}
P=proofs/QubesOS__qubes-core-qrexec__256
for f in run.log t256.sh README.md; do get 11399 8d7f70736332e801560d76c60da0e96a92df698a $P/$f; done
P=proofs/QubesOS__qubes-core-admin__empty-payload-set
for f in arm-main.txt restore-main-fix.txt restore-check.txt README.md; do get 11400 19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d $P/$f; done
P=proofs/QubesOS__qubes-core-admin-client__545
for f in README.md raw/run-c545.log raw/craft545.py; do get 11401 62208869ab45a66dab3aa808c10ffb7f7e4495b7 $P/$f; done
P=proofs/t6-live__stubdom-xen-pt-patch0005
for f in pt-shipped.log pt-pt5.log t6l-pt-guest.py t6l-pt.sh README.md xen_pt-patch0005-fix.diff; do get 11403 8c6daa1d58d08155333e09d0f3faf356d856a4a0 $P/$f; done
P=proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys
for f in baremetal-install-keys.log live-e2e-qubes-release.log e2e-release.sh README.md; do get 11404 779102089275f4e81626813a7795ce6e1fdd11d5 $P/$f; done
P=proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks
for f in t5-filesender-before-after.log t5b-filesender-regression.log README.md reference-skip-reparse-links.patch; do get 11405 b19c7e836d279f8e3d7272b512114522f549c206 $P/$f; done
P=proofs/QubesOS__qubes-anaconda__no-auto-oemdrv
for f in 1-before-stock-oemdrv-serial.log 2-control-stock-notoem-serial.log README.md efi-grub.cfg; do get 11406 e970615be0032ceb6324c143c15bdce27b775d09 $P/$f; done
tar czf - -C "$OUT" .
rm -rf "$OUT"
