#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/R44-LAB-EXP-U36-20261217/proof-for-publish/QubesOS__EXP-U36-live-verdict || exit 1
sec() { printf '\n===== %s\n' "$1"; }
sec "A. sessions: model records and command"
cat verdict/VERDICT-GPT.models; echo; cat verdict/B/VERDICT-GPT-B.models; echo; cat verdict/B/command.txt
sec "A2. attempt1 events tail"
tail -c 1500 verdict/gpt-events-attempt1.jsonl; echo
sec "A3. attempt2 transcript: roles, models, tool names"
python3 - verdict/gpt-transcript-attempt2.jsonl verdict/subagent-transcript-attempt2.jsonl verdict/B/gpt-transcript-B.jsonl <<'PY'
import json, sys, collections
for p in sys.argv[1:]:
    roles = collections.Counter(); models = collections.Counter(); tools = collections.Counter(); n = 0
    for line in open(p):
        line = line.strip()
        if not line: continue
        try: ev = json.loads(line)
        except Exception: continue
        n += 1
        s = json.dumps(ev)
        msg = ev.get('message') if isinstance(ev.get('message'), dict) else ev
        r = msg.get('role') if isinstance(msg, dict) else None
        if r: roles[r] += 1
        m = msg.get('model') if isinstance(msg, dict) else None
        if m: models[m] += 1
        for key in ('"name": "', '"toolName": "'):
            i = 0
            while True:
                i = s.find(key, i)
                if i < 0: break
                j = s.find('"', i + len(key)); tools[s[i+len(key):j]] += 1; i = j
    print(p, 'events', n, 'roles', dict(roles), 'models', dict(models), 'names', dict(tools.most_common(12)))
PY
sec "A4. input heads"
head -c 700 verdict/gpt-input.md; echo; echo ---; head -c 700 verdict/B/gpt-input-B.md; echo
sec "B. Suppressed"
grep -rn -i "suppress" proof-raw/06/ verdict/B/VERDICT-GPT-B.md verdict/B/gpt-input-B.md | cut -c1-400 | head -40
sec "B2. jcount06.sh and 06-B3.sh"
cat proof-raw/plan/kit/bin/jcount06.sh; echo ---; cat proof-raw/plan/kit/steps/06-B3.sh
sec "B3. 06-B3 log count lines"
grep -n -i "count\|stored\|RateLimit\|journald\|COUNT\|lines" proof-raw/06/06-B3-B-u36v.log | cut -c1-300 | head -60
sec "B4. verdict B on 06 (c)"
grep -n -i "(c)\|06-3\|single-sender\|control" verdict/B/VERDICT-GPT-B.md | cut -c1-500 | head -30
sec "C. item 01 states A1..A9 in B logs"
grep -n "STATE \[A\|^[0-9a-f]\{8\}-\|qubes_dom0/vm-\|ident\|root" proof-raw/01/01-B1-B-u36v.log | cut -c1-200 | head -80
sec "C2. verdict B on A6 A7"
grep -n "A6\|A7\|identity" verdict/B/VERDICT-GPT-B.md | cut -c1-600 | head -20

