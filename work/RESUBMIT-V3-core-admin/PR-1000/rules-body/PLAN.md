# PLAN: body correction for RESUBMIT-V3-core-admin-PR-1000-rules (round 3)

Author: Claude Opus 5.5, 16 Dec 2026. Code, commits and tree stay as they are (tree 4a031e1883fe1fc82abddb701e2534179a0dd2a3; shape round RESUBMIT-V3-core-admin-PR-1000-rules-shape round 1 clean). Title stays `Save firewall rules cloned from the disposable template [sec:mid]` and goes into the prose round. Proof page stays the published one (tracker f85ca0e2, proofs/QubesOS__qubes-core-admin__1000-r3/README.md), which says the 14 Dec live test ran the earlier form of commit 1; the folds quote the 14 Dec record it links (d3629c55, proofs/QubesOS__qubes-core-admin__1000-r2).

## What the orchestrator decided (ORCHESTRATOR-DECISIONS.md, 18:13Z), and what this plan does

1. No live re-run: both comparison forms decide the same for every input, because `Firewall.__eq__` compares `.rules` (qubes/firewall.py:460-463). The text names the earlier form wherever it reports the live run, and says the unit test covers the current comparison.
2. and 4. Every sentence that tells how it was tested or gives CI results sits in the bold "Testing and verification" fold. The visible security grounds keep one clause of what was shown (pings only), as D2.1 item 2 and D4.1 require for a `sec` item.
3. "a package built from `release4.3` plus this change" and "With this change, the same steps" become "plus the earlier form of this change" and fold captions that name the earlier form.
5. Accepted as is (the pipeline's generated table); nothing here.

## Decisions

- Visible "shown" clause: A, one clause ("This was shown on Qubes OS 4.3.2: the named disposable could send pings despite the restriction."), run details in the bold fold. B (no mention) rejected: a `sec` item's grounds must say what was shown.
- Naming what ran: A, "the earlier form of this change", with one sentence on why it still counts (`Firewall.__eq__`) and one that the unit test covers the current comparison. B (no reason) rejected: a maintainer would ask why the run still counts.

## Folds (FACTS.md, "Folds below the Testing fold")

Four plain folds below the bold one, each with the recorded commands and only the decisive output: before (signed 4.3.55-1), after (earlier form), normal use (earlier form), CI's commands on each commit. Commands come from the run script with its variables filled in from the script itself; output from the run logs; left-out lines are marked `...`; nothing is reconstructed that the script didn't run. The explanation of the CI failures is in the bold fold, not under the CI block.

## Sequence (the only one)

1. prose_writer.py --kind pr-body writes the body from FACTS.md, the final diff and the three examples.
2. The lane adds two things from its records: the proof permalink in place of PROOF_URL, and the closing sentence `Written with AI assistance: ...` from the item's models record (the text writer named is the model prose_writer.py reports).
3. One cut-only `council.py --kind prose` round (RESUBMIT-V3-core-admin-PR-1000-rules-body, round 1) reviews that complete text and the title.
4. Only the critic's cuts are applied. If a required fact would need restoring, or a FAIL needs more than a cut, the corrected text goes back to a further prose round before it is queued; nothing is added after the last review.
5. style-check --kind pr-body on the final text and title; 0 FAIL; every WARN answered in RESPONSES.md.
6. Item updated in place: same tree, bundle and head; new body; "priority": "maintainer"; council records added; notes answer points 1-5.
