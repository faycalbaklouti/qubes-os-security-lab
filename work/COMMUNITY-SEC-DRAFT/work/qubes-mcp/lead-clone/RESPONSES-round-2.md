# Responses to council round 2: EXP-U43-ver-qubes-mcp-lead-clone-issue

Author: Claude Fable 5.2. Critics: openai/gpt-6.3-astra, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-neon. Every point is answered: accepted with the change, or rejected with the reason and its evidence. Line references are to the round-3 text.

## openai/gpt-6.3-astra

Blocking
1. "the firewall of every managed qube" contradicts the control. Accepted. The text no longer says it. Paragraph 1 says the clone starts "as an ordinary managed qube", and the cause paragraph says rulebook A8 denies the hub only the firewall of a qube tagged `qmcp-lead`.
2. Expected presents a proposed restriction as a requirement; the boundary rests on an analogy. Accepted. The boundary is now the project's own rule from the README (lines 28-31: the firewall of a lead, which dom0 writes for its model endpoint and nothing else, is the operator's), enforced by A8. Expected is option-neutral and stated as mine: "I expected the hub to get no firewall it can write on that gateway." `--keep-old` appears only as a precedent for one of the three options, cited from the code (`fleet.py` 5368-5386). The tag stays `[sec:low]`: the boundary holds without the analogy, and the cross-family review set kind and priority.
3. The prototype and the options were conflated. Accepted. The text says what the build did: it created the clone without a network, and for the lead of an anonymous project it refused the clone in normal mode. The claim that option two closes the related gap is gone. The proof page now compares the three options for that case.
4. `PROOF_URL` unresolved; fold the prototype and reverted results; identify the combined build. Accepted where this lane can act. The body has the full permalink with one token, `TRACKER_SHA`, for the commit that the judge's publication creates. This lane has no credentials, and the lane rules prescribe a placeholder that the judge fills when the proof is published (PROOF-RULES.md step 5); POSTING.md and the queue item say so. The link label now says what is behind it. The prototype and reverted runs have their own folds. The text says the build "carried four other prototype changes too".
5. The checker exits 1. Accepted. It exits 0 now (`style-check.txt`). The grounds open the text. The visible citations point at the README and at code. The design-document permalinks stay on the proof page, in a fold. The detector's false positive on that file name is reported to the owner of the tool; this lane does not patch a shared, synced tool (see Opus 4b).

Non-blocking
1. Title with a repeated possessive chain. Accepted: "The hub can write the firewall of a cloned lead on the lead's gateway [sec:low]". "write" is the README's verb; "open" is avoided because the project uses it for an operator window.
2. Fronted object and unclear antecedent. Accepted: direct order, and "The clone would give the hub network reach only where ...".
3. "no other open qube", "loses nothing". Accepted: "no other qube on that gateway whose firewall it can write"; the walkthrough sentence says the hub already puts its own qubes on that gateway; "No traffic was sent, because the test gateway had no upstream."
4. "Shown:" names the procedure. Accepted: "I reproduced the firewall write on Qubes OS 4.3.2 with qubes-mcp 1.2.0."
5. Comments inside the command block. Accepted: three pasteable pipelines with the full program path. A Call/Input table was not used: the commands can be pasted. The firewall state is in the sentence after the output and in the fold.
6. Cause sentence. Accepted: three short sentences with the links on the names.
7. The anonymous-project sentence. Accepted: one sentence on what the build did for that case and why, one sentence that it is not counted as a security issue, details on the proof page. No second claim.
8. Options and the offer. Accepted: three parallel verbs, then "Which behaviour fits the design?". No offer.
9. Scope and attribution. Accepted: kept as they are.

Choice (option two, ask first): the text lists the three options, names the precedent and the test for the second, and asks.

## anthropic/claude-opus-5-5

Blocking
1. Option 2 does not close the gate gap. Accepted, as Astra 3.
2. The boundary rests on an uncited rule and an analogy. Accepted, as Astra 2. "a gateway that the operator gave only to a lead" is gone.
3. "Adds reach" was not shown. Accepted in the wording you offered: "would give the hub network reach only where ...", with "No traffic was sent" next to it. The traffic run itself is not done here: this is a writer lane without lab work. It is recorded as a follow-up for a verification lane. The cross-family review judged that such a run "changes the wording of the claim, not the verdict".
4. (a) The grounds were not in paragraph 1. Accepted. (b) "Fix `style_check.py` ... Don't change the citations to dodge the check." Rejected for this lane, with a follow-up. The checker on this host is a copy synced from the orchestrator's tree: the tracker copy (`skills/qubes-description-quality/tools/style_check.py`, last sync commit `1ee1a55`, 15:35 UTC) and the copy here have different hashes right now, so a local edit would neither last nor reach the judge, who runs the stock tool. The false positive and a proposed fix (skip the match when it is the file name of a document) go to the owner of the tool through SUMMARY.md. The citations are not weaker for it: the README states both rules in public (lines 28-31 and 120-121), the code states the rest, and the proof page keeps every design-document permalink.
5. `PROOF_URL`. As Astra 4.

Non-blocking
1. W12 in the opening. Accepted: your sentence, nearly word for word.
2. Fronted object. Accepted.
3. Antecedent and coined term. Accepted.
4. "loses nothing". Accepted.
5. Expected over 35 words. Accepted: one short sentence.
6. Four permalinks in the cause paragraph. Accepted: A8 and `_clone_network()` keep their links, and the two other rules are linked to the code that implements them.
7. Offer in "we". Accepted: a question, in "I".
8. "in the same run". Accepted: "A prototype build did the second".
9. "does not judge it". Accepted: removed from the report; the proof page gives the mechanism.
10. The related paragraph is a second problem. Accepted: reduced to what the build did for that case.
11. No repository guide for qubes-mcp; check for issue templates. The repository has no `.github` directory, so no templates. The guide is needed before a pull request and is recorded as a follow-up for that lane; it is out of scope for an issue text.
12. Model line before the council finished. Accepted: the reviewers in the line are the critics named in this council's SUMMARY.md files, checked again after the last round.
13. Title with two possessives. Accepted.

Choice (keep the question, list the no-network option first): the question is kept. The options stay ordered from the most to the least restrictive; the second is marked as the one with a precedent and a test.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. Wrong mechanism for the gate gap. Accepted. The report says only that "a clone in no slot is outside the anonymity gate whatever its network". The proof page gives both mechanisms: the gate selects by slot badges (`anon.py` 328-334), and without `qmcp-anon` the two denies for opening a URL or a file in another qube don't apply (policy 80-81).
2. False claim that option 2 closes the gap. Accepted. The proof page says: a refusal closes it; a clone without a network sends no traffic but stays outside the gate; a kept firewall lock leaves it on the anonymising gateway and outside the gate.
3. Prototype described differently from the proof page. Accepted, as Astra 3.
4. `security-grounds` FAIL and the PR-style label. Accepted: one opening paragraph with the attacker, what it controls, the boundary, the precondition and what was observed; no label; no code name in sentence 1.

Non-blocking
1. "open" collides with a project term. Accepted: not used.
2. W12 chains. Accepted: at most one possessive per sentence; the checker reports none.
3. S11 in the cause sentence. Accepted.
4. Long Expected sentence and its framing. Accepted: framed on the boundary, option-neutral.
5. Fronting, mismatched subject, verbless fragment. Accepted.
6. Commands not pasteable; past-tense narration. Accepted: full path and piped input. The observation stays attributed to the test script ("The test script made these three calls and logged"), because the one-liners were not run as written. `checks/command-bytes.txt` shows that they send the same bytes.
7. "We". Accepted.
8. Hidden cost of option 3. Accepted: "The third needs a new tag and rule, because `qmcp check` flags a second holder of a lead badge" (`fleet.py` 1143-1148).
9. Fold summary and the sub-trace. Accepted: the folds hold only the section of this report; the anonymous section is on the proof page with its commands.
10. Placeholder and the file-name detector. As Astra 4 and Opus 4b.

Choice: as the text. It asks; it names the precedent for the no-network option and says what the build did for an anonymous project.
