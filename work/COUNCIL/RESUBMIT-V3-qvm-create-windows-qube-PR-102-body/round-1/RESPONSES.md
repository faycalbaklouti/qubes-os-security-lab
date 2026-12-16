# Round 1 (prose) responses (author: Claude Opus 5.5)

Cut critic and reader: openai/gpt-6.3-astra. RESULT clean. The cut text is taken as the text (`PR-102/body-r1.md`),
with these changes only:

## Restored (a cut removed or changed a required fact)

1. "On Qubes OS 4.3.2, `install.sh` from `master` printed ..." -> "On Qubes OS 4.3.2, I observed `install.sh` from `master`
   print ... and install ...". The cut removed "I observed", which is the "what was shown" part of the security grounds
   (D4.1). Without it `style-check --sec` fails `security-grounds: missing: what was shown`. The cut's other wording
   ("atop the signed history") is kept; "installed" becomes "install" for the grammar of the restored verb.
2. "The installer's out-of-band key check therefore can't catch a tampered HEAD." -> "The out-of-band key check that the
   installer asks for therefore can't catch a tampered HEAD." The cut changed the claim: the installer performs no
   out-of-band check, it asks the user to do one (its prompt: "Please check for a "Good signature" from GPG (Verify it
   out-of-band if necessary)"). The cut's "therefore" is kept.

## Deleted (quoted by the reader in answer 6, holding no required fact)

3. "Every HEAD with that history passes, and the "Good signature" line is the same for all of them." The preceding
   sentence (the root commit is verified, not HEAD) and the next one carry the point.
4. "The current tip `3da35c5` passes." The testing fold states it (normal use: Marek's signature on `3da35c5`).
5. The disclosure sentence was also quoted; it stays, as the round's instructions say.

## Reader's other answers

- Answer 5 (how the user verifies the key; the web-merge restriction) is what the fourth paragraph says; nothing to add.
- Answer 7 (cases on Qubes itself, dom0 untouched on failure, a substituted key): the fold and the "After" trace show
  that nothing was written; the substituted-key case ran on the command level and is on the proof page
  (`key-cases.log`), as FACTS.md places it.

## Open after this round

The testing fold has eight short sentences; the user's standard is three to five. Round 2 asks the cut critic to bring
it within that by cutting or merging (context note `PR-102/prose-round2-note.md`).

style-check on `body-r1.md` (`--kind pr-body --sec`): 0 failures, 1 warning (W12, two possessives in "from the clone's
HEAD into dom0's `/usr/bin`").
