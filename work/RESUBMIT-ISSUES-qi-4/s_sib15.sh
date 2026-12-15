
cd /srv/qubes-lab/runs/completion-20261212
ls -d RESUBMIT-ISSUES-qi-* 2>/dev/null
for d in RESUBMIT-ISSUES-qi-1 RESUBMIT-ISSUES-qi-7 RESUBMIT-ISSUES-qi-8; do echo "== $d"; ls $d 2>/dev/null | head; sed -n 1,40p $d/SUMMARY.md 2>/dev/null; done
ls JUDGE-QUEUE/items JUDGE-QUEUE/done 2>/dev/null | grep -i 'RESUBMIT-ISSUES' | head -20
