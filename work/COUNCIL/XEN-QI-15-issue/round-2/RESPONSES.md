# XEN-QI-15-issue, round 2: author responses (Claude Opus 5.5)

Round result: clean. Cut critic and reader for both artifacts: openai/gpt-6.3-astra (council.py accepts an answer only when the actual model matches). Context given to the critic: FACTS.md and `author-note-round2.md`, which lists the phrases that are required grounds or required by the brief.

Input `inputs/body.md` sha256 `53bff8df...400c` (518 words by `wc -w`). Cut text `cut-body.md` sha256 `0cf70718...a1b` (498 words). Final body sha256 `947204a3393871db39214cb08edd9ce7b59757de933c8f870200442b05f2bccd` (500 words). The final body is the cut text with cut 1 reverted and nothing else changed. The title is unchanged (`cut-title.txt` equals the input, sha256 `cde2a277...58be`).

## Cuts on body.md

1. REPLACE "The PV domain can be a qube switched to PV mode (not the default) or a PV stub domain." WITH "This can be a qube switched to PV mode (not the default) or a PV stub domain.": reverted to the input wording. The sentence right before it is about the victim domains ("only from domains that entered Xen from ring 3 on that CPU"), so "This" can be read as the victims. That hides a security ground: the attacker needs a qube switched to PV mode, which isn't the default, or a stub domain's kernel, and that sets how common the attack is. W7 says to repeat the noun when the antecedent is further back, and `style-check` flagged this "This" (W7, INFO). The reverted sentence is the round-2 input, which the critic and the reader saw.
2. REPLACE "In R4.4, dom0 and the stub domains also run in PV mode, so their addresses can leak." WITH "In R4.4, dom0 and stub domains run in PV mode.": accepted. The opening sentence already says dom0 addresses leak, so the dropped clause only repeated it.
3. REPLACE of the Intel sentence ("On Intel, FRED is opt-in (`fred=1`) and Xen calls it a tech preview, so few machines use it today."): accepted. Same facts.
4. REPLACE "The four lines after it ..." WITH "The next four lines copy from `regs` to `gregs`.": accepted. Same fact.
5. REPLACE of the first three workaround sentences ("Workaround: add `fred=0` to the Xen command line to use IDT delivery. Stock 4.22.0 then leaked no addresses in any of the four tests."): accepted. Same facts.
6. REPLACE of the untested user-space sentence ("I didn't test whether PV guest user space, including the device model, can reach this path."): accepted. Same open question.

## Cuts on title.txt

NO EDITS. The judge's title stays.

## Reader points (body.md)

- Answers 1 to 4 restate the problem, who is hit, the limits, the cause and the workaround correctly, and answer 2 names the attacker as "an attacker controlling a 64-bit PV guest kernel".
- Answer 5, "whether the corrected R4.4 hypervisor passes the same cross-domain test": FACTS.md records the reversed assignment only on stock 4.22.0, and the text says so. No change.
- Answer 5, "whether the result holds on real FRED hardware" and "whether controlling a stub domain's device model is sufficient without guest kernel control": the text says both were not tested. No change.
- Answer 5, "what the remaining 32 non-zero returns on R4.4 contained, if known": FACTS.md doesn't say, so I can't add it. It's left to the proof page. No change.
- Answer 6, "This breaks domain isolation.": kept. It names the boundary, one of the four security grounds the brief wants first in Brief summary, in four words.
- Answer 6, "The precondition is Xen 4.22 with FRED in use.": kept. It is a security ground (the precondition), restored in round 1 for the same reason.
- Answer 6, the scripts sentence and the test-names sentence in Steps to reproduce: kept. The brief requires the names of the commands the proof runs, and the test names give "the four tests" under Workaround its referent.
- Answer 6, the staging and stable refs: kept. The brief requires the upstream status with its refs.
- Answer 6, the disclosure sentence: kept. It always stays.
- Answer 7, no "Testing and verification" fold: not applicable to an issue (D2.6 is the PR rule; the template has six headings). FACTS.md has no verbatim trace lines to fold, and the logs are on the proof page, which the reader said they would open.

## Reader points (title.txt)

- Answers 1 and 2 restate the title correctly. Answers 3 and 4 are "not stated" by design, since a title states the symptom only (D3.3).
- Answer 5 (FRED default, which domains receive the addresses, evidence) and answer 7 (cross-domain evidence on a live system): the body answers them. FRED is the default on AMD Zen 6, a PV domain whose kernel the attacker controls receives the addresses, and the dom0 counts are under Actual behavior. The body also says no installed Qubes system was tested.

## After this round

`style-check --kind issue --repo QubesOS/qubes-issues --title "<title>" --sec` on the final body: 0 FAIL, 2 WARN (W11 on the two required name lists). The answers are in the lane's NOTES.md.
