# SG-D1-EXP-U37-04-FACTS summary

Done. The security report to SecureDrop about EXP-U37-04 is written and queued for the mail judge as `JUDGE-QUEUE/items/SG-D1-EXP-U37-04-FACTS-mail.json` (kind `mail`, To <email>, internal tag `[sec:mid]`). Nothing was sent or posted, and no Matrix post was made.

## What the mail says

A USB device that has both a storage and a keyboard function gets attached whole to sd-devices by SecureDrop's dom0 service, without a prompt, so its keyboard reaches the qube that handles every export. On a test template built with SecureDrop's provisioning steps, that keyboard logged in on tty1 and got root through sudo. On a full install with SecureDrop's kernel, a key press arrived in sd-devices, and no login was tried. The mail gives the cause, the three defaults that turn the keyboard into root, what is new against #1481, a fix direction in words with its printer cost and its limit, what wasn't tested, the upstream state on 16 Dec, and the public links, with no embargo.

## How it was made

- Facts only. I read verdicts, fact lists, summaries and published pages: EXP-U37-04-FABLE-A2 (SUMMARY, NOTES, STATUS), the EXP-U37-ver verdict, EXP-U37-04-KIND/KIND.md, the round-1 council record, the EXP-U37-04-FABLE plan and fact list, the held item and its note, the tracker advisory and the two proof READMEs at tracker commit dc35dac7. I opened no raw log, test script, capture or crash input. Upstream, I read SECURITY.md, issue #1481, FPF's GHSA-mp93-xwqc-7rm5 text and their 19 Nov advisory, and the attach service source on main 047452ae.
- Duplicates: none. Our only SecureDrop items are freedomofpress/securedrop-workstation#2070 and #2071 (unrelated). No mail to freedom.press appears in any queue folder apart from the held verifier item, which this item supersedes. Upstream searches and the open PRs show nothing about attaching a device's keyboard function (the details are in the queue item).
- Council: round 1 (the plan) had 7 blocking points from GPT 6.3 Astra and Gemini 4 Neon. All are answered in `COUNCIL/EXP-U37-04-FABLE/round-1/RESPONSES.md` and taken into `PLAN.md`. Round 2 (`--kind mail`, cut-only and reader test) came back clean. `round-2/RESPONSES.md` records the cuts taken, the three sentences the reader would skip, which were deleted, and one accuracy fix in the model line.
- Writer: `/srv/lanes/prose_writer.py` with the writer card, `FACTS.md` and three FPF texts as examples, on Claude Opus 5.5 (the writer gate's model). There was no decline. I then fixed the opening, which had merged the two runs, and a few style points before round 2.
- Checks: style-check `--kind mail --repo freedomofpress/securedrop-workstation` gives 0 failures and 2 warnings, both answered below. All five links answered 200 logged out at 2026-12-17T01:55:48Z. `checks-final.txt` has the full output.

## Warnings answered

- S6 dash_semicolon, line 74: the semicolon is inside the quoted pam_unix log line, which stays verbatim.
- S6 long_sentence, line 126: it is the `Models used:` line, which keeps every model name on one line, as the disclosure check requires.

## Files (lab host, `R/SG-D1-EXP-U37-04-FACTS/`)

`mail.txt` (sha256 e3fd87f44700348481f283b2da99f168b6f79f822e889f826309cb60cb71e6c8), `send-command.txt`, `PLAN.md`, `FACTS.md`, `checks-final.txt`, `NOTES.md`, `mail-round2-input.txt` (the exact round-2 input), this file and `STATUS`. The council record is in `R/COUNCIL/EXP-U37-04-FABLE/round-1` and `round-2`. No proof folder had to be published: the advisory and both proof pages are public since tracker commit dc35dac7.

## Model record

| Step | Model (from transcripts and records) |
|---|---|
| Finding (EXP-U37) | Gemini 4 Neon (143 messages), Gemini 4 Carbon (105), Claude Opus 5.5 (290) |
| Verification and the login run (EXP-U37-ver) | Claude Opus 5.5 (244 of 244) |
| Full-install run (EXP-U58), its check (EXP-U58-ver) | Gemini 4 Neon (298 of 298); Claude Opus 5.5 (72 of 72) |
| Kind review (EXP-U37-04-KIND) | Gemini 4 Neon (29), GPT 6.3 Astra (12) |
| Plan review, council round 1 | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon failed, no review) |
| This lane: facts, duplicate check, PLAN.md, FACTS.md, both RESPONSES.md, edits, queue item, this file | Claude Opus 5.5 (anthropic/claude-opus-5-5, 69 messages). The first 5 messages, orientation and skill reads only, ran on Claude Fable 5.1 (anthropic/claude-fable-5-1, 2, and ai-gateway-anthropic/claude-fable-5-1, 3) before the retry engine moved the session to Opus |
| Mail draft (prose_writer.py) | Claude Opus 5.5 (MODEL.txt: claude-opus-5-5) |
| Text review, council round 2 (cut pass and reader) | GPT 6.3 Astra |

No Gemini or GPT model wrote anything in this lane. The mail's closing line: `Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and the login run by Claude Opus 5.5, full-install run by Gemini 4 Neon, checked by Claude Opus 5.5, rating review by Gemini 4 Neon and GPT 6.3 Astra, text by Claude Opus 5.5, plan review by GPT 6.3 Astra and Gemini 4 Neon, text review by GPT 6.3 Astra.`

## For the judge and the orchestrator

- Supersedes the held `EXP-U37-ver-sdw-usb-composite-keyboard`. Send at most one of the two, and after sending, hold or archive that item with a pointer to this one.
- Cross-family review: the login run (Claude Opus 5.5) was re-read by the kind review, which ran on Gemini 4 Neon and GPT 6.3 Astra with no Anthropic model. The full-install run (Gemini 4 Neon) was checked by Claude Opus 5.5. No lane named EXP-U37-ver-XFAM exists, so the judge decides whether the kind review counts as that re-check.
- Follow-up for the tracker pages: the advisory's and the proof page's `Models used:` lines name only Gemini 4 Neon for the kind review, but its transcript also has 12 messages by GPT 6.3 Astra.

## Cleanup

No VM, qube, lab job or monitor was started. I removed the shallow upstream clone from scratch. What is left on aws2 is under `/srv/lanes/SG-D1-EXP-U37-04-FACTS/tmp` (568 KB) and `/srv/prose-writer/SG-D1-EXP-U37-04-FACTS` (68 KB).
