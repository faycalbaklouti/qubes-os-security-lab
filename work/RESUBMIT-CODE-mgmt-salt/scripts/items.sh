#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
Q=$R/JUDGE-QUEUE
echo "=== EXP-U45 item"; cat $Q/items/EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr.json; echo
ls -la $Q/done $Q/held $Q/claimed | grep -i 'EXP-U45' | head
echo "=== RESUBMIT-CODE-core-admin-w2b-1018 item"; cat $Q/items/RESUBMIT-CODE-core-admin-w2b-1018.json; echo
echo "=== its done note"; sed -n 1,60p $Q/done/RESUBMIT-CODE-core-admin-w2b-1018.md 2>/dev/null | cut -c1-400
echo "=== lane dir layout of a finished RESUBMIT lane"
ls -la $R/RESUBMIT-CODE-core-admin-w2b/ | head -30
ls -la $R/RESUBMIT-CODE-core-admin-w2b/PR-1018/ 2>/dev/null | head -30
