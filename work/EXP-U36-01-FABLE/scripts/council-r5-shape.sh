#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
L=/srv/lanes/EXP-U36-01-FABLE
git -C $L/work/qubes-core-admin rev-parse HEAD^{tree} > $L/shape-tree.txt
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 5 --kind shape --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-fable-5-2 \
  --question "This is the final tree 38f107f496626a5c92541174a4bcc3f8f54e8b49 (fix.patch; the whole checkout is at /srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin on branch fix/active-template-pre-set). Read qubes/vm/appvm.py, qubes/vm/dispvm.py, qubes/vm/mix/net.py, qubes/vm/mix/dvmtemplate.py, qubes/__init__.py (property.__set__) and qubes/events.py there, and the two add-ons named in SHAPE-CONTEXT.md. Is there a hunk, branch, docstring line or test line that should go?" \
  --context $L/SHAPE-CONTEXT.md --context $L/shape-tree.txt \
  $L/fix.patch > $L/council-r5.log 2>&1
echo "COUNCIL_EXIT round=5 rc=$?"
tail -8 $L/council-r5.log
