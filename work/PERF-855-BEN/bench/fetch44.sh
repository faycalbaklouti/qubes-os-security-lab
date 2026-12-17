#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/PERF-855-BEN
mkdir -p "$L/results44"
timeout 300 ssh -F /srv/e2e/p855/vm/mux/ssh_config dom0 \
    'tar -C /root/p855 -czf - results logs SWAP.log void-run44b-doubled run44.sh run44b.sh session44.sh bench44.py checks44.sh setup44.sh integ44.sh pcilive44.sh pvhflow44.sh pvhflow-both44.sh pvhflow-detach44.sh void-run44b.sh 2>/dev/null' \
    > "$L/results44/lab-p855.tgz"
tar -tzf "$L/results44/lab-p855.tgz" | wc -l
sar -u -f /var/log/sysstat/sa17 -s 14:30:00 > "$L/results44/host-sar.txt" 2>&1
sha256sum "$L/results44/lab-p855.tgz"
