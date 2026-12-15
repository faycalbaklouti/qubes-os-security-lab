#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212
echo "== submissions.md (qubes-manager lines)"; grep -n -i 'qubes-manager' /srv/qubes-lab/tracker/docs/submissions.md | cut -c1-220
echo "== submissions.md (rich text / escape / plain text)"; grep -n -i -E 'rich.?text|escape|plain text|template description' /srv/qubes-lab/tracker/docs/submissions.md | cut -c1-220
echo "== queue dirs mentioning rich text or escape_for_rich_text"
grep -l -i -E 'rich.?text|escape_for_rich_text|escape-rich-text' JUDGE-QUEUE/items/* JUDGE-QUEUE/held/* JUDGE-QUEUE/done/* 2>/dev/null
ls -d JUDGE-QUEUE/claimed/*rich* JUDGE-QUEUE/claimed/*U38* 2>/dev/null
echo "== snapshot: our qubes-manager items"
python3 -c "import json;d=json.load(open('GITHUB-SNAPSHOT/INDEX.json'));print('taken_at',d.get('taken_at'));items=d.get('items',d) if isinstance(d,dict) else d;[print(i.get('url'),i.get('type'),i.get('title')) for i in (items if isinstance(items,list) else []) if 'qubes-manager' in (i.get('url') or '')]"
