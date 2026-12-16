# POSTJUDGE-20261216-0441-3

skills loaded: qubes-description-quality, qubes-submission-council (SKILL.md read), JUDGE-QUEUE README processing section 2026-12-16T04:53:00Z
Judge model: anthropic/claude-opus-5-5 for every step of this lane (PI_MODEL; no fallback).

All six items are `issue-edit` rewrites of our own `[bug:low]` issues. Every one is held for the same reason: the proof page its body links has no "Models used for each step of <target>" section, so the 15 Dec rule (one disclosure sentence in the body, plus the per-step model list on the proof page) isn't met. The pipeline step that adds it (`/srv/qubes-lab/tracker/ops/tools/models_step.py`) never ran for these items. No tracker commit has a `<!-- models: <target> -->` block for any of the six targets, and no item note carries the pipeline's sentence. Every other check passed. After `models_step.py <id>` runs (pass the ids explicitly: its auto-selection skips items under prejudge/), the body links are repointed, and the items need one new pre-judge.

| item | target | decision | reason | style-check (exact bytes, --kind issue) |
|---|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10 | Whonix/qubes-whonix#10 | hold | proof page has no per-step model list for this issue (models_step.py not run); all other checks pass | 0 FAIL; 6 WARN: lead names code (an issue about a boot script has to name it); 4x W11 identifier density in lines that must carry exact paths and commands; S6 semicolon is inside a shell command in a fold |
| RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070 | freedomofpress/securedrop-workstation#2070 | hold | proof page has no per-step model list for this issue (models_step.py not run); all other checks pass | 0 FAIL; 1 WARN: lead names the command, which is the thing the reader types |
| RESUBMIT-V3-ISSUES-other-6-whonix-firewall-21 | Whonix/whonix-firewall#21 | hold | proof page has no per-step model list for this issue (models_step.py not run); all other checks pass | 0 FAIL; 2 WARN: lead flagged though sentence 1 names no code beyond `user`; one S6 semicolon inside the Testing fold (acceptable, not visible prose) |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380 | QubesOS/qubes-issues#11380 | hold | proof page has no per-step model list for this issue (models_step.py not run); all other checks pass | 0 FAIL; 2 WARN: lead names the port id the issue is about; W11 in a reproduction step that must name the qube and package |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381 | QubesOS/qubes-issues#11381 | hold | proof page has no per-step model list for this issue (models_step.py not run); all other checks pass | 0 FAIL; 1 WARN: lead names QubesDB, the project term for where the entry lives |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384 | QubesOS/qubes-issues#11384 | hold | proof page has no per-step model list for this issue (models_step.py not run); all other checks pass | 0 FAIL; 1 WARN: lead names `&`, the character that triggers the bug |

Verdicts: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/<id>.json (written via temp file + rename). Style-check outputs: /srv/qubes-lab/runs/completion-20261212/POSTJUDGE-20261216-0441-3/style-check/<id>.txt.

## What passed, in short

- Council: other-6 items have a round-1 plan plus a round-2 prose round, `RESULT: clean`; qi-10 items have three rounds, round 3 `RESULT: clean`. Bodies match the last round's files byte for byte, except the documented differences: two double spaces reduced to one (#2070), both Gemini round-3 cuts restored (#11381, so the final equals Opus's round-3 input), and one restored fact (#11384, the usb.ids name). Titles match the round-2 cut titles; #10 keeps its live title.
- Authorship from transcripts: both writer lanes (`/srv/lanes/RESUBMIT-V3-ISSUES-other-6/out.jsonl`, `/srv/lanes/RESUBMIT-V3-ISSUES-qi-10/out.jsonl`, here on aws2) are 390/390 and 505/505 assistant messages on anthropic/claude-opus-5-5. Drafts: Claude Fable 5.1 (other-6 writer.log) and Claude Opus 5.5 (qi-10 prose_writer.log). Cut-only council edits came from GPT 6.3 Astra. No Gemini words are in any submitted file.
- Live final read (anonymous API, about 04:57Z): all six are open and authored by faycalbaklouti, with no comments except legoktm's 11 Dec PR request on #2070 (answered by our open #2071). Each fix PR (qubes-whonix#11, securedrop-workstation#2071, whonix-firewall#22, qubes-video-companion#48 and #49, qubes-desktop-linux-manager#366) is open with the same `[bug:low]` tag.
- Priority (second judgement, Claude Opus 5.5): `bug:low` agrees on all six (reasons in each verdict's `checks.8a_priority`). SEC-KIND-XFAM keeps qubes-whonix#10 at bug:low, and the sweep keeps video-companion#48 a bug.
- Claims: every number and result the bodies state is in the linked proof folder at its commit (README, logs, t48.log, t49.log, run2.log, live.log). No placeholders.

## Notes for the orchestrator

- #11381: before running models_step.py, correct the item's `models.text`/`review`: Gemini 4 Neon only critiqued in round 3, and neither of its cuts is in the final body.
- #2070 and #11384: the proof pages carry an older one-line `Models used:` for the fix PR, not for this issue text. models_step.py adds a separate per-target section, which is what's needed.
- `R3-securedrop-workstation-2070-pr-link` has both `held/` and `claimed/` entries (a stale claim; not touched by this lane).
- The executor copy at `/srv/qubes-lab/runs/completion-20261212/OPS-POST-APPLY/post_apply.py` (14 Dec) still requires a body line starting `Models used:` for non-comment kinds. The tracker copy `ops/tools/post_apply.py` (16 Dec 04:04) appears not to. Make sure the executor runs the newer one, or these new-form bodies will be refused even after a post verdict.

## Steps and models (this lane)

| step | model |
|---|---|
| reading items, council records, transcripts, proofs, live API | Claude Opus 5.5 |
| style-check runs | Claude Opus 5.5 (tool run) |
| priority and kind judgement | Claude Opus 5.5 |
| verdicts, SUMMARY.md | Claude Opus 5.5 |

Steps behind the items (from transcripts, writer logs and council SUMMARY files): text drafts by Claude Fable 5.1 (other-6) and Claude Opus 5.5 (qi-10); lane fixes and responses by Claude Opus 5.5; plan critiques and cuts by GPT 6.3 Astra; #11381 round-3 critique by Gemini 4 Neon (no words kept); verification on record by Claude Opus 5.5; findings by Gemini 4 Carbon (#21, #11380, #11381) or unknown (#10, #2070, #11384).
