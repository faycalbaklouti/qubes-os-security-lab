
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11408
cat queue-item.json; echo
diff body.tmpl.md body.md
grep -n -i -E 'review list|model line|tmpl|last round' ../NOTES.md | head -20
