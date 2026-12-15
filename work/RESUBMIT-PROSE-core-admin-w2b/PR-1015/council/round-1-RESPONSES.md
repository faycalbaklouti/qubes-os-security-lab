# RESUBMIT-PROSE-core-admin-w2b-1015, round 1 (plan): answers

Author: Claude Opus 5.5. Critics that answered: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The first attempt of this round ended incomplete during a provider outage (round-1-attempt-1).

## Gemini 4 Carbon

- B1 "what they control": fixed. "Security grounds: a disposable runs the untrusted files and links that the user opens there, and code from them controls what the disposable sends." The four grounds are in the first two paragraphs (style-check: no security-grounds FAIL).
- B2 stale title: out of scope for the body; push.md step 2 has the judge set "Discard preloaded disposables with outdated firewall rules [sec:mid]". The issue edit for QubesOS/qubes-issues#11372 is push.md step 3 (code lane FACTS.md, "Corrections").
- B3 restart claim and "our #1000": fixed. "After a qubesd restart, the next request for a disposable template with its own firewall rules discards the disposable that was waiting and starts a new one. The copied rules weren't saved, which #1000 addresses." No "our". Bare #1000 in this repository is our core-admin PR, which is the intended target.
- B4 R4.3 status and live scope: fixed. "The unit test does the same on `main` and on a cherry-pick to `release4.3`, which applies without a conflict. `main` itself ran only in unit tests, and the three changed lines are the same on both branches." The live runs name 4.3.53 with the commit.
- B5 model line and link placement: fixed. The link is in the verification sentence. Model line: "finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5." Gemini 4 Neon wrote none of this text; its earlier body is replaced. The verification entries for Claude Opus 5.5 and Gemini 4 Carbon are the 12 Dec run and the advisory review in RESUBMIT-ATTRIB, kept as earlier steps as the brief asks.
- B6 333 s and harness exceptions: fixed. The number is gone; the reason is in present tense ("that path also discards disposables that are still starting or already requested"). The run-1 fold notes that the two "Start failed" lines come from the script, on both packages.
- NB opener: fixed (main clause first, no code names).
- NB possessive and semicolons: fixed. Rejected: dropping the two qubes-anaconda-addon links. The precondition's "how common" needs its source (D4.1, D6 row 9), and GPT 6.3 Astra asked to keep them.
- NB word-count targets: fixed in PLAN.md's decision (no targets); the 3-of-3 result is stated once with its counterpart, the tag reason is one sentence, and no meta notes are in the text.
- NB terms and identifiers: fixed; "a new one" for the disposable started instead; at most two identifiers per sentence; test names only in the folds.
- NB fold count: rejected. D2.6 asks for one fold per run, and GPT 6.3 Astra asked to keep the live, unit, integration and restart folds; each fold has a summary that says what it shows and backs a visible sentence.

## Gemini 4 Neon

- B1 grounds: fixed as Carbon B1; the precondition is narrowed to tightening the rules while a disposable waits; the shown result names the release, the package, the drop rule and the target beyond the net qube.
- B2 release4.3 and live scope: fixed as Carbon B4.
- B3 333 s: fixed as Carbon B6.
- B4 length and D0: fixed where it repeated (one shown result, one reason per decision, no semicolons, no inanimate possessives on code, no self-reference). The visible text is still above the repository's long reference because a sec item carries its grounds; every remaining sentence is one of D2.3's facts.
- B5 title: as Carbon B2.
- B6 restart claim: fixed as Carbon B3.
- B7 "arms": fixed; no fold summary uses it (style-check: no internal-vocabulary FAIL).
- NB model line: fixed as Carbon B5; no internal IDs; all trailer lines follow the last fold.
- NB verification in two sentences: fixed (four short sentences, no test names).
- NB CI fold: fixed; "Unit test and CI's commands" has the unit arms, the release4.3 cherry-pick and CI's lint and suite comparison.
- NB bare #11372: fixed (QubesOS/qubes-issues#11372).
- NB design question on a firewall-changed trigger: rejected. The text states why the rules are checked on request; a trigger would first need the replacement path fixed (code lane TRACKER-NOTES.md, note 4), which is its own item. The issue correction is push.md step 3.

## GPT 6.3 Astra

- B1 restart: fixed as Carbon B3.
- B2 CI results: fixed as Neon NB3. Raw-log links: the publisher substitutes only the README permalink, which links every raw file.
- B3 which code ran: fixed ("I showed this on Qubes OS 4.3.2 with stock `qubes-core-dom0` 4.3.53 ... With the commit applied to 4.3.53, none was." and "`main` itself ran only in unit tests").
- NB opening: fixed.
- NB grounds wording: fixed ("Only disposables already waiting when the rules change are affected."; preselection is stated as preselection).
- NB cause and fix: fixed ("When a request arrives, qubesd now also discards a preloaded disposable whose firewall rules differ, and the request takes another preloaded disposable, or a new one if none is current").
- NB design rationale: fixed (present tense, no timing).
- NB verification: fixed ("A request with unchanged rules still got the waiting preloaded disposable, and a property change still replaced it."); the counts appear once each.
- NB scope and issue reference: fixed ("Waiting disposables still don't follow changes to the tags of their disposable template, so the tag half of QubesOS/qubes-issues#11372 stays open."); #999 stays in the proof.
- NB title and disclosure: as Carbon B2 and B5.
- NB format: agreed.
