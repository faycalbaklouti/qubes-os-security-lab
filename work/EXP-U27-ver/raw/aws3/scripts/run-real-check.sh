#!/bin/bash
# EXP-U27-ver: run real-save-check.py on the three trees that matter (Fedora 41 container, no network)
B=/srv/qubes-lab/runs/EXP-U27-ver/build; IMG=localhost/track-c-8481-f41:latest
for t in f1-main f1-rel f1-on-999; do
  echo "== $t ($(git -C $B/src rev-parse --short $t))"
  cp $B/real-save-check.py $B/wt/$t/real-save-check.py
  podman run --rm --network none -v $B/wt/$t:/src $IMG bash -c "cd /src && PYTHONPATH=test-packages:. python3 real-save-check.py 2>&1 | tail -n 6"
  rm -f $B/wt/$t/real-save-check.py
done
