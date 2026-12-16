# Round 1 responses (plan), mirage/shared-memory-ring#45 - author Claude Opus 5.5

## BLOCKING
1. Quoted sentence still claims unit-test coverage: accepted. The sentence stays word for word, followed at once by a plain correction: the unit tests don't cover the wrap; a separate in-process test reproduced it on main and passed with #46, with a link to the comment that holds it.
2. Proof README ends "The unit tests cover that arithmetic": accepted as a defect, out of this lane's reach (tracker read-only). The issue links the proof page only for the live firewall runs and links our comment for the wrap test; the README correction goes to the orchestrator as a follow-up in SUMMARY.md and the item notes.
3. Disclosure: accepted. The body ends with the one-sentence disclosure; the pipeline adds the model table to the proof page.

## NON-BLOCKING
1. Title attributes the allocation failure: accepted in substance: "An impossible producer index from the peer crashes qubes-mirage-firewall [bug:mid]".
2. Lead with the practical effect (client qube or net qube crashes the firewall): accepted.
3. "walk slots that don't exist" -> "process more entries than the ring holds": accepted.
4. Wrap sentence wording: accepted, kept secondary.
5. "Both cases pass with #46": accepted.
6. One plain fold, drop editing note and patch section: accepted.
7. Cite examples individually: accepted in PLAN.md.

Choice: B with the explicit correction.
