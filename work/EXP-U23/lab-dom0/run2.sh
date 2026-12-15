#!/bin/sh
# EXP-U23 second property-test pass (harness with flush + reused snapshots + XML diffs)
cd /root/completion-20261212/EXP-U23 || exit 1
python3 proptest.py --sources sys-audio --allowed --tag full2-audio
python3 proptest.py --sources sys-gui --allowed --matrix --fuzz 1500 --tag full2-gui
python3 proptest.py --sources e2e-u23-rmgmt --allowed --matrix --fuzz 1000 --tag full2-rmgmt
date -u > DONE-full2-all
