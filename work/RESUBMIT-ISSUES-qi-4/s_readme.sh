#!/bin/bash
cd /srv/qubes-lab/tracker || exit 1
echo "READMEs with a Models used line: $(grep -l 'Models used:' proofs/*/README.md 2>/dev/null | wc -l) of $(ls proofs | wc -l)"
f=$(grep -l 'Models used:' proofs/*/README.md | tail -1); echo "== $f"; tail -6 "$f"
ls -t proofs | head -5
