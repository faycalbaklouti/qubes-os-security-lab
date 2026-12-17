set -e
cp /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/SUMMARY.md /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/SUMMARY.prev-$(date -u +%Y%m%dT%H%M%SZ).md
cat /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/ben-threads-2/SUMMARY-section.md >> /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/SUMMARY.md
grep -n '^## ' /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/SUMMARY.md | tail -3
wc -l /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/SUMMARY.md
