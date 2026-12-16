# POSTJUDGE-20261216-0606-1

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, every assistant message of this session). Checked at 2026-12-16T06:22:27Z.
GitHub snapshot: 05:11:57Z; live anonymous reads at about 06:2xZ (quota went from 26 to 2, so no further reads).
Style-check outputs: style-check/<id>.txt in this dir.

| Item | Decision | Reason | Style-check |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-1-onion-grater-15 | hold | depends on the #16 revision: live PR #16 still has head aecec285 and the old title, and RESUBMIT-V3-Whonix-onion-grater-PR-16 is held (title_file). Post #16 first, then re-judge this text unchanged. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-1-quBSD-13 | post | all checks pass; the earlier model-record hold is fixed at e6bda; the bug is still at lines 771/773 on main 19a380f; #14 is open | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1 | hold | the body describes and links the revised PR #2 (r3 proof), but live #2 is still ddc2c72, the replaced first version; post the #2 revision first (lane RESUBMIT-V3-Gizooyx-qubes-os-helper), then re-judge | 0 FAIL, 7 WARN |
| RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1 | hold | round 3 blocking; ROUND 4 granted 05:13Z but COUNCIL/.../round-4 does not exist; lane RESUBMIT-V3-ISSUES-other-2 must run it | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238 | hold | round 3 (plan) blocking; ROUND 4 granted 05:13Z but not run; title never had a prose round; lane RESUBMIT-V3-ISSUES-other-2 | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239 | post | all checks pass; PLAN.md and plan round 2 answered, prose round 3 on title and body clean, e6bda README lists models; #244 open at 60482a73 | 0 FAIL, 3 WARN |

## WARNs

- qubes-os-helper-1 (held): four W11 identifier-density warnings (lines 7, 7, 19, 26) come from file and function names the reproduction needs. W12 (possessive "destination's existing .bashrc") and S6 (semicolon, line 26) are small. S6 long sentence is the disclosure sentence. None blocks; the item is held for ordering, not style.
- mirage-firewall-239: W11 line 3 needs the setup names (`netvm` empty, `--ipv4-gw`) to identify the OpenBSD-like topology palainp's README uses. W11 line 9 quotes the rule syntax users must type. W12 line 5 ("the firewall's lookup") is the clearest wording for the point-3 mechanism. All are accepted.

## Notes

- mirage-239: the body's sha256 fad87cf4... differs from the item's planned_body_sha256 3f450f89... only by the proof-URL repoint 538c83c -> e6bda (diff against round-3 cut-body.md checked), which RESPONSES.md allows.
- quBSD-13: the held PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13 retitle is superseded by this post (same title), so the orchestrator should close it without a PATCH.
- last_other_activity_seen is empty for #13 and #239: nobody but us has commented, reviewed or made inline comments there.
- No mail items in this batch. No council rounds were re-run, and nothing was edited, claimed or moved.

## Steps and models (from transcripts)

| Step | Model |
|---|---|
| writer lanes RESUBMIT-V3-ISSUES-other-1 and -2 (FACTS, plan, edits, queue items) | Claude Opus 5.5 only (aws2 out.jsonl and attempt-*/out.jsonl; other-2 attempt-1 also on the ai-gateway-anthropic route, same model) |
| prose text | Claude Opus 5.5 (quBSD-13, 239, 238, dispvm-fetch-1); Claude Fable 5.1 (qubes-os-helper-1, MODEL.txt) |
| prose and plan council (cut and reader) | GPT 6.3 Astra; Gemini 4 Neon for 238 round 1 and the title of qubes-os-helper-1 round 1 (0 cuts there) |
| finding verification | per the proof pages: quBSD-13 Claude Opus 5.5 live (first write-up Gemini 4 Neon); 239 Claude Fable 5.2 plus Gemini 4 Carbon, live #244 test Claude Opus 5.5 |
| this judgement, the code-line check at 19a380f, the live reads, the verdicts | Claude Opus 5.5 |
