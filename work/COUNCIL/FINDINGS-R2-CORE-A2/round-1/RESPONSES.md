# Round 1 responses (author: Claude Fable 5.1; critic: GPT 6.3 Astra, cut and reader)

Result of the round: clean (0 open reader points). Every cut and every reader point is answered below; the revised pages went into round 2 as the final artifact.

## Cuts (27)

Accepted as given: 1 ("for the other findings"), 2 (branch difference), 3 (the Stats stream sentence), 4 ("the shipped default"), 5 (workaround opening), 6 (workaround not tested), 8 ("Three audits checked"), 9 ("recorded only here"), 10 (firewall qube pointer), 12 ("The pull requests link both proofs"), 13 (the stats proof lead), 14 (delete "The lines that matter:"; the sentence before it now ends in a colon), 15 (delete the scope sentence), 17 (events-scan.txt reports), 18 ("three groups"), 19 (role names, both proof pages), 20 ("`other-dvm` is"), 23 (delete "The decisive lines."), 24 ("Virtual system, stock"), 25 ("Only XSA-296 differed between runs"), 26 ("This folder omits probe runs 11 and 12").

Accepted with a change:

- 7 (advisory, Fix state): the whole sentence went, as the reader skimmed its second half too (answer 6). The reference to the maintainers' request moved into the Upstream row of the table, so the reason for "not reported" stays on the page once.
- 11 (notes page, "No second model family checked the Xen review"): the paragraph was deleted, together with its second sentence, which the reader skimmed; the verification state stays in the Models used line ("the Xen review by Claude Opus 5.5 with no second family"), which the rules require.
- 16 (stats proof, the success code): the reader skimmed both of the cut's sentences, so the fact moved into the sentence that introduces the file ("whose first line `0` is the success code of qubesd"). A reader of the log needs it, because the payload starts on line 2.
- 21 (11371 proof): the cut's "confirms acceptance of ... not transfer of" is two nominalisations (W2); the same content in plain verbs: "The run shows that the three calls were accepted, not that the private volume of the disposable reached the GUI domain's qube."
- 22 (Xen proof lead): the second sentence was deleted as the cut asks, but the option name stayed out of sentence 1 (the lead check warns on code in the first sentence); the option is already in the Versions list with its line number.
- 27 (Xen proof end): "It stays in the tracker" was deleted entirely, as the reader skimmed the shortened form as well; "No second model family verified this item." stays, because the verification state is a required fact.

## Reader, answer 5 (questions before merging)

1. Two security issues versus one closed: fixed. The intro now says "sent two findings upstream as security issues; a maintainer closed one as intended behaviour, and the other is open", which matches the table.
2. "It read no data of those qubes": fixed to "It read nothing from the volumes of those qubes and changed nothing." Metadata is data; the sentence now says what was not read.
3. "The first 20 lines" with five shown: fixed to "The first five lines".
4. The Xen headline: fixed. Title and lead now say the build passed the same tests in a virtual Qubes OS system and that the patched build was not booted on bare metal; the results table and the XSA-296 paragraph keep the explained difference. The notes page's table row and paragraph say the same.
5. Links and the placeholder: every relative link passes the render check (0 errors on all five pages); the GitHub permalinks were checked against the raw files (hashes and line numbers, see the lane SUMMARY). `COUNCIL_MODELS` is replaced by the critic of this round, GPT 6.3 Astra, on all five pages.

## Reader, answer 6 (skimmed sentences)

Deleted: "The maintainers asked that ..." (Fix state; the reference moved into the Upstream row), "No second model family checked the Xen review." and "Its one item is a hardening change ..." (notes page paragraph), "This folder holds the two runs of 13 December 2026." (the date moved into the sentence that gives the run's times), "The payload follows." and "The first line (`0`) means qubesd succeeded." (merged into the file sentence), "No new issue was filed." (merged into the clause "so nothing new was filed", which carries where the finding went), "This folder holds the patch, the probes and the logs of 13 December 2026." (the date moved into the "Where it ran" heading), "It stays in the tracker."

Kept, shortened: "Both review passes rated this a bug ..." merged with the next sentence into one, because the kind decision and its reason are a required fact of a page in the advisories folder. "Paths of the audit's own files were shortened." and "The lines are otherwise as recorded." merged into one sentence per page, because a reader of verbatim logs must know what was changed in them. "No second model family verified this item." kept on the Xen proof, once, as the verification state.

## Reader, answer 7

Not applicable: these are tracker pages, not a pull request, so there is no Testing and verification fold. The distinction the reader asks for is on the pages: the advisory's Workaround section says it follows from the policy rules and was not tested, its "What was not tested" list names the `main` build, and the Xen proof's title, lead and "Not tested" section say the patched build ran only on the virtual system.

## Diff size

Before the round: 51 files, 5589 insertions. After: the same files; the five pages lost 21 sentences and gained none beyond the merged ones.
