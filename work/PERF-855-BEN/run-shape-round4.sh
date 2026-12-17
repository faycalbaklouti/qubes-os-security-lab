#!/bin/bash
# Round-4 shape review of PERF-855-BEN-qubespr on tree d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7 (branch perf855-qpr4).
# Needs /srv/lanes/council/PERF-855-BEN-qubespr/GRANT-ROUND-4 from the orchestrator (council.py caps items at 3 rounds).
set -u
D=/srv/lanes/PERF-855-BEN/council-in-qubes
cd $D
git -C /srv/lanes/PERF-855-BEN/tmp/wt-qpr4 rev-parse HEAD^{tree}
python3 /srv/lanes/council.py --item PERF-855-BEN-qubespr --round 4 --kind shape --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-opus-5-5 --context $D/CONTEXT-shape4.md $D/series4.patch $D/shape-check4.txt
