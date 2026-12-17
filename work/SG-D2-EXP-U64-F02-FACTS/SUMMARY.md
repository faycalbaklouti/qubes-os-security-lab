# SG-D2-EXP-U64-F02-FACTS: SeaBIOS bug report for EXP-U64-F02 (sec:low), queued

The report to the SeaBIOS list is written and queued as a mail item. The text says what breaks and for whom, with the four security grounds in its first paragraph. It also says where the code is, what a fix has to do, how to check a fix, and why there is no patch, and it links the published proof page. Nothing was posted or mailed. The model didn't decline at any step, and no raw log, test script, capture or crash input was opened: the facts came from the verdict, the summaries, the fact sheet and the published advisory and proof README.

## Queue item

- Item: `JUDGE-QUEUE/items/SG-D2-EXP-U64-F02-FACTS-seabios-cbfs-payload-mail.json` (copy in this folder).
- Mail: `mail.txt` in this folder, sha256 `179583009f6519f4b57a04b5bfc79019babdab6a2eac021a61f7481b4b187b03`. It is byte for byte the cut text of council round 1.
- Subject: `CBFS payloads run without a TPM measurement [sec:low]`. To <email>, Cc Kevin O'Connor <email> and Stefan Berger <email>, from faycalbaklouti <uugzozefng@proton.me>. The sources for each recipient are in the item.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7e36b1be0d28bd3f44f7c76c99f39a6a165f0ff4/proofs/seabios__seabios__cbfs-payload-unmeasured. It is already published and answered 200 logged out on 17 Dec 01:27 UTC, so there is no proof-for-publish folder.
- It supersedes the held verifier item `EXP-U64-ver-seabios-cbfs-payload-mail`, which is still in items/ with its held/ note. At most one of the two may be sent. The item asks the mail judge to move the old one out after sending. I didn't touch the other lane's files.
- Before sending, the mail judge must subscribe the sending address to the list, because SeaBIOS accepts posts only from subscribers. It must also redo the duplicate check, and hold the item if SeaBIOS master has moved past 28aa4634, because the text says 28aa4634 is still the head.

## Council (qubes-submission-council)

| Step | Result | Record |
|---|---|---|
| PLAN.md | Option A: a new list thread, a report in words, no patch, two Ccs. Evidence: SeaBIOS Mailinglist.md and Contributing.md, Kevin O'Connor's 16 Nov 2026 answer on AI tools, the three human reports used as examples | `PLAN.md` |
| Plan options | Critiqued earlier for the same item in `COUNCIL/EXP-U64-F02-WRITER/round-1` (GPT 6.3 Astra and Gemini 4 Neon both chose A); its accepted points are kept | that round's RESPONSES.md |
| Round 1, mail, cut-only with a reader test | clean: GPT 6.3 Astra applied 7 cuts (0 not found), and the reader restated the lead with 0 open points | `COUNCIL/SG-D2-EXP-U64-F02-FACTS/round-1/` (SUMMARY.md, RESPONSES.md, cut text) |

The brief asked for one cut-only round, so the plan had no round of its own. Every cut and reader point is answered in round-1/RESPONSES.md. Nothing was restored after the cuts. The words (`\S+`) went from 556 to 538.

## style-check

`style-check --kind mail --repo coreboot/seabios --sec --title "CBFS payloads run without a TPM measurement [sec:low]" mail.txt`: 0 failures and 6 warnings (`style-check-mail.txt`). Without `--sec` the result is the same. Each warning:

1. T5 phatic, line 1, "Hi": kept. The human reports on the SeaBIOS list open with a greeting (the examples open with "Hi," and "Hello!"), and the point comes in the next line.
2. S6 long sentence, line 3, the attacker sentence: kept. It states the attacker and what they control, the first security ground, and the reader restated it correctly. Splitting it would need a second round, which the brief didn't ask for.
3. S6 long sentence, line 7, the boundary and who is affected: kept for the same reason. It carries the boundary and the affected users together, and the reader restated both.
4. S6 long sentence, line 36, the build sentence: kept. It gives the tested commits and versions that a maintainer needs to reproduce the test.
5. S6 semicolon, line 48: kept. The clause after it ("only bootorder and the img/ payload are new") names the pair of images the sentence compares, which answers the reader's "both images" point.
6. S6 long sentence, line 60, the disclosure: kept. It is the required one-sentence disclosure, and it names the model of each step.

The INFO prompts (S2 heavy subject on lines 3 and 19, W7 "This" on line 10, S3 passive on line 20) were re-read: each subject or pronoun refers to the sentence just before it, so none changes.

## Duplicate check (17 Dec 01:20-01:27 UTC)

| Source | Result |
|---|---|
| Tracker `docs/submissions.md` | No SeaBIOS, coreboot, CBFS or tcgbios line |
| ACTIONS.md (ops and RESUBMIT-20261214) | No SeaBIOS line, only an unrelated heads item |
| F-mail-ledger | No SeaBIOS entry |
| JUDGE-QUEUE items, claimed, done, held | Only the verifier's held `EXP-U64-ver-seabios-cbfs-payload-mail`, which this item supersedes |
| SeaBIOS list archive, Nov and Dec 2026 plus keyword searches | No report about unmeasured CBFS payloads |
| SeaBIOS master | Still 28aa4634 (22 Oct 2026), with no commit about payload measurement |

## Models per step

| Step | Model | Source |
|---|---|---|
| Finding and first run | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`), 100% of turns | EXP-U64 SUMMARY.md, EXP-U64-ver verdicts.json |
| Verification (second run, verdicts) | Claude Opus 5.5 (`anthropic` and `ai-gateway-anthropic` routes) | EXP-U64-ver SUMMARY.md |
| Published advisory and proof README | Claude Opus 5.5, with text review by GPT 6.3 Astra | FINDINGS-EXP-U64 SUMMARY.md |
| Mail text (both drafts) | Claude Fable 5.1 (`claude-fable-5-1` in prose_writer's MODEL.txt) | `MODEL-1.txt`, `MODEL-2.txt` |
| Cut pass and reader test | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | round-1/SUMMARY.md |
| This lane: fact sheet, plan, council responses, queue item, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) on 59 of the 60 answered turns. The first turn (the todo list) ran on Claude Fable 5.1, then two provider errors moved the session. No refusal. | this lane's out.jsonl |

The mail's disclosure line matches this table: "Gemini 4 Neon found the problem, Claude Opus 5.5 reproduced it in QEMU, Claude Fable 5.1 wrote this report, GPT 6.3 Astra reviewed the text, and no person re-ran the steps by hand."

## Notes on the text

- The first draft (`mail-writer-1.txt`) turned the "who is affected" sentence into a prediction that sealed secrets and attestation "won't notice", which the test never exercised. It also carried the disclosure line I had supplied before the writer gate switched to Fable 5.1, so the line named the wrong writer. I corrected both in `FACTS.md` and ran the writer again, so the whole text comes from one writer. Round 1 judged the second draft (`mail-r1.txt`).
- The mail leaves out Qubes OS and Anti Evil Maid, the coreboot CRTM bug, SeaBIOS change 96058, the first run, the unpublished prototype and the choice of PCR, as PLAN.md says.

## Follow-ups (not done here)

- After the mail goes out, the advisory's Fix state ("This tracker has no record of a report to SeaBIOS") needs the thread link (docs refresh).
- The verifier's held item `EXP-U64-ver-seabios-cbfs-payload-mail` should leave items/ once this one is sent or decided.

## Files

`PLAN.md`, `FACTS.md`, `NOTES.md`, `mail.txt` (final), `mail-r1.txt` (round 1 input), `mail-writer-1.txt` (first draft), `MODEL-1.txt`, `MODEL-2.txt`, `style-check-mail.txt`, `SG-D2-EXP-U64-F02-FACTS-seabios-cbfs-payload-mail.json`, `STATUS`.
