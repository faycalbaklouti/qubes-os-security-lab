# Responses to council round 2: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Author: Claude Fable 5.2. Critics: openai/gpt-6.3-astra, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-neon. Every point is answered: accepted with the change, or rejected with the reason and its evidence. References are to the round-3 text.

## openai/gpt-6.3-astra

Blocking
1. The opening overstated who learns what. Accepted. Paragraph 1 now says: from the hub, both services told a missing name from each of four existing qubes, in and outside AI space; from a lead and from a Whonix worker, the notification service did the same. The lead's `qubes.GetDate` case is in the table and has its own explanation.
2. An inferred UI effect was presented as an observation. Accepted. Paragraph 2: "Going by the rules, a miss raises no dialog and no notice, and a hit should raise the Qubes "Denied" notice. The test captured neither. The journal in dom0 logs every call." The title no longer says "with no dialog".
3. Expected lacked its source. Accepted. Paragraph 1 quotes the README (lines 97-98): a qube outside AI space "answers exactly like one that does not exist". Expected is stated as mine and follows from it.
4. The prototype description omitted a policy change. Accepted. The options paragraph says the prototype build carried other prototype changes, needed a deny for `@tag:anon-vm` (which makes the rulebook govern qubes outside AI space), moved three target denies, fails 4 of the 13 policy tests and reverses the 1.1.0 rule.
5. Proof reference unresolved. Accepted where this lane can act: the full permalink with the one token `TRACKER_SHA`, which the judge fills when the folder is published (PROOF-RULES.md step 5; POSTING.md).
6. The checker fails. Accepted. It exits 0 (`style-check.txt`). The visible design claims cite the README and the changelog; the design-document references are on the proof page, in a fold.

Non-blocking
1. One issue for both services. Kept.
2. `[sec:low]` and the symptom title. Kept: "The hub and AI qubes can test whether a guessed qube name exists [sec:low]".
3. "Each costs a dialog ..." and "It needs no special setup". Accepted: "Each needs an operator action or covers only certain names, and these two services aren't among them." The setup claim is gone.
4. Versions repeated. Accepted: once in paragraph 1 (release and qubes-mcp version) and once in the setup (commit and the qrexec version).
5. "The run made calls of this form". Accepted: "In the hub:" before the block, and the notification handshake in its own sentence.
6. The table and the baseline fold. Kept. The prototype and reverted runs got folds too, because two critics asked for them in the sibling reports and the standing rule wants each run's trace.
7. The packed cause sentence. Accepted: one sentence per caller, a link on each rule, the catch-all deny linked. "Stock Qubes 4.3 has the same notification rule, so I think that half works without qubes-mcp too. I didn't run it there."
8. "We see two options" and the offer. Accepted: no preamble in "we", no offer; the paragraph ends with the question.

Choice (the second option until the maintainer decides): the text puts both to the maintainer with the real costs of the first.

## anthropic/claude-opus-5-5

Blocking
1. The check fails (grounds; the design-document file name). Accepted for the grounds, as Astra 1. For the file name: the link now goes to the README, which states the invisibility rule and the four accepted name tests (lines 97-105), so nothing visible trips the detector and the citation is the project's public statement. The false positive itself is reported to the owner of the shared tool with a proposed fix; a local patch would not reach the judge, because the checker here is a synced copy.
2. Expected without its source. Accepted, as Astra 3.
3. Option 1 was described incompletely. Accepted, as Astra 4. Your two sentences are in the text nearly word for word.

Non-blocking
1. Title phrase "with no dialog". Accepted: your title.
2. The "Denied" sentence. Accepted, as Astra 2, with the journal.
3. The limit that changes priority. Accepted: "The random names of a hidden project resist guessing, but names like `vault` or `work` don't."
4. The 50-word cause sentence. Accepted: split.
5. The stock-Qubes sentence. Accepted.
6. "We see two options" and the offer. Accepted: "There are two ways to settle this." and the question.
7. The code block doesn't say which qube runs it. Accepted: "In the hub:".
8. The CONTROL line. Accepted: one sentence inside the first fold.
9. Placeholder. As Astra 5.
10. Capture the "Denied" notice. Not done in this lane, which writes and does no lab work. It is recorded as a follow-up for a verification lane. The text marks the notice as an inference ("should") and says the test captured none.

Choice (keep two options and the question; option 1 credible only with its costs): as the text.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. Opening structure. Accepted, as Astra 1: no label, the agent as subject, no code name in sentence 1.
2. The design-document link; the missing quote of the rule. Accepted: the README lines 97-98 are quoted and lines 99-105 are linked for the four accepted name tests.
3. Row 3 contradicted the opening and was unexplained. Accepted. The opening is narrowed, and the cause paragraph says: from a lead or a worker, `qubes.GetDate` to an ordinary qube falls through to the default allow of Qubes and returns 0, and it is refused only where a rulebook deny matches the target first.
4. The commands omitted the calling qube; Expected had no source. Accepted: "In the hub:", and the README quote.
5. The logging limit; "costs nothing on a miss". Accepted: the journal sentence, and the narrower statement about dialogs and notices, marked as read from the rules.
6. The prototype description diverged from the proof page. Accepted, as Astra 4. The proof page lists the exact rule changes.
7. Placeholder. As Astra 5.

Non-blocking
1. W11, S11, S6 in the cause sentence; the hub citation. Accepted: split, with the catch-all deny linked. The hub link stays on lines 621-623, where the two `qubes.GetDate` lines are 621 and 623; the proof page says so.
2. The setup sentence. Accepted: one sentence with the commit and the package version.
3. The prototype sentence. Accepted: short subject, callers in plain terms.
4. "we" and uncontracted forms. Accepted.
5. Modality, pronoun chains, the nominalised accept, the fragment. Accepted: "should" for the unobserved notice, the nouns repeated, complete sentences.
6. Possessives on versions and products. Accepted: "the Qubes "Denied" notice", "Stock Qubes 4.3 has the same notification rule", "the 1.1.0 rule".
7. The proof page failed the check. Accepted: all four pages of the folder now carry a `Models used:` line, keep the design-document permalinks inside a fold and pass the checker with no FAIL. The remaining warnings on those pages are listed in the lane note.

Choice (issue first, both options, surface the three costs of option 1): as the text. It names the Whonix deny, the moved denies, the failing tests and the reversed 1.1.0 rule.
