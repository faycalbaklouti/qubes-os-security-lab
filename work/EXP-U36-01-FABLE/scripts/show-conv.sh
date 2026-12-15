#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R/JUDGE-QUEUE
echo '=== items that mention an issue-number placeholder'
grep -l -i 'ISSUE_NUMBER\|ISSUE_URL\|<ISSUE\|issue number\|after the issue' items/*.json 2>/dev/null | head -20
echo '=== snippets'
grep -h -o -i '.\{160\}ISSUE_NUMBER.\{200\}' items/*.json 2>/dev/null | head -6
grep -h -o -i '.\{200\}after the issue.\{200\}' items/*.json 2>/dev/null | head -6
echo '=== POST-PREJUDGE.template.md'
cat $R/OPS-POST-APPLY/POST-PREJUDGE.template.md | head -120
