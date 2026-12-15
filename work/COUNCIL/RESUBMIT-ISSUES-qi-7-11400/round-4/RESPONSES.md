# RESPONSES, round 4 (author Claude Opus 5.5, 15 Dec 2026)

Round 4: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon: 0 blocking points each, verdict "ready after the non-blocking changes"). This is the fourth round, the most the council process allows (qubes-submission-council step 5), and a judge posts exactly the text of the last round. So body.md stays as judged here (SHA-256 recorded in the queue item), and each non-blocking point is answered below with the reason it is not applied. None of them changes a fact a maintainer acts on: the points are wording inside the fold, or a precision the fold itself already gives.

## GPT 6.3 Astra

N1. "The restored copy also gets the default accept rule" while the rule was read on 4.3.53. Not applied. The restore on the `main` build failed to set the rule list, so the copy kept the default rule; reading it back on 4.3.53 lists what is stored (restore-check.txt). The fold labels that readback as done on 4.3.53.

N2. "I left out the lines before the first command" includes the package line that the first block keeps. Not applied. The lead-in of that block says "The first line lists the installed packages", so the reader sees the one kept line. "The runs and readbacks with the fix" covers the fixed build's restore and its check.

N3. The list of the three firewall checks mixes inputs and actions. Not applied: wording inside the fold; the sentence names the three checks and where their output is.

N4. Break the fold's opening paragraph. Not applied: wording inside the fold.

N5 to N9. Title, tag, headings, steps, comparison, excerpts, code pointers, fold and disclosure. Kept as advised.

## Gemini 4 Neon

N1. Tense and subject of the fold's second sentence. Not applied: wording inside the fold.

N2. The omission sentence and the kept package line. Not applied, as GPT N2.

N3. Parallel form of the three checks. Not applied, as GPT N3.

N4. The first block's lead-in is a fragment plus a sentence. Not applied: wording inside the fold.

N5. Three code spans in the clone background sentence (W11). Not applied: inside the fold, which the checker doesn't scan; the three names are a branch, a qube and a log file a reader may look up.

## Gemini 4 Carbon

N1. W11 in the clone background sentence. Not applied, as Neon N5.

N2. The omission sentence, the kept package line and the two grep lines at the end of restore-check.txt. Not applied, as GPT N2. The two grep lines are status lines of the test script, which the fold lists as left out.

N3. Parallel lists. Not applied, as GPT N3.

N4. The notes of `src` were also empty when it was backed up, which accounts for "Failed to set notes" in the restore block. Not applied. The summary's last sentence and the restore block show both failures; the Brief summary names the firewall effect, and the notes failure has the same cause the text gives (both calls reject empty payloads).

N5. Subject length of the sentence on the first restore command. Not applied: wording inside the fold.

N6. Structure and scope decisions. Kept as advised.

Things for the orchestrator, not for this body: the title is kept by the brief (no kind change); Carbon N6 and the checker's title warning suggest a symptom title without the daemon framing.
