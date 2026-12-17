# POSTJUDGE-20261217-0306-1

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from PI_MODEL/PI_PROVIDER of this session; no refusal fallback answered). Checked 2026-12-17T03:14:38Z. Host aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). skills loaded: qubes-description-quality 2026-12-17T03:08Z (no code is submitted, so the code skill's repository guide doesn't apply).

All four are new public issues with no code. An Opus 5.5 judge held each one at 03:00Z only because the Title line sat in the body. Since then the orchestrator has pointed `planned` at body-only files (03:05Z). I checked each item from scratch and found nothing else wrong.

| Item | Target | Decision | Reason | style-check (--kind issue) |
|---|---|---|---|---|
| EXP-U43-ver-qubes-mcp-lead-clone-issue | alex-schose/qubes-mcp | post | Council round 11 clean. Body = round input minus Title line, with TRACKER_SHA filled. Grounds first. XFAM-confirmed sec:low, matching PRIORITY-qubes-mcp. Proof page identical to the reviewed one. No duplicate. | 0 FAIL, 1 WARN S6 |
| EXP-U43-ver-qubes-mcp-menu-items-issue | alex-schose/qubes-mcp | post | Council round 9 clean, same byte match. XFAM-confirmed sec:low. qubes-desktop-linux-common#84 still open, as the text says. | 0 FAIL, 1 WARN S6 |
| EXP-U43-ver-qubes-mcp-policy-oracles-issue | alex-schose/qubes-mcp | post | Council round 12 clean, same byte match. XFAM-confirmed sec:low. The "4 of 13 tests" claim is on the proof page. | 0 FAIL, 1 WARN S6 |
| EXP-U52-ver-qubes-salt-config-grpcproxy-bypass | slchris/qubes-salt-config | post | Council round 14 clean, same byte match. The title tag was moved to [sec:low] at 03:08Z, as the binding PRIORITY-qubes-salt-config verdict says, and I agree with low. The salt-config head moved to b01a62c, but only lock/pin files changed. | 0 FAIL, 1 WARN S6 |

WARN answers. S6 on each body is the one-line `Models used:` disclosure, which is a list of models. It is the older disclosure form, accepted because each text was first written on 14 Dec. No other WARN came up. Full output: style-check-all.txt in this dir.

Note for the orchestrator: the salt-config item's `kind_priority` field still says `sec:mid`. Only its title is posted, and the title carries [sec:low], so the field doesn't affect posting. Align it if other tools read it.

## Checks common to all four
- Duplicates. As of 03:13Z, an anonymous search for author:faycalbaklouti finds 0 items in both repositories. qubes-mcp has one item ever (the owner's closed PR #1). salt-config has only owner and bot PRs. Nothing for either in submissions.md or in the queue's done, held or claimed dirs. Issues are enabled and the repositories aren't archived.
- Council. Every round ran past 3, and the orchestrator settled that in COMMUNITY-SEC-DRAFT/ORCHESTRATOR-DECISIONS.md (01:12Z release, 03:05Z title move). Last rounds: RESULT clean, every point answered in RESPONSES.md, PLAN.md present.
- Proof. Tracker commit 0140b61 is on origin/main. Each linked page and its index are byte-identical to the last round's proof-page.md and proof-index.md. No placeholder is left in any body.

## Steps and models, from the transcripts (assistant messages on aws2; lanes4 doesn't resolve, but every lane here has its transcript on aws2)
| Step | Lane | Model(s) |
|---|---|---|
| qubes-mcp finding | EXP-U43 | Gemini 4 Neon (most messages), Claude Fable 5.2 |
| qubes-mcp verification, live runs | EXP-U43-ver | Gemini 4 Neon only |
| qubes-mcp cross-family confirmation | EXP-U43-XFAM | Claude Opus 5.5 only |
| qubes-mcp priority (lead-clone) | PRIORITY-qubes-mcp | Claude Opus 5.5 (its VERDICT.md says so) |
| salt-config finding | EXP-U52 | Gemini 4 Neon only |
| salt-config verification, live runs | EXP-U52-ver | Gemini 4 Neon, Claude Fable 5.2 |
| salt-config cross-family confirmation | EXP-U52-XFAM | Claude Opus 5.5 only |
| salt-config priority | PRIORITY-qubes-salt-config | Claude Opus 5.5 |
| issue texts and proof pages | COMMUNITY-SEC-DRAFT | Claude Fable 5.2 and Claude Opus 5.5 only (out.jsonl and attempts 1-9) |
| council critiques | COUNCIL/<id>/round-N | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, Claude Fable 5.2 (Fable 5.1 in salt-config round 10) |
| this judgement | POSTJUDGE-20261217-0306-1 | Claude Opus 5.5 |

No mail items were in this batch. I wrote nothing under claimed/, held/ or done/, and I re-ran no council round.
