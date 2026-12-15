#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cat $R/JUDGE-QUEUE/README.md
echo '=== post_apply.py locations'
ls -la $R/post_apply.py $R/JUDGE-QUEUE/post_apply.py $R/*/post_apply.py 2>/dev/null | head
find $R -maxdepth 2 -name 'post_apply.py' 2>/dev/null | head
find /srv/qubes-lab -maxdepth 3 -name 'post_apply.py' 2>/dev/null | head
echo '=== items mentioning new-issue / new-pr'
grep -l '"new-issue"' $R/JUDGE-QUEUE/items/*.json $R/JUDGE-QUEUE/done/*.json 2>/dev/null | tail -6
grep -l '"new-pr"' $R/JUDGE-QUEUE/items/*.json $R/JUDGE-QUEUE/done/*.json 2>/dev/null | tail -6
