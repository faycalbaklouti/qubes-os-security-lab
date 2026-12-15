#!/bin/bash
# Runs every arm in its own fresh Fedora 41 container and collects the output in scriptlet-arms.log.
T=/srv/lanes/RESUBMIT-CODE-qubes-release/ctest
cd "$T" || exit 1
{
    echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
    echo "image: $(podman image inspect --format '{{.Id}}' registry.fedoraproject.org/fedora:41)"
    sha256sum rpm/*/*.rpm
    echo
    while read -r name pkg keysets repodevel; do
        podman run --rm -v "$T:/t:Z" registry.fedoraproject.org/fedora:41 bash /t/arm.sh "$name" "$pkg" "$keysets" "$repodevel"
    done <<'EOF'
r43-stock r43stock fresh43,old none
r43-revision r43rev fresh43,old none
r43-revision-repo-devel-during r43rev fresh43 during
r43-pr-head-repo-devel-during r43head fresh43 during
r43-revision-repo-devel-before r43rev fresh43 before
main-stock mainstock main none
main-revision mainrev main none
EOF
    echo ARMS-DONE
} > "$T/scriptlet-arms.log" 2>&1
