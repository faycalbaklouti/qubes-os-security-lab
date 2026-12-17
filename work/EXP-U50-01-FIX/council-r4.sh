#!/bin/bash
# Round 4 (shape) of EXP-U50-01-FIX on tree 7e7af6c7a0b40073c296b864dd6ac28127184c67.
# Runs only after the orchestrator wrote /srv/lanes/council/EXP-U50-01-FIX/GRANT-ROUND-4.
set -eu
W=/srv/lanes/EXP-U50-01-FIX/work
[ -e /srv/lanes/council/EXP-U50-01-FIX/GRANT-ROUND-4 ] || { echo "no GRANT-ROUND-4"; exit 1; }
[ "$(git -C /srv/lanes/EXP-U50-01-FIX/tmp/qrexec rev-parse 'fix/prompt-wait-while-covered^{tree}')" = 7e7af6c7a0b40073c296b864dd6ac28127184c67 ] || { echo "the branch tree changed"; exit 1; }
cd $W
python3 /srv/lanes/council.py --item EXP-U50-01-FIX --round 4 --kind shape --repo QubesOS/qubes-core-qrexec --author anthropic/claude-opus-5-5 --context $W/shape-context-r4.md $W/patch-final/0001-Restart-the-prompt-s-wait-when-a-qube-window-covers-.patch $W/patch-final/0002-tests-cover-the-confirmation-prompt-with-a-qube-wind.patch
