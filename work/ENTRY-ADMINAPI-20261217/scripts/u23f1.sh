
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
grep -n -A22 'def setter_disposable_template' qubes-core-admin@main/qubes/vm/__init__.py | head -30
echo "#### diff of that setter 4.3 vs main"; diff <(grep -n -A22 'def setter_disposable_template' <email>/qubes/vm/__init__.py) <(grep -n -A22 'def setter_disposable_template' qubes-core-admin@main/qubes/vm/__init__.py) && echo same
cd /srv/qubes-lab/runs/completion-20261212
echo "#### EXP-U23 finding-01 mentions of sys-gui / other callers / general fix"; grep -n -iE 'sys-gui|gui domain|other caller|any caller|general|variant|management_dispvm|property\.Set' EXP-U23/finding-01/report.md | head -30
echo "#### EXP-U23-ver on f01"; grep -n -iE 'sys-gui|gui domain|variant|general|default_dispvm' EXP-U23-ver/SUMMARY.md | head -30
echo "#### JUDGE-QUEUE items for EXP-U23-01"; ls JUDGE-QUEUE/items JUDGE-QUEUE/done JUDGE-QUEUE/held JUDGE-QUEUE/claimed 2>/dev/null | grep -iE 'U23|default_dispvm|restore' | head
