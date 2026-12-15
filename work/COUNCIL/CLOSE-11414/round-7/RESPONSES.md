# Round 7 (prose, the tracker note) responses, CLOSE-11414

Author: anthropic/claude-fable-5-2. Result of the round: blocking, 2 points (GPT 6.3 Astra 1, Gemini 4 Neon 1, Claude Opus 5.5 0). Both are fixed below. tracker-note.md and tracker-note.patch changed and go to round 8.

Model check: each critic's own session record for this round holds only its configured model (GPT 6.3 Astra 13 assistant messages, Gemini 4 Neon 6, Claude Opus 5.5 5), each ended with a normal stop, and all three critiques are valid. No fallback answered.

## The two blocking points, and what changed

Both points are about the proof page as it would be published: it failed the style checker as a whole (12 failures before the edit, 13 after), and the note's model line was not the page's last line. The standing rule is that a proof README passes the checker before it is published and nothing goes out with a FAIL. So the page is fixed in this edit, and nothing is left to an exception.

- Eight lines of the test record change (tracker-note.md, section 3). They named the test qubes (8 failures), said "three-arm" (2) or mentioned KSM without a memory claim (1). The new lines name the qubes by role, drop "three-arm" and say "KSM memory deduplication off in dom0".
- One page-level model line is the page's last line (section 2). It lists the original steps as the attribution record gives them for QubesOS/qubes-core-admin#1033, whose proof this page is, then the status note and its review.
- Result: `style-check --kind issue` on the edited page reports 0 failures (style-check/page-after-edit.txt; 12 on the published page, style-check/page-before-edit.txt). With the detectors on it reports 24 warnings where the published page has 27 (style-check/page-after-edit-default.txt, page-before-edit-default.txt). The edit removes four and adds one, S6 on the model line, which is the list the disclosure rule requires.
- No result, number, hash, version, command or file name changes. The issue and the PR link the page at commit a909faa, so their links keep showing the text as it was posted.

## openai/gpt-6.3-astra

Blocking
1. The final proof README still fails D6. ACCEPTED, fixed as described above. The historical test evidence is intact: the logs, the table values and every number are the same, and only the wording of eight lines changed.

Non-blocking
2. Opening, attribution and withdrawal: keep. Kept.
3. "He added that, if it does, the same can happen without a restore in paranoid mode." ACCEPTED in substance: "He added that if such a volume does hold secrets, they can be exposed without a restore in paranoid mode too." Not the proposed "other disposables could read those secrets": his comment says "it can also happen" and names no reader, so the note names none either.
4. "That was our assumption, not a documented rule." ACCEPTED: "The `qvm-backup-restore` manual page has no such rule." The claim is confined to the manual page, which manpage-paranoid.txt quotes.
5. "which rest on it". ACCEPTED, without the proposed "Both relied on that assumption.": "We also withdraw two passages below: ...". Gemini's point 3 shows the two passages rest on two premises, so the sentence gives no single reason. The two answers we accept, stated just before, are the reason.
6. Disclosure and evidence placement. The model line is now the page's own line and its last line, so it covers the page and the note. The results sentence stays last in the status note.
7. Index wording, the unit tests. ACCEPTED: "One of the three new unit tests failed without the change and after the revert, and all three passed with it."
8. Closure timing. Kept: the queue item tells the judge to re-read both threads, close both items and only then publish, with the closing day as the date.
9. CHOICE D8(a). Kept: a dated note on the proof page and the replaced index row. The eight line changes are mechanical and are not option (c), a rewrite of the page.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. The model line sits at line 5 and not at the end of the page. ACCEPTED: it is the page's last line, after the "Files" list. One part of the proposal is not followed: leaving the 11 older failures because this edit adds none. GPT's point 1 and the rule apply to the page as it is published, and the fix needs eight line changes that touch no evidence. Because the line is now the page's only model line, it is no longer scoped to the status note: it gives the page's steps and then the note's.

Non-blocking
2. Dangling pro-form in "if it does, the same can happen". ACCEPTED (GPT 3): the condition names the volume and the clause says what can happen.
3. Repeated assumption wording, bare "That", trailing "it", one premise for two passages. ACCEPTED: the assumption is stated once, the next sentence says "no such rule", and the withdrawal of the two passages gives no single premise.
4. Unit-test count and tense in the index row. ACCEPTED (GPT 7), in the past tense and with all three runs.
5. "it" in the first cell of the row points at the PR. ACCEPTED: "no longer count the reported behavior as a bug or a security issue".
6. One dense paragraph. ACCEPTED: two blockquote paragraphs, the second from "We had assumed".

## anthropic/claude-opus-5-5

Non-blocking
1. The two sentences that depend on the judge's timing. Kept, with the order in the queue item.
2. The page gets a new failure from this edit, and the judge or the orchestrator should decide. Resolved in this lane instead: the page passes (0 failures). The KSM line stays, because every proof says whether KSM was on. It now says what KSM is, and the checker accepts a KSM sentence that names memory. SUMMARY.md tells the orchestrator that the checker and the proof rule pull in different directions here.
3. The assumption is said twice. ACCEPTED, in GPT's form, a second short sentence. The proposed mid-sentence clause "without any documented rule saying so" makes one 32-word sentence.
4. "which rest on it". ACCEPTED in part: the proposed "that rest on this assumption" keeps the single premise that Gemini 3 objects to, so the sentence lists the two passages without a reason clause.
5. The row's first cell names no agent. ACCEPTED: "we closed it unmerged on 14 Dec 2026".
6. The model line's odd possessive. ACCEPTED: every step has the form "<step> by <models>", and the last two are "status note by ..." and "review of the status note by ...". The reviewer list is checked against the session records after the last round.
7. One 11-sentence paragraph. ACCEPTED (Gemini 6).
8. Mixed tenses in the Result cell. ACCEPTED: past tense throughout.

## Changes no critic asked for

- "The test records below stay as published." is now "The test results below stay as a record of what we ran and observed." Eight record lines change wording, so "as published" would no longer be true.
- Index row: "The three normal-use checks kept working with the change." is now "... passed with the change." A check passes, and the cell is in the past tense.
- The paragraph under "Bare-metal result" is four short sentences. Taking out the qube names left a sentence with four code identifiers (W11), so it was split. `netvm=None` became "has no net qube".
- A commit subject for the tracker commit (tracker-note.md, section 5), so the judge writes no text: "proofs: mark the restored default_dispvm report as withdrawn". `style-check --kind commit-msg`: 0 failures, 0 warnings.
