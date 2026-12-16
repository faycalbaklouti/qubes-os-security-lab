# RESUBMIT-V3-ISSUES-other-3: summary

All five issues were rewritten to the 15/16 Dec standard and queued as `issue-edit` items. None was skipped. No maintainer disputes a finding: palainp on #45 now agrees there is an issue, and reynir on #19 asked for a reference, which we gave. Every sentence a maintainer quoted is kept word for word.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| mirage/mirage-net-xen#128 | written; title unchanged; RX-queue result first, harness-only scope in the lead, one fold with three labelled runs; issue first, no PR (palainp's request) | r1 plan blocking (answered), r2 prose blocking (reader: patches not described), r3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128.json |
| mirage/shared-memory-ring#45 | written; new title (old one carried the retracted Int32/2^31 claim); palainp's quoted sentence kept, correction right after it; points to #46 | r1 plan blocking (answered), r2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45.json |
| reynir/qubes-mirage-ssh-agent#19 | written; new title (symptom); items 1 and 2 quoted by reynir kept word for word; points to #20 | r1 plan blocking (answered), r2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19.json |
| robur-coop/qubes-miragevpn#24 | written; new title (symptom); strikethrough and obsolete harness line gone; points to #25 | r1 plan blocking (answered), r2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24.json |
| rust-vmm/rust-vmm#221 | written; new title; six full-log folds replaced by one fold of decisive lines; two claims without before-fix evidence dropped (zero-length mmap, memmove mechanism) | r1 plan blocking (answered), r2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-rust-vmm-221.json |

Tags: all five keep `[bug:mid]`; I don't propose a change.

Folders (FACTS.md, PLAN.md, ex1-3.md, body.writer.md, body.md, title.txt where the title changes, style-check.txt, queue-item.json): `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-other-3/ISSUE-<repo>-<number>/`. Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-3-<repo>-<number>/`, with RESPONSES.md in every round. Proof links point to tracker commit `5eafd3b0`, the tracker HEAD when I started. No new proof folder was needed, so proof-for-publish/ is empty.

## Edits after the writer and after the cuts (Claude Opus 5.5)

- All: removed the writer's `# Title` lines, qubes-issues template headings (wrong outside QubesOS/qubes-issues) and PR-style bold Testing spoilers. Also wrote the disclosure as one `Written with AI assistance: ...` sentence.
- #19: removed two reproduction commands the writer made up (`qrexec-client -d <agent qube> user:id` was never run as written). Round 2: restored item 2 word for word after a cut rewrote it.
- #45: replaced the writer's "milder form" wording and its claim that block rings are exposed (not tested). Round 2: restored palainp's quoted sentence after a cut replaced it.
- #24: "I think the cause is" became a plain statement, because the #25 test confirms the cause.
- #221: removed the writer's numbered steps that presented an untested command sequence as run.
- #128: round 2 added what the patches do (reader point). Round 3: restored "for discussion".

## Style check: no FAIL; remaining WARNs, one sentence each

- All five, S6 long sentence on the disclosure line: the rule asks for one disclosure sentence, so it can't be split.
- #45 S6 semicolon (line 7): it is palainp's quoted sentence, kept word for word.
- #128 lead names code (`Netif`): the backend's module name is the subject of the report in this repository, and the sentence names no file or function.
- #19 lead names code (`ssh-add`, the error text): the command the user runs and the exact error are the symptom a user searches for.
- #221 lead names code (`MmapXenFlags::GRANT | NO_ADVANCE_MAP`): the bug exists only in that mode, so the flags define who is affected.
- #221 title component prefix: rust-vmm is a monorepo whose issue titles carry the crate prefix (#238, #133). The no-prefix rule is the qubes-issues convention.
- W11 identifier density (#128 lines 3 and 5, #45 line 3, #19 lines 1, 5 and 7, #221 lines 5 and 6, all cut text): each sentence names the field, function or status a maintainer has to look up, with the permalink next to it.
- #24 W12 possessive ("server qube's `tun0`", "client qube's `eth0`"): this comes from the council's cut. The possessives sit on qubes, not on identifiers, and the "of" form was the version the cut shortened.

## Follow-ups for the orchestrator (tracker, read-only for lanes)

- `proofs/mirage__shared-memory-ring__46/README.md` ends with "The unit tests cover that arithmetic.", which our 15 Dec comment on #45 retracted. The new #45 body uses that page only for the live runs.
- In `proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md`, the stock column lists T5/T6 results, but the stock run (`netif-harness.log` run A) stopped in T4. The #128 body attributes T4 and T5 to run B.

## Model record (my transcript, writer.log, council records, RESUBMIT-ATTRIB/attribution.json)

| step | model |
|---|---|
| finding | #128, #24: Gemini 4 Carbon. #45, #19, #221: unknown (attribution.json) |
| earlier verification | #128: Gemini 4 Neon and Claude Opus 5.5. #45: Claude Fable 5.2 and Gemini 4 Carbon, wrap test Claude Opus 5.5. #19, #221: Claude Opus 5.5. #24: Gemini 4 Carbon |
| earlier review | #45, #19, #24: Claude Opus 5.5. #128, #221: unknown |
| plans, fact sheets, cause checks against upstream source, edits, style checks, queue items (this lane) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`); no refusal fallback answered in this session |
| text draft | Claude Fable 5.1 via prose_writer.py in a clean context (writer.log: `model=claude-fable-5-1`) |
| council critique (plan, cut, reader; all rounds) | GPT 6.3 Astra (`openai/gpt-6.3-astra`), the only critic that answered |
| kind judgement | `[bug:mid]` kept as filed; the round-1 critic (GPT 6.3 Astra) agreed for all five, and for #45 also the earlier REPLY-MIRAGE-RING-45 judge (Claude Opus 5.5) |

## Notes

- The anonymous GitHub API quota was used up. I took the issues from GITHUB-SNAPSHOT (taken 04:07Z on 16 Dec) and the example issues from github.com HTML pages. Each queue item tells the judge to re-read the live thread before the PATCH and hold if a maintainer has commented since the last activity seen.
- Upstream heads were checked with `git ls-remote`. ssh-agent moved to `2ea4df8` and rust-vmm to `e7976dd`. The affected code (`unikernel.ml` L18-21, `vm-memory/src/mmap/xen.rs`) is unchanged there, and the permalinks point at code that still applies.
- No VMs, labs or bare-metal jobs were started; nothing to clean up.


## Hold answer, 2026-12-16T06:19Z

All five items were held at 04:52Z for one reason: the linked proof page had no "Models used for each step of <issue>" section. That section is written by the pipeline (models_step.py) from each item's models record, but the tool only picks up items whose lane STATUS reads done, and this lane wrote STATUS after it queued the items, so the pre-judge ran first. Nothing in the texts, titles or models records changed (the pre-judge passed them and they agree with RESUBMIT-ATTRIB/attribution.json). No council round was needed because no text changed.

| issue | change to the item | queue item |
|---|---|---|
| mirage/mirage-net-xen#128 | note only; file newer than the hold | RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128 |
| mirage/shared-memory-ring#45 | note only; file newer than the hold | RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45 |
| reynir/qubes-mirage-ssh-agent#19 | note only; file newer than the hold | RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19 |
| robur-coop/qubes-miragevpn#24 | note only; file newer than the hold | RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24 |
| rust-vmm/rust-vmm#221 | proof now names proofs/rust-vmm__rust-vmm__issue-221/README.md (the issue's own page) instead of the QubesOS/rust-vmm#1 PR page, so the section lands on the issue's page; body unchanged | RESUBMIT-V3-ISSUES-other-3-rust-vmm-221 |

Models for this step: Claude Opus 5.5 (this lane's transcript), no fallback.


## Reply to palainp on mirage/mirage-net-xen#128, 2026-12-16T13:05Z

All five issue edits above were posted at 08:07Z (JUDGE-QUEUE/done), so the earlier holds are closed.

palainp asked at 12:48 UTC whether his three-point summary is right, and said he will write the PR himself. All three points are right. His shared-memory-ring#47, merged at 12:30 UTC, changed point 1. I re-ran the harness with stock mirage-net-xen 03d7ac1 and shared-memory-ring main 554881e. The RX overflow no longer happens (T1 consumed=256, was 512), and req_prod = 9999 no longer ends listen (T4 PASS). T2, T3 and T5 still fail. Point 3 is neither of his guesses: status 2 is not a defined netif status, so TX.Response.read calls failwith (tX.ml L114), and DROPPED is matched explicitly in check_reply (netif.ml L238-245) and re-raised from Lwt.on_failure (L826-829).

| item | written or skipped and why | council result | queue item |
|---|---|---|---|
| reply on mirage/mirage-net-xen#128 | written: says yes with the #47 update, one line per point, no PR from us, offers to run our reproducers against his PR | round 1 (cut-only) clean, RESPONSES.md present | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-reply-128.json |

Files: REPLY-128/ (FACTS-reply.md, reply.writer.md, reply.md, style-check.txt, writer.log). Council: COUNCIL/RESUBMIT-V3-ISSUES-other-3-reply-128/round-1. Proof folder to publish: proof-for-publish/mirage__mirage-net-xen__128-ring47-rerun/ (README.md and the run log; host name removed; style-check 0 FAIL; tracker check-ignore clean).

Style-check WARNs on the reply, one sentence each:
- S11 and W11, line 3: the brief asks for the function and file that raise, so the two links and identifiers stay.
- W11, line 5: point 3 asks which match is involved, and check_reply with its three statuses is that answer.
- S6 semicolons, line 9: the disclosure sentence lists the steps and their models, and the rule asks for one sentence.

Proof README WARNs: the lead names versions because the page compares exactly two ring versions, and the parenthetical holds the commit that includes #47.

Models for this step: Claude Opus 5.5 did the code reading, the harness re-run, the fact sheet, the edits and the queue item. Claude Fable 5.1 wrote the draft (prose_writer.py). GPT 6.3 Astra did the council cut and reader. No refusal fallback answered.

Cleanup: no VMs or labs started. The harness build ran in /srv/lanes/RESUBMIT-V3-ISSUES-other-3/scratch on aws2.

## Reply to palainp on mirage/mirage-net-xen#128, round 2 (16 Dec 13:18 UTC)

| item | result | council | queue item |
|---|---|---|---|
| reply to palainp's 12:48 UTC question | rewritten for the hold: mirage/shared-memory-ring#47 is written in full, and no bare #47 is left | round 2, cut-only, clean (4 cuts, 0 reader points); RESPONSES.md written | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-3-reply-128.json (updated in place) |

Models for this step: Claude Opus 5.5 (this lane) changed the references and wrote RESPONSES.md. GPT 6.3 Astra was the cut and reader critic. The text was originally written by Claude Fable 5.1. PLAN.md is waived per ORCHESTRATOR-DECISIONS.md. Style check: 0 FAIL, 5 WARN; each WARN is answered in the item notes.
