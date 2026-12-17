# POSTJUDGE-20261217-0352-1

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message in this lane's out.jsonl). Final read of the live target: 2026-12-17T03:55:24Z (anonymous REST API).

| item | decision | reason |
|---|---|---|
| HEADS-2280-PTR-20261217 (issue-edit, linuxboot/heads#2280) | hold | The exact body fails style-check twice (disclosure, security-grounds) and no orchestrator decision accepts those FAILs. The trailer is a bare "Written with AI assistance." with no "Models used:" line, so it meets neither the current nor the older accepted form. Fix: a Claude writer lane (Fable 5.1, else Opus 5.5) reworks the lead and the trailer and folds in the #2295 pointer, then a council round and a new judge; or an orchestrator decision that names the item and accepts both FAILs. |

The added line itself is sound. #2295 is an open draft by tlaurion that says "Fixes #2280". Council round 1 came back clean, and body.md is its cut-body.md byte for byte (sha256 2788831...a0). The live body and title hashes still match the item's old_* values.

## style-check (`--kind issue --repo linuxboot/heads --title <live title>`, on the exact body.md bytes)

2 FAIL, 11 WARN, saved in /srv/lanes/POSTJUDGE-20261217-0352-1/work/style-check.txt on aws2.

- FAIL disclosure: the last line is "Written with AI assistance." with no model line. This is the main reason for the hold.
- FAIL security-grounds: the first paragraph names the attacker and the gain. What was shown (the QEMU run) is in paragraph 2.
- WARN lead, 2x S11 parenthetical, 8x W11 identifier density: all on live lines this edit doesn't touch. They are the writer lane's to address in the rework, and none of them blocks on its own.

## Steps and models (from the transcripts)

| step | model |
|---|---|
| writer lane: live reads, FACTS.md, PLAN.md, added sentence, RESPONSES.md, item | Claude Opus 5.5 (117 of 117 assistant messages in /srv/lanes/HEADS-2280-PTR-20261217/out.jsonl on aws2) |
| council round 1, cut and reader | GPT 6.3 Astra (council.py record) |
| this verdict | Claude Opus 5.5 |

No mail items were in this batch.
