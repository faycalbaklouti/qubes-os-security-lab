#!/bin/bash
# EXP-U25-ver: copy the generic lab helpers (console exec, QMP input, LUKS unlock) from EXP-U25's bin and repoint them
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; S=/srv/qubes-lab/runs/EXP-U25/bin
for f in d0.py ui.py unlock-wait.py hvc1-intr.py; do
  sed -e 's#/root/u25/tmp#/root/u25v/tmp#g' -e 's#/srv/qubes-lab/runs/EXP-U25/#/srv/qubes-lab/runs/EXP-U25-ver/#g' $S/$f > $W/bin/$f
  chmod 755 $W/bin/$f
  echo "$f: $(sha256sum < $S/$f | cut -c1-16) -> $(sha256sum < $W/bin/$f | cut -c1-16)"
done
[ -f $W/keys/lab_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C exp-u25-ver-lab -f $W/keys/lab_ed25519
ls -la $W/bin $W/keys
echo "## load"; uptime; ps -eo pid,pcpu,pmem,etimes,args --sort=-pcpu | head -8 | cut -c1-200
free -g | head -2
