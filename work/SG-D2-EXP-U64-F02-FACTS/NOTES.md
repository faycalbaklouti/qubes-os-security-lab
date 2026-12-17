# SG-D2-EXP-U64-F02-FACTS lane notes

Lane host aws2 (qubes-lab-aws2), boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Lab host aws, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (both read 2026-12-17T01:28Z).

Session model: lane.conf says anthropic/claude-fable-5-1; the first turn ran on it, then the retry engine moved the session to ai-gateway-anthropic/claude-fable-5-1 and then to anthropic/claude-opus-5-5, which did all the work below.

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-17T01:16Z

No repository guide applies: the item is a bug report without a patch, and there is no references/repos/seabios.md (only qubes-seabios.md, the Qubes packaging repository).

## Sources read (facts only)

- EXP-U64-ver/verdicts.json and SUMMARY.md (the F02 paragraph), EXP-U64-ver/tracker-notes.md.
- FINDINGS-EXP-U64/FACTS.md and SUMMARY.md (the fact sheet and record of the published tracker pages).
- EXP-U64-F02-WRITER-A2/SUMMARY.md and NOTES.md (the decline record), EXP-U64-F02-WRITER/SUMMARY.md.
- COUNCIL/EXP-U64-F02-WRITER/round-1/RESPONSES.md and round-2 GPT 6.3 Astra critique (what the earlier critics blocked on).
- Published tracker pages at commit 7e36b1be0d28 (on origin/main): the advisory advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md and proofs/seabios__seabios__cbfs-payload-unmeasured/README.md. README only; no log, script, capture or crash input of the proof folder or of the finder and verifier lanes was opened.
- SeaBIOS docs (Mailinglist.md, Contributing.md) as copied by EXP-U64-F02-WRITER/context/.
- SeaBIOS list archive (mail.coreboot.org hyperkitty), and a blobless clone of upstream SeaBIOS for git log only.

## Log

- 01:16Z skills loaded; read the verdict, summaries, decline record and published pages.
- 01:20Z duplicate check (results in SUMMARY.md).
- 01:22Z SeaBIOS list: Kevin O'Connor's answer of 16 Nov 2026 in the thread "My SeaBIOS patches were written with AI assistance" (https://mail.coreboot.org/archives/list/<email>/thread/AQZIUBBFILNL3NCFU7PAJXNG3XIHERXE/): no stated AI policy; tools during development are fine; "if a tool is creating a change and a person is just a proxy between the maintainers and that tool then I'm not comfortable with that". Used in PLAN.md.
- 01:25Z upstream SeaBIOS master is still 28aa46349b97 (2026-10-22), the commit the verification used.
- 01:27Z proof permalink https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7e36b1be0d28bd3f44f7c76c99f39a6a165f0ff4/proofs/seabios__seabios__cbfs-payload-unmeasured answers 200 logged out, and so does its raw README.
- 01:29Z PLAN.md and FACTS.md written. 01:31Z prose_writer.py draft 1 by Claude Fable 5.1 (the writer gate had switched from Opus 5.5). It turned the affected-users sentence into an untested prediction and carried my disclosure line with the wrong writer. Both were fixed in FACTS.md.
- 01:33Z prose_writer.py draft 2 by Claude Fable 5.1 (`mail-r1.txt`).
- 01:36Z council round 1 (mail, cut-only with reader test), GPT 6.3 Astra: clean, 7 cuts applied, lead restated. 01:38Z RESPONSES.md written. mail.txt is the cut text byte for byte.
- 01:38Z style-check --kind mail: 0 failures, 6 warnings (answered in SUMMARY.md).
- 01:40Z queue item JUDGE-QUEUE/items/SG-D2-EXP-U64-F02-FACTS-seabios-cbfs-payload-mail.json placed. It supersedes the held EXP-U64-ver-seabios-cbfs-payload-mail.
