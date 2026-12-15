# Responses, council RESUBMIT-PROSE-anaconda-43, round 1 (plan)

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (0 blocking, ready after non-blocking), Gemini 4 Neon (5 blocking), Gemini 4 Carbon (4 blocking). Every point is answered below; "accepted" means the text and the plan follow it.

## Gemini 4 Carbon, blocking

1. Grounds must name the attacker as compromised or malicious, the boundary (dom0 or the host), the precondition and what was shown, all in the first two paragraphs. Accepted. Paragraph 2 now opens with "the attacker is a compromised qube that can write to a USB drive", then "It can make the installer run code as root" (GPT's wording), names dom0 ("before dom0 is installed"), the precondition and its frequency, and ends with "I showed this ...". The checker's `security-grounds` rule passes on the draft.
2. The initrd overlay must be visible. Accepted. The verification sentence says the two hook scripts of each build were appended to the initrd of the R4.3.2 ISO, and that the hook scripts in the CI build are byte-identical to the booted ones.
3. Placeholder in the model line. Accepted. The line names the models: finding by Claude Fable 5.2; verification by Gemini 4 Carbon and Claude Fable 5.2; patch by Gemini 4 Carbon and Claude Fable 5.2; review by Claude Opus 5.5 (12 Dec judge and code council), GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (code council and this prose council); text by Claude Opus 5.5.
4. No D6 step, Sentence 1 rule, fold scan or tag parity in the plan. Accepted. Done and recorded: `style-check --kind pr-body --repo QubesOS/qubes-anaconda --title 'Do not auto-load kickstart or driver updates from OEMDRV [sec:mid]'` on the whole assembled body; Sentence 1 has no backticks or file names; the five folds were scanned for host names, lab paths, lane IDs, model names, IP addresses and KSM (no hits; "passphrase" appears only as the installer's own prompt) and their `<details>`/`</details>` tags balance; the body is 25,105 characters, under GitHub's 65,536. Tag parity: QubesOS/qubes-issues#11406 is titled `[sec:mid]` and the PR keeps `[sec:mid]`; push.md step 6 sets the title, the priority stays the judge's.

## Gemini 4 Carbon, non-blocking

- Compress the cause, drop the verbatim quote and the separate link. Partly accepted. The cause is two short sentences and the quote is gone. I kept one link to marmarek's comment (`#issuecomment-7657964567`, read from the GitHub snapshot of 15 Dec 15:17 UTC) behind "agreed on the issue", because it is the maintainer's decision this PR carries out, and a reviewer other than marmarek would otherwise not see it.
- Drop the visible table. Accepted (also Gemini 4 Neon, blocking). The rows for the released initrd and for `main` are identical, and 0 of 35 merged qubes-anaconda PRs use a table (repository guide, section 6). The before result is stated once in the grounds, the after result once in the verification paragraph.
- Drop "with the drive prepared outside a qube". Accepted; it stays on the proof page under "Not covered". The visible text keeps one limitation: the boots stopped at the installer console, with no install to the end.
- Items maintainers agree with. Noted; nothing to change.
- D0 word level (W1, W11, W12, W8, W9). Accepted: no possessive on the ISO, the drive or a build; at most two code identifiers per sentence; no secondary counts ("12 boots", "five folds") in the visible text; "USB drive" for the device and "volume" only where the label is meant.
- D0 sentence and text level (S6, S11, T6). Accepted: no semicolons, no dashes, no sentence over 35 words, and neither the patch nor the PR is a grammatical subject.
- Trade-offs. Agreed on all three: brevity over repeating the patch header, both rules go (marmarek chose disabling OEMDRV as a whole), and the folds stay under a short visible text as the user's rule requires.
- CHOICE Option 1 plus two clauses. Not taken as is: Option 1 would hide why both rules go and what keeps working (GPT 6.3 Astra's CHOICE; D6 row 14). The text is Option 2 trimmed to plain paragraphs, close to Option 1 in length.

## Gemini 4 Neon, blocking

1. Attacker role, dom0 boundary, two-paragraph placement. Accepted; see Carbon 1.
2. Placeholder. Accepted; see Carbon 3.
3. `release4.3` clause. Accepted, after checking it on the audited clone (15 Dec 16:4x UTC, `main` 388f85b, `release4.3` e2a5faf): `git apply --check` of the commit fails on `anaconda.spec.in`, because that branch ends at Patch0045, while the new patch file itself applies. The text says so in one clause.
4. Remove the table, state the before result once. Accepted; see Carbon non-blocking 2.
5. One limitation only. Accepted; see Carbon non-blocking 3.

## Gemini 4 Neon, non-blocking

- Don't quote, give the technical reason both rules go, mention the agreement. Accepted: "The other rule also runs on the OEM installation entry ... so both go, as agreed on the issue." The comment anchor is now verified (see above).
- Record the exact title and check the tag. Accepted; see Carbon 4.
- Non-regression summary in plain words, two identifiers at most. Accepted: one sentence in plain words with no option names.
- Sentence 1 hygiene. Accepted: no backticks; no release frame at the start.
- T6 and W12. Accepted.
- Build-to-boot accuracy. Accepted; see Carbon 2.
- PLAN.md misattributed the `QUBES_OEM` claim. Accepted: the issue text says that entry is unaffected; the old PR body only implies it. Corrected in PLAN.md. The PR text now states what the boots showed for that entry.
- `Fixes` placement. Accepted: all trailers come after the folds; PLAN.md corrected.
- Check the folds. Accepted; see Carbon 4.

## GPT 6.3 Astra, non-blocking

- Attribution of the `QUBES_OEM` claim. Accepted; see above.
- Lead the grounds with the attacker and the effect. Accepted, in GPT's words.
- Say plainly that the driver update also runs on the OEM entry. Accepted.
- Link the comment through the reason both rules go. Accepted.
- Word the disk wait without implying a measured speedup. Accepted: "boots that name no driver disk also stop waiting up to 5 seconds for disks" (no timing claim).
- Identify the three boots precisely; no rebuilt ISO, no GRUB, no separate revert run. Accepted: the verification sentence names the released initrd and the same initrd with the hook scripts built from `main` or from the change, and says that `main` is also the reverted tree.
- One limitation, in plain words. Accepted.
- Folds. Kept as published; scanned (see Carbon 4).
- Placeholder and trailer order. Accepted.
- CHOICE Option 2 with the table. The table is dropped, against this one critic: two critics and the repository's own data (0 of 35 merged PRs with a table, identical first two rows) favour plain sentences here.
