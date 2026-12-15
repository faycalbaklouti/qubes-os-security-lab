#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 1 --kind plan --repo QubesOS/qubes-core-admin --author anthropic/claude-fable-5-2 --question "Which option would marmarek and ben-grande take: A (qubes-core-admin sets active_template in a property-pre-set:template handler), B (both add-ons skip property-set:template for a qube that is not halted) or another one? For A: is one shared function called from AppVM and DispVM pre-set handlers the shape they would write, and is it right to leave apply_deferred_template() and the add-ons untouched? Is [sec:low] the right tag for the issue and the PR, or is this a plain bug under the Qubes threat model?" --context /srv/lanes/EXP-U36-01-FABLE/CONTEXT-plan.md /srv/lanes/EXP-U36-01-FABLE/PLAN.md > /srv/lanes/EXP-U36-01-FABLE/council-r1.log 2>&1
echo "COUNCIL_EXIT round=1 rc=$?"
tail -8 /srv/lanes/EXP-U36-01-FABLE/council-r1.log
