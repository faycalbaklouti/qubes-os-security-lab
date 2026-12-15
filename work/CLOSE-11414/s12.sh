#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo "===== RESUBMIT-CODE-core-admin/PR-1033"; ls -la --time-style=+%H:%M $R/RESUBMIT-CODE-core-admin/PR-1033/ | cut -c1-110
echo "--- DECISION.md"; cat $R/RESUBMIT-CODE-core-admin/PR-1033/DECISION.md
echo; echo "===== RESUBMIT-CODE-core-admin: lane files"; ls -la --time-style=+%H:%M $R/RESUBMIT-CODE-core-admin/ | cut -c1-110 | head -40
echo "--- STATUS"; cat $R/RESUBMIT-CODE-core-admin/STATUS 2>/dev/null
echo "--- mentions of 1033 / 11414 in its notes"; grep -n -E "1033|11414" $R/RESUBMIT-CODE-core-admin/*.md 2>/dev/null | cut -c1-400 | head -30
echo; echo "===== RESUBMIT-CODE-core-admin-w2d/PR-1026"; ls -la --time-style=+%H:%M $R/RESUBMIT-CODE-core-admin-w2d/PR-1026/ | cut -c1-110
echo "--- DECISION.md"; cat $R/RESUBMIT-CODE-core-admin-w2d/PR-1026/DECISION.md
echo "--- PLAN.md"; cat $R/RESUBMIT-CODE-core-admin-w2d/PR-1026/PLAN.md
echo "--- w2d STATUS"; cat $R/RESUBMIT-CODE-core-admin-w2d/STATUS 2>/dev/null; ls -la --time-style=+%H:%M $R/RESUBMIT-CODE-core-admin-w2d/ | cut -c1-110 | head -30
echo; echo "===== gate_push.py head"; sed -n '1,40p' /srv/qubes-lab/tracker/ops/tools/gate_push.py | cut -c1-200
