#!/bin/bash
# mk-real.sh: bare mirror of the genuine upstream repo (signed tip), served from a file:// path in the offline lab
set -e
W=/srv/qubes-lab/runs/completion-20261212/L7b/q102; cd $W
rm -rf real.git; git clone -q --bare https://github.com/ElliotKillick/qvm-create-windows-qube real.git
git -C real.git log --oneline -1
tar czf real.git.tgz real.git; sha256sum real.git.tgz
