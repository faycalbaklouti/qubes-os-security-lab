# FINDINGS-EXP-U48-A2-lostlogs, round 1: answers (author anthropic/claude-fable-5-1, via the ai-gateway route)

Scope of this round: the delta of 16 Dec (the lost serial logs). The rest of the pages passed FINDINGS-EXP-U48-A2 rounds 1 to 3 earlier that day, so cuts to those sentences are answered as out of this revision's scope unless they remove a required fact.

## docs-delta.patch (9 cuts)

- advisory 09, "Second dialog ..." line: accepted in substance, worded as "Second dialog, line 13123 of the [serial log excerpt][log] (the full log was lost before publication):" so the code block keeps its introducing colon.
- audit page, Heads row: accepted differently. The row goes back to its approved text, and one sentence after the table now covers both runs: "The full serial logs of the Heads and Anti Evil Maid runs were lost before publication. The proof folders keep the cited lines." This also answers the reader's question 5 (why only the Heads row mentioned the loss).
- "rebuilt before the proof was published" -> "rebuilt before publication": accepted, in the Heads and AEM READMEs.
- AEM "The excerpt preserves the cited tboot lines ...": accepted.
- AEM "The only screenshot starts at the unseal step, after the tboot messages.": accepted (with "the unseal step").
- Heads "[`logs/heads-serial-excerpts.txt`] preserves the cited lines with their original serial log numbers": accepted in substance as "The cited lines are in [`logs/heads-serial-excerpts.txt`][serial], with the full log's line numbers." (the file name stays visible).
- Heads Files row "cited serial console lines with their original line numbers": accepted.
- Heads "The excerpts preserve the cited lines ... Its header explains what was cut.": accepted as two sentences.
- Heads "Screenshots show the cited dialogs but not the signing messages (lines ...) or the unpack message (line 29542)": accepted without the two parentheticals (style-check S11): "Screenshots show the dialogs, but not the signing messages at lines 22069 to 22083 or the unpack line 29542."

## proof-heads-README.md (9 cuts)

- Merge of the two "Each case ..." sentences, "deliberately changed", "It drove owner setup ...": rejected for this revision; approved text outside the delta (rounds 1 to 3), and the merged sentence would exceed the one-proposition rule.
- DELETE "This wasn't tested on such a board.": rejected; it is the untested scope of case 8, a required fact.
- The five cuts on the delta sentences: accepted as listed above.

## proof-aem-README.md (4 cuts)

- DELETE "At boot the journal records the seal failure without a reason.": rejected; it is finding EXP-U48-08 (the seal reason goes to plymouth, not the journal) and approved text.
- The three cuts on the delta sentences: accepted as listed above.

## Reader points

- docs-delta 5: both excerpt files exist and contain every cited line (checked by script: lines 8394, 13123, 15049, 15055, 16010, 21922, 21928, 22069, 22083, 22092, 28478, 28481, 29525, 29542 and 3962 to 3993); the audit page now names both runs.
- heads 5: the excerpts hold the signing lines (22069 to 22083) and the unpack line (29542); a repeat of the runs needs the build host, which is unreachable (recorded in SUMMARY.md as a follow-up); the redraw after signing was observed once (line 22092) and the page says so.
- aem 5: the excerpt holds lines 3962 to 3993; the package README correction is tracked on qubes-doc#1774 (doc page only), as the page says; no seal and unseal on TPM 2.0 with TXT was done (Not tested).
- Sentences the readers skimmed (KSM, unpublished screenshots, scrub note, hwids, model lines): kept; the proof rules require the KSM state, the scrub note and the model lines, and the hwids line is an observation the audit page refers to.

RESULT: clean (0 open reader points); edits applied as above, then style-check and render re-run on the four changed pages.
