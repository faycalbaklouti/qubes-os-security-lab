# RESPONSES, prose round 2 (cut-only), QubesOS/qubes-core-admin#1041 body

Author of the body: Claude Fable 5.1 (prose_writer.py), with the disclosure sentence added by this lane (Claude Opus 5.5). Critic: GPT 6.3 Astra (cut and reader). RESULT: clean.

## Cuts

1. REPLACE "The runs were on ... labels and timestamps." WITH "I tested on Qubes OS 4.4.1 (development) under KVM, where ...". Taken as is. No fact lost: the release, KVM, and the reverted run matching stock line for line all stay.
2. REPLACE "With this commit, a halted qube's template change ..." WITH "With the patch, a halted qube switches templates at once, ...". Taken as is. All four normal-use checks stay.

Restored after the cut: nothing. Words changed after the cut: none. The final body.md is byte-identical to round-2/cut-body.md.

## Reader

- Answer 5 asks what happens if a later `pre-set` handler refuses the change. The body states that limitation visibly ("A later `pre-set` handler can still refuse the change after `active_template` has been set."), and the maintainer's review thread discusses it. Nothing to add: the rejected-change case wasn't tested, and the body doesn't claim it was.
- Answer 6 quotes only the disclosure sentence, which always stays.
- Answer 7: the reader would open the spoiler to see the denial after the switch and access after restart. Both are in the spoiler and the folds (before and after A2, and "the tags follow the new template at shutdown").
