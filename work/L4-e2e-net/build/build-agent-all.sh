#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/L4-e2e-net/build
b(){ nice -n 10 bash agent-rpm.sh l4-43-pr$1 l4pr$1 /srv/qubes-lab/runs/completion-20261212/L4-e2e-net/build/rpm-pr$1 > logs-build-pr$1.log 2>&1; echo "pr$1 rc=$?"; }
(b 704; b 705; b 706) & (b 709; b 710; b 711) & wait; echo ALL_DONE
