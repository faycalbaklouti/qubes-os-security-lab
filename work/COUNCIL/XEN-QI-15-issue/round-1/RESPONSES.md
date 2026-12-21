# XEN-QI-15-issue, round 1: author responses (Claude Opus 5.5)

Round result: clean. Cut critic and reader for both artifacts: openai/gpt-6.3-astra. The `ok` rule in council.py requires the actual model to match, so no fallback model answered.

Input `inputs/body.md` sha256 `33efd08e...3748`. Cut text `cut-body.md` sha256 `976522e0...c9d`. `git diff --shortstat` doesn't apply (no code), and `wc -w` went from 578 words to 500.

## Cuts on body.md

1. REPLACE of the opening sentence ("Someone who controls the kernel ..." -> "An unprivileged 64-bit PV domain with a malicious kernel ... kernel and user-space ..."): accepted as a cut, then revised for round 2. Moving "kernel and user-space" into the opening is right. But the new wording drops the explicit statement of what the attacker controls, and `style-check --sec` then FAILs `security-grounds` (missing: what they control). Round 2 gets "An attacker who controls the kernel of an unprivileged 64-bit PV domain can receive kernel and user-space page-fault addresses of dom0 and other PV domains on the same physical CPU." That is the fact sheet's attacker line, with the critic's "kernel and user-space".
2. REPLACE that merges the two limit sentences into "Only addresses leak, not memory contents, and only from domains that entered Xen from ring 3 on that CPU.": accepted. Same two limits in one sentence.
3. DELETE "The precondition is Xen 4.22 with FRED in use.": rejected, and the sentence was restored word for word. The precondition is one of the four security grounds, which the brief and D4.1 want in the Brief summary. The release heading names FRED, but the summary paragraph then never said that the leak needs FRED.
4. REPLACE of the three "what was shown" sentences with "In Bochs with FRED on an Intel CPU model, the guest received dom0 addresses with both ...": accepted as a cut, since the counts are in Actual behavior. But the new wording dropped "showed" and "emulator", and `style-check --sec` then FAILs `security-grounds` (missing: what was shown). Round 2 gets "I showed the leak in the Bochs emulator with FRED on an Intel CPU model: the guest received dom0 addresses with both stock Xen 4.22.0 and the R4.4 development hypervisor." That keeps the critic's shorter content and puts back the shown statement and the evidence tier.
5. DELETE of the user-impact sentence ("On R4.4 machines that use FRED, a PV qube or stub domain with a malicious kernel can learn ..."): accepted. After cut 1, the opening sentence states what breaks and for whom, including "kernel and user-space page-fault addresses". The roles (PV-mode qube, PV stub domain) and the precondition are in the same paragraph, so no fact is lost. The reader restated the lead without it (answer 2).
6. REPLACE in Expected behavior (drops "as with `fred=0`, where stock Xen 4.22.0 leaked nothing"): accepted. The `fred=0` result is under Workaround, and the reversed-assignment result is in the cause paragraph.
7. REPLACE in Actual behavior ("64 of 250,000 returns were non-zero. All 32 recorded values were dom0 addresses."): accepted. Same numbers.
8. REPLACE of the Xen security report sentences ("I sent a patchless report ... unacknowledged as of 21 Dec."): accepted. Recipient, date, public status and no acknowledgement all stay.
9. REPLACE in Workaround ("On R4.4 with `fred=0`, only the one-vCPU and two-vCPU tests ran. Both passed."): accepted. "R4.4" stands for the R4.4 development hypervisor named earlier, and the last paragraph says that every test ran in Bochs and that no installed Qubes system was tested, so the sentence doesn't suggest a live run.

## Cuts on title.txt

NO EDITS. Kept the judge's title unchanged.

## Reader points (body.md)

- Answers 1 to 4 restate what goes wrong, for whom, the cause and the limits correctly. Nothing to change.
- Answer 5, "whether the fix was tested on the R4.4 development hypervisor itself": the text already says the reversal was tested on stock 4.22.0 only, which is what FACTS.md says. No change.
- Answer 5, "whether the remaining 32 nonzero returns were identified": FACTS.md says the test recorded 32 values and doesn't say why the other 32 weren't recorded. I can't add a reason it doesn't give, so the question is left for the proof page. No change.
- Answer 5, "whether the result holds on real FRED hardware" and "whether Xen upstream has responded": both are answered in the text (not tested on real FRED hardware; no fix, no XSA, report unacknowledged as of 21 Dec). No change.
- Answer 6, the Bochs and scripts sentence and the test-names sentence in Steps to reproduce: kept. The brief requires "the proof link and the names of the commands the proof runs" in Steps to reproduce, and the test names give "the four tests" under Workaround its referent. They are reference names that a reproducer looks up, so skimming them is expected.
- Answer 6, "The same line is in staging at 4d908c5ec8, stable-4.22 at 59e7e39179 and stable-4.21 at 5304bfb157.": kept. The brief requires "the upstream status with its refs" under Additional information, and the refs let the team see when a Xen update carries a fix.
- Answer 6, the disclosure sentence: kept. It always stays.
- Answer 7, no "Testing and verification" fold: not applicable. That fold is the PR-description rule (D2.6). An issue uses only the six template headings, and FACTS.md has no verbatim trace lines to fold. The counts are under Actual behavior and the logs are on the proof page, which the reader said they would open.

## Reader points (title.txt)

- Answers 1 and 2 restate the title correctly. Answers 3 and 4 are "not stated" by design, since a title states only the symptom (D3.3).
- Answer 5 (which systems use FRED by default, whether it was reproduced on R4.4, why low priority): the body answers all three (AMD Zen 6 by default, the R4.4 development hypervisor in the emulator, and the limits that set the priority).
- Answer 7 (evidence that the addresses came from another domain): the body gives the dom0 counts under Actual behavior.

## After this round

`style-check --kind issue --sec` on the cut text with the precondition restored: 1 FAIL (`security-grounds`: missing what they control, what was shown) and 2 WARN (W11, the brief's required names). The FAIL blocks the item, so cuts 1 and 4 are revised as described above and round 2 runs on the revised text. Round 2 also gets the note `author-note-round2.md` as context, which says which phrases are required security grounds and must not be cut.
