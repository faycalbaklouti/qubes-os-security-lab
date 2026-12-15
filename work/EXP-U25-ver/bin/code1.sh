#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U25-ver; cd $W/src/qubes-dist-upgrade || exit 1
F=scripts/qubes-dist-upgrade-r4.3.sh
echo "### file: $F at $(git rev-parse HEAD), $(wc -l < $F) lines"
echo "### grep lvm"; grep -n -i -E "lvm|vgimport|devices|vgs|global_filter" $F
echo "### git log -S vgimportdevices"; git log --format='%h %cI %an %s' -S'vgimportdevices' -- .
echo "### git log -S 'LVM devices cache'"; git log --format='%h %cI %an %s' -S'LVM devices cache' -- .
C=$(git log --format='%h' -S'vgimportdevices' -- . | tail -1)
echo "### first commit with vgimportdevices: $C"; git show --stat --format='%H%n%an <%ae>%n%cI%n%s%n%n%b' $C | head -40
git show $C -- $F | head -80
echo "### lines 80-130 (shutdown_nonessential_vms)"; sed -n '80,130p' $F
