#!/bin/bash
set -e
SRC=/srv/qubes-lab/runs/EXP-U11/src/upstream-pv/xenvif
cd $SRC
git config user.name >/dev/null || git config user.name "faycalbaklouti"
git config user.email >/dev/null || git config user.email "uugzozefng@proton.me"
mk() { # mk BRANCH BASE
    git checkout -q -B $1 $2
    python3 /srv/qubes-lab/runs/EXP-U11/f01/mkpatch.py
    git commit -q -a -F /srv/qubes-lab/runs/EXP-U11/f01/commit-msg.txt
    git log --oneline -1
}
mk u11/gso-rx-length c042e3b5beb149ab176bfffe785321388632540f
mk u11/gso-rx-length-qubes-pin 94853a036fb318fb1eec481ac3fb9d01d0a90cdf
git checkout -q master
mkdir -p /srv/qubes-lab/runs/EXP-U11/f01/patch
git format-patch -q -1 u11/gso-rx-length -o /srv/qubes-lab/runs/EXP-U11/f01/patch
git diff c042e3b5beb149ab176bfffe785321388632540f u11/gso-rx-length --stat
git diff c042e3b5beb149ab176bfffe785321388632540f u11/gso-rx-length
