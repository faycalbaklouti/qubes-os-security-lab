# XEN-QI-W-14 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review, qubes-code-quality 2026-12-21T08:34Z
writer model (from PI_MODEL in this session): anthropic/claude-opus-5-5
host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

duplicate check 2026-12-21T08:37Z: submissions.md (refreshed 04:05 UTC) has no cache-flush match; GitHub snapshot (taken 07:41 UTC, 230 items) has no title match; JUDGE-QUEUE has only EXP-U67-gnttab-cache-flush-mail (kind mail, target security@xenproject.org, the 18 Dec Xen security report) and no XEN-QI-14 item. Not a duplicate.

## Writer run (2026-12-21)
prose_writer.py --item XEN-QI-14-issue --kind issue --repo QubesOS/qubes-issues --facts FACTS.md --task <PLAN.md 'Writer task' line> --out body.md, no examples.
Result: WRITER-OUT body.md model=claude-opus-5-5 (MODEL.txt: claude-opus-5-5; gate state up on anthropic/claude-opus-5-5). Original kept as tmp/body.writer-original.md (sha256 ae8306858438401d4e6c660bf662981bdaaf3a9d7d950c745995779622ab006e).

## Pre-council edits by this lane (anthropic/claude-opus-5-5), all to clear style-check findings on the writer's draft (tmp/body.draft0.md: 3 FAIL, 5 WARN)
- Dropped the writer's first line `Title: ...`: the body starts with the first template heading (templates.md).
- Release line `R4.3 (xen-hypervisor 4.19.6-9.fc41)` -> `Qubes OS R4.3, \`xen-hypervisor 4.19.6-9.fc41\`` (qubes-maintainer-review 0b.13: start with Qubes OS).
- Sentence 1 no longer names `GNTTABOP_cache_flush` (WARN lead: first sentence names code); the op name stays in the quoted upstream commit title.
- Three FAILs `internal: 'nested lab'`: the summary now says "in a KVM VM under OVMF firmware with S3 enabled" (FACTS.md evidence tier: "in a KVM VM under OVMF"), the limitation reads "Every run used a KVM VM with an Ubuntu dom0 kernel. I didn't test it on real hardware or with a Qubes dom0.", and the disclosure drops "in a nested lab".
- W11 in Steps: the four XTF guest names went into a plain list (one identifier per line); the names stay because the brief asks for the names of the commands the proof runs.
- S11 x2: the branch refs lost their parentheses and became one sentence that mirrors the FACTS.md wording ("on stable-4.21 5304bfb157 ... not on stable-4.19 f671f965a5 ...").
- S6 on the disclosure: shortened to "AI ran the tests and built the backport, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it."
- Wording kept closer to FACTS.md: "fixed this for 4.21 and later with 5642a6055c" (FACTS.md upstream status) instead of "removed the operation on x86"; "18 Dec 2026" (the fact sheet is dated 21 Dec 2026); Expected now names Xen as the actor (S3 INFO).
Result on tmp/body.draft1.md (= council round-1 input, sha256 252d61b9e13702b7b3e9ecf6ebaca3ca1eb751bf4a2c904bc092afc43de522b3): 0 failures, 0 warnings.

## Council round 1 (2026-12-21)
council.py --item XEN-QI-14-issue --round 1 --kind issue --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 --context FACTS.md body.md
Cut pass and reader: openai/gpt-6.3-astra; 9 cuts applied, 0 not found; reader restated the lead; RESULT: clean (0 open reader points).
Final = cut-body.md + the brief's what-breaks sentence restored word for word + the reader-skimmed "Qubes patches" sentence deleted (round-1/RESPONSES.md). Every sentence is verbatim from the round input or the cut text.
Final body.md sha256 b7312820ea9d139f3dbc9470105a76ca1563c420043454f144cecb860b89f6b9

## style-check on the final text
style-check --kind issue --repo QubesOS/qubes-issues --title "PV domain can crash Xen 4.19 with a grant-table cache flush at a page offset [bug:low]" body.md -> result: 0 failures, 0 warnings (tmp/style-check.final.txt).
No WARN to answer. INFO lines: title 76 characters before the tag (the judge's title, kept as the brief asks); 367 visible words against a human median of 144 (information only; the length comes from the parts the brief requires: grounds, the user sentence, proof link and guest names, upstream refs, backport result, report date, limitation and workaround).
D6 row 8 note: the four XTF guest names start with `exp-u67`, which looks like an internal ID; they stay because they are the test names in the public proof folder and the brief asks for the names of the commands the proof runs. style-check raised nothing on them.
D6 row 9 (every claim on the linked page): not checked here, because this lane may read only FACTS.md; the judges check the links and facts.
