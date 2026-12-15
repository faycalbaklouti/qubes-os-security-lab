#!/bin/bash
T=/srv/qubes-lab/tracker
OUT=${1:-/tmp/qi7-verify}
mkdir -p "$OUT"
cd "$T" || exit 1
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "tracker HEAD: $(git rev-parse HEAD) origin: $(git rev-parse origin/HEAD 2>/dev/null)"
lst() { echo; echo "################ $1 at $2"; git cat-file -t "$2" 2>&1; git merge-base --is-ancestor "$2" HEAD && echo "ancestor of tracker HEAD: yes" || echo "ancestor of tracker HEAD: NO"; git ls-tree -r -l "$2" -- "$3" | awk '{printf "%9s  %s\n", $4, $5}'; }
save() { mkdir -p "$OUT/$(dirname "$3")"; git show "$1:$2" > "$OUT/$3" 2>&1; echo "saved $3 ($(wc -c < "$OUT/$3") bytes, $(wc -l < "$OUT/$3") lines)"; }

lst 11399 8d7f70736332e801560d76c60da0e96a92df698a proofs/QubesOS__qubes-core-qrexec__256/
save 8d7f70736332e801560d76c60da0e96a92df698a proofs/QubesOS__qubes-core-qrexec__256/README.md 11399/README.md

lst 11400 19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d proofs/QubesOS__qubes-core-admin__empty-payload-set/
save 19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md 11400/README.md

lst "11401+11402" 62208869ab45a66dab3aa808c10ffb7f7e4495b7 proofs/QubesOS__qubes-core-admin-client__545/
save 62208869ab45a66dab3aa808c10ffb7f7e4495b7 proofs/QubesOS__qubes-core-admin-client__545/README.md 11401/README-545.md
save 62208869ab45a66dab3aa808c10ffb7f7e4495b7 proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py 11401/craft545.py
lst "11401 old" d99ad3fbd31c8735d513987f80ec8c77890721b6 proofs/QubesOS__qubes-issues__11383/

lst 11403 8c6daa1d58d08155333e09d0f3faf356d856a4a0 proofs/t6-live__stubdom-xen-pt-patch0005/
save 8c6daa1d58d08155333e09d0f3faf356d856a4a0 proofs/t6-live__stubdom-xen-pt-patch0005/README.md 11403/README.md

lst 11404 779102089275f4e81626813a7795ce6e1fdd11d5 proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/
save 779102089275f4e81626813a7795ce6e1fdd11d5 proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md 11404/README.md

lst 11405 b19c7e836d279f8e3d7272b512114522f549c206 proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/
save b19c7e836d279f8e3d7272b512114522f549c206 proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md 11405/README.md

lst 11406 e970615be0032ceb6324c143c15bdce27b775d09 proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/
save e970615be0032ceb6324c143c15bdce27b775d09 proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md 11406/README.md
save e970615be0032ceb6324c143c15bdce27b775d09 proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/efi-grub.cfg 11406/efi-grub.cfg
( cd "$OUT" && tar czf "$OUT.tgz" . && ls -la "$OUT.tgz" )
