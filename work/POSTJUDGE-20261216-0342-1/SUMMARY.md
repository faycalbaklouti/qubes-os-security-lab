# POSTJUDGE-20261216-0342-1: summary

Six issue-edit items of our own issues, judged independently. One is approved for posting and five are held. I wrote none of these texts and changed none of them. Verdicts: `JUDGE-QUEUE/verdicts/<id>.json`.

skills loaded: qubes-submission-council, qubes-description-quality (plus the AGENTS.md rules in context) 2026-12-16T03:47Z

| item | decision | reason | style-check (`--kind issue`) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1 (Nio692001/qubes-bsd-guests#1) | post | Body = round-2 council text plus the two recorded restores and the models_step permalink. Grounds first, every quoted line in the logs at bd23e72, live issue unchanged with no comments. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-1-onion-grater-15 (Whonix/onion-grater#15) | hold | The narrowed body matches the #16 revision, which isn't posted yet (live #16 still has the regex/merger head and title, and its revision item has no verdict). Re-judge together with RESUBMIT-V3-Whonix-onion-grater-PR-16. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-1-quBSD-13 (BawdyAnarchist/quBSD#13) | hold | The proof page's per-step model list (6a2a079) names only Claude Opus 5.5, though GPT 6.3 Astra's council cuts are in the final text. Lane other-1 adds it to the models record and models_step.py regenerates the page. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1 (Gizooyx/qubes-os-helper#1) | hold | `PROOF_URL` placeholder still in the body, and the edit must follow the PR #2 revision, whose verdict is hold (code from an unreadable lanes4 lane). | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1 (arkenoi/qubes-dispvm-fetch#1) | hold | No PLAN.md in lane other-2. The proof page at 538c83c0 has no per-step model list. | 0 FAIL, 1 WARN |
| RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238 (mirage/qubes-mirage-firewall#238) | hold | No PLAN.md in lane other-2. The proof page 243.md at 538c83c0 has no per-step model list. | 0 FAIL, 1 WARN |

## WARNs, one sentence each

- dispvm-fetch#1, `lead`: the first sentence names `qubes-dispvm-fetch --sha256`, which is the command the user runs and the subject of the report, so it's acceptable.
- mirage#238, W11 line 20: the cause sentence has to name `matches_proto` and the two rule fields a maintainer looks up, so it's acceptable.

## How the post decision was checked

- Bytes: body sha256 `9f94c234...` equals the item's `body_sha256`. The diff against `COUNCIL/.../round-2/cut-body.md` is exactly the two restores in round-2 RESPONSES.md and the proof permalink 3aedc61 -> bd23e72. The tracker diff between those commits only adds the models table.
- Live target: the anonymous API quota was 0 (resets 04:38Z), so the final read used the github.com issue page at 03:59Z. It showed OPEN, updatedAt 2026-12-15T22:27:58Z (the same as the 03:03Z snapshot), no comments and no cross-references. `git ls-remote` shows main and tag `openbsd-drop2` still at 7824c4d, with no drop 3. `post_apply.py` re-reads the issue and checks `old_title_sha256`, `old_body_sha256` and activity itself before it patches.
- Priority: `[sec:mid]` agrees. A published resolver overflow is reachable from the net qube, but only "can attempt to exploit" is claimed and both drops are tester releases (this lowers it from high). The update check is off, so testers are never told about the patches.
- Note for the orchestrator: the repository's SECURITY.md asks for private reports. The issue has been public since 15 Dec (private reporting was off and the user chose public), and this edit adds no new disclosure.

## Models for each step (from the transcripts)

| item | finding | verification | text (writer, clean context) | council critic | lane edits |
|---|---|---|---|---|---|
| bsd-guests#1 | drop 1 Claude Fable 5.2, drop 2 Gemini 4 Neon | drop 1 Gemini 4 Neon, drop 2 Claude Opus 5.5 | Claude Opus 5.5 (writer sessions: 4, 4 and 5 messages, all claude-opus-5-5) | GPT 6.3 Astra, 2 rounds | Claude Opus 5.5 (lane out.jsonl: 264/264 claude-opus-5-5) |
| onion-grater#15 | Gemini 4 Carbon | Claude lanes (live Qubes-Whonix run) | Claude Opus 5.5 | GPT 6.3 Astra, 2 rounds | Claude Opus 5.5 |
| quBSD#13 | unknown (first write-up in a Gemini 4 Neon session) | Claude Opus 5.5 | Claude Opus 5.5 | GPT 6.3 Astra, 2 rounds | Claude Opus 5.5 |
| qubes-os-helper#1 | unknown | Claude Opus 5.5 | Claude Opus 5.5 | GPT 6.3 Astra, 2 rounds | Claude Opus 5.5 |
| dispvm-fetch#1 | unknown (first write-up in a Gemini 4 Neon session) | Claude Opus 5.5 | Claude Opus 5.5 (3/3 messages) | GPT 6.3 Astra, 1 round | Claude Opus 5.5 (lane out.jsonl 208/208; attempt-1 45 anthropic + 9 ai-gateway-anthropic, all Opus 5.5) |
| mirage#238 | unknown | Claude Fable 5.2 and Gemini 4 Carbon; bare metal Claude Opus 5.5 | Claude Opus 5.5 (3/3 messages) | Gemini 4 Neon (round 1, DELETE-only cuts), GPT 6.3 Astra (round 2) | Claude Opus 5.5 |

This judge: Claude Opus 5.5 throughout, first on `anthropic/claude-opus-5-5`, then on `ai-gateway-anthropic/claude-opus-5-5` after a provider retry while the verdicts were being written. No Gemini or other non-Claude model answered in this session. lanes4 was not resolvable, but no item depends on a lanes4 transcript except through the held qubes-os-helper #2 revision.

Not done: council.py was not run (no missing round that this judge could fill; a missing PLAN.md belongs to the writer lane). Nothing was posted, claimed or moved.
