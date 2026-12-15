# Round 4 responses (JQ-SECKIND-11350, prose)

## openai/gpt-6.3-astra (0 blocking)
- NB1, verb separated from its object. Accepted (with Gemini B2): "Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key." Your first form ("... signed with the copied key from a test repository") was not used: it attaches "from a test repository" to the key.
- NB2, interrupted subject in sentence 2. Accepted with "A system is affected only if it has a community Arch Linux template built since `f077e5e` (January 2021), or a clone or standalone made from one." The main clause comes first, and the date and the disjunct follow the verb. "while pacman still trusts the leaked key" was not added: that is the condition #712 fixes, not the scope.
- NB3, keep the linked commit and the date, no build count. Kept.
- NB4, consequence outside "Shown"; "local test repository". The consequence stays outside "Shown". "test repository" is kept because it is #11350's own term (W9).
- NB5, the PRs cite the shared result once. Kept.

## ai-gateway/gemini/gemini-4-neon (2 blocking)
- B1, "or a qube created from one" is too broad. Accepted: "or a clone or standalone made from one" on #11350 and #83 (glossary term); "or a clone or StandaloneVM made from one" on #712, the term its paragraph 2 uses (W9 within the item).
- B2, centre-embedded phrase between verb and object. Accepted: the test-repository condition is now a framing phrase before the subject, verb and object are adjacent, "signed with" attaches to the package, and the sentence ends on the result (in the PRs, on the issue reference).
- NB1, stacked interruptions before the predicate. Resolved by the new sentence 2 (date and disjunct after the verb).
- NB2, repeated "in" in the PRs. Resolved: the issue reference is now the sentence's one parenthetical, at the end.
- NB3, bridging anaphor "the template's" on #83. Kept, as you allow: #83 paragraph 1 names "the published template image", and "an Arch template's" would bring back a stacked possessive.
- NB4, existing-body follow-ups. (1) `Models used:` line: out of scope for this insert-only edit; ~/AGENTS.md says "existing items get the line in the rework", taken from the lane and council records; recorded as a follow-up together with this edit's own record (text by Claude Opus 5.5; critics per round in COUNCIL/JQ-SECKIND-11350). (2) #712 paragraph 1 attacker framing, PR headings and bullets: follow-up. (3) #11350's stale "Other published builds were not checked" and its title prefix: follow-up (the brief limits the title change to the tag). (4) Re-fetch before each PATCH: accepted.

## anthropic/claude-fable-5-2 (0 blocking)
- NB1, clone or standalone. Accepted (see Gemini B1).
- NB2, `Models used:` line. Follow-up (see Gemini NB4 (1)); D6 row 12 stays open on these three items until the rework, as ~/AGENTS.md provides.
- NB3, #712 names two attackers in consecutive paragraphs. Out of scope; first item of the follow-up list.
- NB4, T6 on #11350. No change, as you concluded.
- NB5, three sentences against the PR norm. No change.
- NB6, verb-object separation. Changed anyway to resolve Gemini B2; your attachment concern stays met: "from a test repository" is a framing phrase, and "signed with" follows "a package" directly.
- NB7, link targets. No change.
- NB8, decisions. No change.
