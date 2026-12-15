# RESUBMIT-CODE-gui-daemon-w2a: lane notes

Lane host aws2 (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330). Model: anthropic/claude-fable-5-2 (lane.conf).

skills loaded: qubes-code-quality (89ff5616), qubes-description-quality (f4e23140), clear-human-communication (ce0062ea), qubes-submission-council (c4bf7894), qubes-maintainer-review (cac13d2e) 2026-12-14T21:41:53Z
guide read: qubes-gui-daemon (references/repos/qubes-gui-daemon.md 91c202f6, family guide gui.md) 2026-12-14T21:41:53Z
rules read: /srv/lanes/rules/{BRIEF,PROOF-RULES,REVIEW-RULES,ISSUE-FIX-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-14T21:41:53Z

## Model route change (2026-12-14T21:58:16Z)
The harness reported: anthropic/claude-fable-5-2 failed and the retry engine moved this session to ai-gateway-anthropic/claude-fable-5-2. Same model (Claude Fable 5.2), other route. No Gemini or Opus turn so far; the transcript (out.jsonl) is the record.

## Thread state read from the snapshot (taken_at 2026-12-14T21:26:09Z)
All five PRs are open, mergeable, one commit each, no review, no comment, no label. Nobody asked for a change, so no reply.txt and no reply_file.
main is 4d8c2519ec70 (5 Dec). Heads: #190 f1487285 (base 9d1dc96), #191 c61820de (base 9d1dc96), #195 987b810b, #196 bd2b839c, #197 aa2cd140 (base 4d8c251).
git diff --shortstat origin/main...head: #190 1 file, 33+/19-; #191 1 file, 22+/24-; #195 1 file, 13+/6-; #196 1 file, 21+/11-; #197 6 files, 525+/8-.
Every head carries the trailer "Co-authored-by: sisyphus-dev-ai", which the 14 Dec rule drops.
Patch authors by the attribution record (RESUBMIT-ATTRIB/attribution.json): #190 unknown, #191 unknown, #195 Claude Opus 5.5, #196 Claude Opus 5.5, #197 Claude Opus 5.5. None is by Claude Fable 5.2.
Duplicate check: JUDGE-QUEUE items, claimed, done, held, prejudge and verdicts hold no entry for gui-daemon #190, #191, #195, #196 or #197; lane RESUBMIT-CODE-gui-daemon did #193 and #198, lane -w2b has #199 to #201.

## Fifth run (2026-12-15, from 13:31 UTC), written by anthropic/claude-opus-5-5

Session model from the environment: PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5. The writer gate (family.note) records Fable 5.2 as unavailable and Opus 5.5 as the writer, so under the 15 Dec rule ("while Fable 5.2 access is constrained, Fable 5.1 or Opus 5.5 write instead") Claude Opus 5.5 writes the code and the lane records in this run; every record names it.
skills loaded: qubes-code-quality/SKILL.md 89ff5616, qubes-description-quality/SKILL.md f4e23140, clear-human-communication/SKILL.md ce0062ea, qubes-submission-council/SKILL.md c4bf7894, qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6, qubes-code-quality/references/families/gui.md 9b988374, ref/DUP-INSTRUCTIONS.md 529d999b, ref/JQ-README.md 29999806 2026-12-15T13:35:03Z
guide read: qubes-gui-daemon (references/repos/qubes-gui-daemon.md, families/gui.md) 2026-12-15T13:35:03Z
Earlier attempts (from their transcripts): attempt 1 (14 Dec 21:39 to 22:08 UTC, Fable 5.2) and attempt 4 (15 Dec 12:05 to 12:13 UTC, Opus 5.5) only read sources; attempts 2 and 3 ended on provider errors before any turn. No decision, code, lab run or queue item came out of them. Nothing of this lane runs on any host (checked 13:33 UTC: no process, no lock, no qube; the e2e-w2a-* qubes on the second bare-metal host belong to RESUBMIT-CODE-core-admin-w2a).

## Model route change (2026-12-15T14:33:14Z)
The harness reported that anthropic/claude-opus-5-5 failed and moved this session to ai-gateway-anthropic/claude-opus-5-5: the same model (Claude Opus 5.5) on another route. No Gemini or other-family turn so far.
