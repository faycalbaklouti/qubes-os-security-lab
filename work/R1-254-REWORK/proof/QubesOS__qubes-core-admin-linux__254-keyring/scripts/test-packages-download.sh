#!/bin/bash
# R1-254-REWORK: where the lab's test packages come from, with their sha256 (download only; the stand-in
# R4.4 key and the copy of qubes-release signed with it were made once, see test-packages-output.txt)
set -u
cd "$(dirname "$0")" || exit 1
mkdir -p pkgs && cd pkgs || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
get() {
    local f=$1 sum=$2 u; shift 2
    for u; do
        if curl -fsSL -o "$f.part" "$u/$f"; then
            if [ "$(sha256sum < "$f.part" | cut -d' ' -f1)" = "$sum" ]; then
                mv "$f.part" "$f"; echo "OK $f from $u"; return 0
            fi
            echo "sha256 mismatch for $f from $u"
        fi
    done
    rm -f "$f.part"; echo "MISSING $f"; return 1
}
Y=https://yum.qubes-os.org
get qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff \
    $Y/r4.3/current/host/fc41/rpm
get kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180 \
    $Y/r4.3/unstable/host/fc41/rpm
get qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a \
    $Y/r4.3/current-testing/host/fc41/rpm $Y/r4.4/current-testing/host/fc41/rpm $Y/r4.4/current/host/fc41/rpm \
    $Y/r4.4/current-testing/host/fc42/rpm $Y/r4.4/current-testing/host/fc43/rpm $Y/rdevel/current-testing/host/fc41/rpm
get qubes-release-4.3-6.fc41.noarch.rpm d9b819279d9c524ca7468d21f2a92551d0964cf985033d7c90de21225f12e3ff \
    $Y/r4.3/current/host/fc41/rpm && mv qubes-release-4.3-6.fc41.noarch.rpm orig-qubes-release-4.3-6.fc41.noarch.rpm
for f in *.rpm; do echo "$f: $(rpm -qp --qf '%{RSAHEADER:pgpsig}' "$f" 2>/dev/null)"; done
