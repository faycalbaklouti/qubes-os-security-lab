# RESUBMIT-PROSE-mgmt-salt lane notes

writer model: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 unavailable at start, see family.note on aws2)
skills loaded: qubes-description-quality qubes-code-quality clear-human-communication qubes-submission-council 2026-12-15T13:28Z
guide read: qubes-mgmt-salt 2026-12-15T13:28Z
skills loaded: qubes-description-quality qubes-code-quality clear-human-communication qubes-maintainer-review qubes-submission-council qubes-mgmt-salt guide bun omo-relay 2026-12-15T15:30Z

## 15 Dec, work log (UTC)

- 13:26 Started from zero: no lane folder on the lab host. Inputs read: code lane DECISION.md, FACTS.md (PROOF_URL already replaced by the tracker permalink, commit 5b975265 on tracker main), push.md, the final patch (17909d5f, tree 2875bb75, 15+/12-), commit-msg.txt, TESTS.md, LIVE-FINDING.md, the proof README (same SHA-256 as the published one, 6b9226ff...), PR-50/traces.md (840ce6b7..., five folds, each log byte for byte from the proof's logs/), the live queue item, attribution.json, the GitHub snapshot (taken 13:08:50Z).
- PR thread: open, head 81774bc7, no labels, no comment, no review; QubesOS/qubes-issues#11412 has no comment. Nothing quoted by a person, so the body is written new.
- Kind: SEC-KIND-XFAM/final has no record for QubesOS/qubes-mgmt-salt#50 or QubesOS/qubes-issues#11412; the title keeps [sec:mid], the same tag as the issue. No title.txt.
- Writer: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable at start). council.py --author anthropic/claude-opus-5-5, so the critics are GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.
- 13:40 Council round 1 (plan): blocking, 2 valid critiques (Carbon timed out). All 22 points answered in round-1/RESPONSES.md.
- 14:07 Council round 2 (prose) on body.md v3 (sha256 e498d4b7...).
- 14:22 Council round 2 (prose) on body v3: blocking, 3 valid critiques (GPT 6.3 Astra 2 blocking, Gemini 4 Neon 2, Gemini 4 Carbon 0 and ready after the non-blocking changes); both blocking points were the same (`<target>` outside code would be eaten as HTML; "Normal runs worked as on main" went past the record). All 21 points answered in round-2/RESPONSES.md.
- 14:34 Council round 3 (prose) on body v6 (sha256 9e29e474...).
- 14:31 The session moved to the ai-gateway-anthropic route of Claude Opus 5.5 after a failed call on the direct route (same model; the text step stays Claude Opus 5.5).
- 14:52 Council round 3 (prose) on body v6: clean, 2 valid critiques (GPT 6.3 Astra, Gemini 4 Neon; both "ready after the non-blocking changes"; Gemini 4 Carbon timed out). The accepted points change the text, so round 4 judges v7. All 14 points answered in round-3/RESPONSES.md.
- 14:55 Council round 4 (prose) on body v7 (sha256 9e85841d...), the last round the council process allows.
- 15:31 After compaction, openai/gpt-6.3-astra checked the round 4 process and queue. All three threads were waiting for slots. The 900-second critic timeout starts after a slot is acquired. The reviewed input path contains the same body hash as the lane draft. GPT handled the status check and internal records, not the PR text.
- Follow-up, not done here: the code lane's trace builder (scripts/make_pr_traces.py) copies Salt's ANSI colour codes into the folds (198 sequences in this body); stripping SGR sequences there, with a note in the proof folder, would make future folds easier to read.

## Incident: a forked copy of this session ran the task (13:29-13:34)

The memory reflection run 1 of this session (transcript under ~/.omo/memory/agents/resubmit-prose-mgmt-salt-7137985f/runtime/reflection/runs/reflection-run-1/ on the lane host) ran this lane's task with the full tool set: it wrote a PLAN.md and a body.md into this folder on the lab host, ran the checker, and started a round-1 council at 13:32:52 that kept running orphaned after the fork exited at 13:34:47 and wrote its own SUMMARY.md into the shared round folder at 13:48:08. This session's files replaced all of them (PLAN.md 13:39:50, round-1 SUMMARY.md 13:55:14, body.md 14:07). The fork queued nothing and touched no queue item. This is the forked-session failure that the workspace rules describe for stopped lanes, here while the lane was running; reflection run 2 had no child process at 13:50. Reported in SUMMARY.md for the orchestrator.

## Checker warnings on body.md (style-check --kind pr-body)

- WARN S6 long_sentence on the `Models used:` line: kept, it is one sentence in the form D2.1 item 5 requires.
- v7: 527 visible words, 0 failures. The four INFO prompts concern two references ("It" and "That leftover") and the DispVM as subject of "being created" and "is killed". The referents are qubesctl and the DispVM in the preceding sentences. The two passives keep the focus on the DispVM.
