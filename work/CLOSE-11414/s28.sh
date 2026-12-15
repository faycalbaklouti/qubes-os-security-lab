#!/bin/sh
cd /srv/qubes-lab/tracker || exit 1
echo "now=$(date -u +%FT%TZ) HEAD=$(git rev-parse --short HEAD)"
echo "===== history of ops/tools/style_gate.py"; git log --format='%h %cI %an | %s' -- ops/tools/style_gate.py | cut -c1-200
echo "===== ops/tools/style_gate.py"; cat ops/tools/style_gate.py
echo "===== who calls it"; git grep -n -I "style_gate" -- . ':!ops/tools/style_gate.py' | cut -c1-260 | head -40
echo "===== publish_and_push.py"; cat ops/tools/publish_and_push.py | cut -c1-240
echo "===== publish_proof.py head"; sed -n '1,60p' ops/tools/publish_proof.py | cut -c1-240
echo "===== gate-commit-push.py: style lines"; f=$(git ls-files | grep -E "gate-commit-push" | head -1); echo "$f"; grep -n -i -E "style|README|index|proofs" "$f" | cut -c1-240 | head -40
