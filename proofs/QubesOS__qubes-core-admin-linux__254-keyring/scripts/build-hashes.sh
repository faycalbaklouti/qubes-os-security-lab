#!/bin/bash
# R1-254-REWORK: sha256 of the dom0-updates files inside the built RPMs and in git, for the proof
L=/srv/qubes-lab/runs/completion-20261212/R1-254-REWORK
for t in r2main r2bd r2v2; do
    d=$(mktemp -d)
    (cd "$d" && rpm2cpio "$L/rpms/$t/qubes-core-dom0-linux-4.4.1-1.$t.fc41.x86_64.rpm" | cpio -id --quiet 2>/dev/null
     for f in usr/bin/qubes-dom0-update usr/libexec/qubes/qubes-receive-updates usr/lib/qubes/qubes-export-repo-keys; do
         if [ -f "$f" ]; then sha256sum "$f" | sed "s|^|$t |"; else echo "$t (absent) $f"; fi
     done)
    rm -rf "$d"
done
cd "$L/src/qubes-core-admin-linux" || exit 1
for b in r2-main r2-bd41250 r2-v2; do
    for f in dom0-updates/qubes-dom0-update dom0-updates/qubes-receive-updates dom0-updates/qubes-export-repo-keys; do
        if git cat-file -e "$b:$f" 2>/dev/null; then
            echo "git $b $(git show "$b:$f" | sha256sum | cut -d' ' -f1)  $f"
        fi
    done
done
sha256sum "$L"/rpms/*/qubes-core-dom0-linux-4.4.1-1.*.x86_64.rpm "$L"/rpms/*/qubes-core-dom0-linux-kernel-install-4.4.1-1.*.x86_64.rpm
