# Plan for the new text of QubesOS/qubes-core-qrexec#263

Problem. The PR body has to be written again for the revised commit (`f2ac6b7`, tree `ce404c67`): the body now on the PR has 461 visible words, lab qube names in its folds, numbers from the first commit and no model line. The reader is marmarek, who filed QubesOS/qubes-issues#10914 and assigned the PR to himself; after one reading he should know what breaks, why this is a `sec` item, why this fix and how it was verified.

Not open to choice: the title stays `policy: pass the resolved target to the RemoteVM transport [sec:mid]` (commit subject plus tag; SEC-KIND-XFAM has no change for it). The four security grounds stand in the first lines. The full traces stay, folded (the user's rule). The last lines are `Fixes QubesOS/qubes-issues#10914`, the `Models used:` line and `Written with AI assistance.`. One proof link: the published permalink.

## 1. Shape of the visible text

- A. The commit message's reasoning plus what only the PR carries: symptom, security grounds, cause and fix, one verification paragraph with one three-row table (official packages, with the change, official packages again), one limitation, one clause on `release4.3`, the link.
- B. As A without the table: the three runs in one sentence.
- C. A pointer: one or two sentences, "see the commit message", the link. Everything else behind the link.

Trade-offs. C is nearest to the repository's own bodies (median 19 visible words; 52 of 79 single-commit PRs repeat the commit message; guide section 6). But it drops what the reader of a `sec` item needs in the text: the grounds, where it was tested, the one case that wasn't. B is about 35 words shorter than A, and the decisive strings (what the relay qube is called with) are then only in a fold. A shows them in three rows, in the terms of the issue itself ("Transport rpc called with ...").

What the maintainers prefer. Plain paragraphs, no headings, no lists of commands, the reason as in the commit message (guide sections 6 and 8). A security point in one sentence that names who controls the input (prs-qubes.md section 6: linux-utils#65, gui-daemon#189). A short, honest test note (gui-daemon#138, core-admin#1028). I found no maintainer comment for or against a small table; D1.3 allows one example of at most three rows.

Choice: A.

## 2. First sentence

- A. The issue's symptom as the user meets it, without code: a file copy fails with "Request refused" when it names no target and the user picks a RemoteVM in the dom0 prompt.
- B. The mechanism first: the relay gets the caller's target, not the resolved one.

Choice: A (D2.1 item 1; the checker warns on code in the lead). The redirect case is then told once, as the security grounds.

## 3. Security grounds

A labelled second paragraph, `Security grounds:`, with the attacker as subject (D4.1, examples.md section 6). Attacker and control: a compromised qube controls the target it names. Effect and boundary: a call to a RemoteVM runs there even after the user picked another one in the dom0 prompt, or an `allow` rule redirected it with `target=`. Precondition: RemoteVMs (opt-in, none in a default install), two of them behind one relay qube, and a policy on the other system that accepts the caller for the qube it named. Shown: on Qubes OS 4.3.2 with the official packages, in the table. The alternative is to weave the grounds into the first paragraph without a label; the label lets a reader find the grounds at once. Choice: the labelled paragraph.

## 4. Visible, folded, linked, left out (fact numbers from FACTS.md)

- Visible: 1, 2 (as the grounds), 3, 4, 5, 6 (one clause: why the name), 7 (one sentence: a RemoteVM given by UUID now works), 9 and 10 (one sentence and the table), 11, 13 (one sentence), 14, 19 (the one limitation), 22 (one clause), 26, 27.
- Folded: the six folds of the published `traces.md` (layout and policy; before; after; official packages again; must keep working; unit tests and lint).
- Only on the linked page: 16 to 18, 20, 21, 23, 25. Left out: 8, 24, and the screenshot (not a GUI change; the linked page shows it).
- Open point: FACTS.md marks the pass counts 404 and 406 (fact 15) as visible. I would leave them in the unit fold. CI runs the suite on the PR, and "the two new tests fail without the parser change" is the fact that decides.

## 5. One field of the log headers

Each live log starts with a header line that ends in `KSM run=0`. D6 row 8 and the checker (FAIL `internal`) allow KSM only beside a timing or memory claim, folds included. This text makes no such claim.

- A. Replace that field by `[...]` in the eight header lines and say so in one line above the folds. The rest of the folds stays as in the published `traces.md`, where the logs are unchanged.
- B. Drop the eight header lines whole.
- C. Leave the logs untouched and add a visible sentence about timing or memory, so that the check passes.
- D. Link `traces.md` instead of folding it.

C adds a sentence no reader needs, only to pass a check. D breaks the rule to keep folded traces. B also loses the release, Xen and kernel versions. Choice: A.

## 6. Voice, tense, limitation

`I` for what I ran (W10). Present tense for behaviour, past tense only for the runs (S4). One limitation sentence (D6 row 5): the test system runs Qubes OS 4.3.2, so the live runs used the same change on 4.3.15, and `main` has the unit tests and lint only.

## 7. Model line

`Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.` Finding from RESUBMIT-ATTRIB/attribution.json; verification and patch from the code lane's transcripts; review is the council's critics for the code and for this text; text is this lane.

## Decision after round 1

Written on 14 Dec 2026 at 21:40 UTC. Round 1 gave three critiques (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5), all blocking, with seven blocking points. Every point is answered in round-1/RESPONSES.md.

- Shape: B, not A. The critics disagree on the example: Claude Opus 5.5 asks for a two-row table, GPT 6.3 Astra for the three-row table with an introduction, Gemini 4 Neon for no table (blocking). Three things decide. The first two paragraphs already say what happens with the official packages in both cases, so a table would say it again. The repository's own bodies carry no table and no test output (guide section 6; 12% mention testing, in a line). And a table puts the kit's qube names into the visible text. The visible text names what the relay gets in words instead: `@default`, the name the caller gave, the RemoteVM picked in the prompt.
- First sentence: A, with the caller as the one who names no target.
- Security grounds: the labelled paragraph in plain sentences. The compromised qube is the subject and "can send" is its action. The observed result stands in the paragraph, for the prompt and for the redirect. Then how common it is (RemoteVMs aren't configured by default; the stock `ask` rule is enough on the calling side), the two conditions (one relay qube, the other system's policy) and the limit: a rule that denies the named RemoteVM still denies the call (`evaluate()` takes the first rule that matches the request, and `deny` raises there).
- Cause and fix use the commit message's sentences. The call by UUID is a clause of the reason.
- Verification is in the first person and names the layout: one Qubes OS 4.3.2 system that played both sides. The regression result is one clause without a count. The pass counts stay in the unit fold. Fact 3 is not a separate visible fact.
- The proof link is exactly https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md . FACTS.md shows it with the file name doubled, because the publisher replaced the placeholder `<PROOF>` there.
- Folds: option A for the header field, with the note inside the first fold. Three additions make the folds stand without the proof page: the regression script `kit/repro-run.sh` in the first fold, the official-package logs of the regression cases beside the patched ones, and a note at the top of the unit fold on the 47 tests that fail in the CI image on both trees. The six folds sit between the visible text and the three trailer lines.
- Model line: `finding of the redirect case by Gemini 4 Carbon`, because the issue's case was reported by marmarek. The names after `review by` are checked against the council records of the code and of this text before the item is queued.
- D0 guards for the text: at most two code spans per sentence (W11), no possessive on a program or identifier (W12), plain `can` for what was shown (W4), pronoun links between neighbouring sentences (W7, T2), short sentences without semicolons (S6).

## After round 3

Written on 15 Dec 2026 by Claude Opus 5.5. The writer gate moved this lane from Claude Fable 5.2 to Claude Opus 5.5 at 10:04 UTC, because Fable 5.2 and Fable 5.1 didn't answer. Round 3 was clean, but one non-blocking point (Claude Opus 5.5, point 1) is a "no" on D6 row 9: the `deny` limit wasn't on the linked page. The fix links the log that shows it, at the same tracker commit, and the other accepted wording points go in with it (`round-3-RESPONSES.md`). The shape stays as decided after round 1. Round 4 judges the revised body with `--author anthropic/claude-opus-5-5`. The model line now says `text by Claude Fable 5.2 and Claude Opus 5.5`, and its review list adds this round's critics.

## After round 4

Written on 15 Dec 2026 by Claude Opus 5.5. Round 4 had one blocking point (Gemini 4 Neon): a sentence said the official packages brought back the old results, but run 3 didn't repeat the file copy that names no target. The sentence now names what run 3 repeated. The other accepted points change wording only (`round-4-RESPONSES.md`). The shape stays as decided after round 1. Four rounds are done, so round 5 is the arbiter round (qubes-submission-council, step 5): its `--question` asks whether the revision resolves the round-4 blocking point, and which side the maintainers would take on anything that still blocks.
