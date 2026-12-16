# Responses, round 2 (plan for the hold fixes), author Claude Opus 5.5

## Blocking

1. "The only visible sign ...". Accepted, fixed in the owner (FACTS.md). The test didn't watch the GUI on screen, so the code and rc=0 show that Detect lists the names and both runs report success, but not that nothing else is visible. FACTS.md now says what was shown and tells the writer not to claim an "only" sign.

2. Highstate sentence. Accepted, fixed in FACTS.md. The cited page was the grains page, and "runs them" went past what the docs say. FACTS.md now cites the execution-modules page (https://docs.saltproject.io/en/latest/ref/modules/index.html: modules in `_modules/` "will be synced to the minions when ... state.highstate" is called), marks it as documented behaviour that wasn't tested, and says no highstate ran.

3. "Until #2 is merged". Accepted. The workaround now reads "until you run a version with the fix from #2".

4. Re-run the writer. Accepted. Facts changed, so the orchestrator's rule applies: prose_writer.py writes the body again from the corrected FACTS.md in a clean context (same three examples as before), then one cut-only prose round, style-check, and up to three prose rounds in total.

## Non-blocking

- Lead with the impact, version line, short causes, steps vs function-level test, one-sentence disclosure. Handled in FACTS.md for the writer. The version line is now "main 53da352 (13 Aug 2026), the version tested". The disclosure is one sentence. The fold must say the buttons weren't clicked. The cause list stays as one sentence per cause because the brief asks for a cause pointer and the facts the maintainer needs. The writer and the cut round decide the lead order.
- Evidence placement and order. Kept: three lines, environment, scratch folders, no highstate and the proof link all go in one fold. The order conditions are in the item notes.
- Attribution. The new `models` keys separate the GPT 6.3 Astra prose cuts from this lane's hold-fix work and keep every existing key. quBSD#13 gets the proof-link update from models_step.py, onion-grater#15 the #16 dependency, and bsd-guests stays a separate follow-up.
- Gizooyx conventions. Noted. The repository has only our two items, so the examples stay the ones the first writer run used.
