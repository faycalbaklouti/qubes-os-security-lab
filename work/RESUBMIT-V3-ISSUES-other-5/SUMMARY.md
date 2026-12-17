# RESUBMIT-V3-ISSUES-other-5: summary

Rework of five of our open issues to the 15-16 Dec standard. All five have a council-clean text in an issue-edit queue item. Nothing was posted, and no lab VM or other job was started.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49) | written: now covers only the Multiboot ELF overwrite (both cases), with steps, a cause permalink, the per-branch diffs, the grub-devel RFC link and one fold with the decisive QEMU lines. The v16-only slrt.c item is dropped (fixed on tb-dev in d1abbef; its logs stay on the tracker proof page). New title: "GRUB overwrites memory when loading a malformed Multiboot ELF [bug:low]" | round 1 (plan) blocking, answered; round 2 (prose) clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-5-grub-49.json |
| [TrenchBoot/landing-zone#78](https://github.com/TrenchBoot/landing-zone/issues/78) | written: consequence first, cause line, one-character fix, labelled results of an unpublished harness (no harness source was kept anywhere). The unsupported "superseded" claim and the 20-line build log are dropped. New title: "Landing zone hashes stack bytes instead of Multiboot2 information for PCR 18 [bug:low]" | round 1 blocking, answered; round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-5-landing-zone-78.json |
| [Whonix/Whonix-Installer#4](https://github.com/Whonix/Whonix-Installer/issues/4) | written: a short report pointing to our open PR #5. The dated correction paragraph and the long group-listing fold are dropped. Title unchanged | round 1 blocking, answered; round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-5-Whonix-Installer-4.json |
| [Whonix/anon-gw-anonymizer-config#10](https://github.com/Whonix/anon-gw-anonymizer-config/issues/10) | written: the missing apparmor-profiles key, its effect on local clients (marked as read from the code and untested), the limits (Workstations and Qubes-Whonix unaffected) and PR #11. New title: "Default onion-grater profile lacks apparmor-profiles, so it can't match local clients [bug:low]" (the old one claimed cross-VM isolation, which nothing shows) | round 1 blocking, answered; round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-5-anon-gw-anonymizer-config-10.json |
| [Whonix/kloak#59](https://github.com/Whonix/kloak/issues/59) | written: the extra environment line, AppArmor scope per case, steps, before/after and regression, PR #60. The LD_PRELOAD attacker framing is dropped (bug:low). New title: "kloak writes extra environment entries when Wayland paths contain newlines [bug:low]" | round 1 blocking, answered; round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-5-kloak-59.json |

No tag changes are proposed: all five stay `[bug:low]`. None of the issues has comments, so no quoted sentence had to be kept. Duplicate check: the snapshot, docs/submissions.md and the queue have no other edit of these five issues. PRs #5, #11 and #60 are ours, linked from the issues and not touched here.

## Files

- Per issue, in ISSUE-<repo>-<number>/: FACTS.md, PLAN.md (with the decision after round 1), ex1-3.md (writer examples), writer.log, body.md, title.txt (when the title changes), style-check.txt and queue-item.json.
- Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-5-<repo>-<number>/round-1 and round-2, each with SUMMARY.md and RESPONSES.md. Each final body and title is byte-identical to its round-2 cut file (checked with sha256).

## Style check of the final texts (--kind issue)

- grub#49: 0 FAIL, 1 WARN. S11: the Environment line has two version parentheticals ("(GRUB 2.13)", "(GRUB 2.12)"), which the round-2 cut put back. I kept it: it is a two-item version list that reads clearly, and changing it would need a third round.
- landing-zone#78, Whonix-Installer#4, anon-gw-anonymizer-config#10, kloak#59: 0 FAIL, 0 WARN.
- Before round 2 I fixed in the drafts one FAIL (the checker read the release number <public-ip> as an IP address, so the installer text names the release without the number) and the high-rated WARNs (S6, S11, W11, W6). I shortened the disclosure sentences to clear S6.

## Facts checked against the source (16 Dec)

- All five target branches are unchanged since the test runs: TrenchBoot/grub tb-dev 7abf7b64 and grub-sl-2.12-v16 3be2ffd7, landing-zone master 60bba229, kloak bf7ab356, anon-gw-anonymizer-config d498a4a6, Whonix-Installer 44fea807 (git ls-remote).
- Permalinks checked line by line. My fact sheets had two off-by-one line numbers (landing-zone L486, kloak L348-L349), which I fixed in the bodies to L485 and L347-L348.
- The grub-devel RFC is archived publicly at lists.gnu.org (grub-devel 2026-12 msg00015).
- Corrections to the old texts: landing-zone isn't archived, and no page says it is superseded. The kloak AppArmor check covered only an LD_PRELOAD library, so the new text says so. The installer run 1 had both stand-ins in Downloads, so the fold labels it that way. "Install VirtualBox first" was dropped as a workaround because nothing shows it avoids the cmd.exe path.

## Model record

| step | grub#49 | landing-zone#78 | Whonix-Installer#4 | anon-gw-anonymizer-config#10 | kloak#59 |
|---|---|---|---|---|---|
| finding | unknown | unknown | Gemini 4 Carbon | unknown | unknown |
| verification (earlier) | Gemini 4 Carbon, Gemini 4 Neon, Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | unknown (PR #11 proof by Gemini 4 Carbon) | Claude Opus 5.5, Gemini 4 Carbon; advisory reviewers Claude Fable 5.2, Gemini 4 Carbon |
| review (earlier) | Claude Opus 5.5 (JQ10) | none recorded | none recorded | none recorded | none recorded |
| kind judgement | Claude Opus 5.5 (GRUB-KIND-REJUDGE) | unknown | Claude Opus 5.5 (SEC-KIND-XFAM, stays bug:low) | unknown | unknown |
| this lane: fact sheet, plan, evidence edits, responses | Claude Opus 5.5 | same | same | same | same |
| this lane: text | Claude Fable 5.1 (prose_writer.py, clean context; writer.log says model=claude-fable-5-1) | same | same | same | same |
| this lane: council, rounds 1-2 | GPT 6.3 Astra | same | same | same | same |

The earlier steps come from RESUBMIT-ATTRIB/attribution.json, as updated by DEEP-ATTRIB. This lane ran on Claude Opus 5.5 (lane.conf; Fable was unavailable at the start, family.note). No refusal fallback answered any step.

## Notes for the orchestrator

- The grub#49 body links two tracker proof folders (issue-49 and issue-49-qemu), and the kloak#59 body links two (Whonix__kloak__60 and Whonix__kloak__issue-59). When the pipeline adds the model table, it should move all of a body's proof links to the same commit.
- The previous run of this lane ended with "EMFILE: too many open files" in omo before it wrote any file, so this run started from scratch.

## Holds of 16 Dec answered (06:23 UTC, Claude Opus 5.5)

The pre-judges held Whonix-Installer#4, grub#49, kloak#59 and landing-zone#78 for one reason: the proof pages had no per-step model list. That list is written by the pipeline (models_step.py) from each item's `models` record, so this lane changed only the records and notes, in place (item files now newer than the verdicts). No body or title changed, so no new council round was run: each final text is still the round-2 cut.

| issue | what changed in the item | open point for the orchestrator |
|---|---|---|
| Whonix-Installer#4 | `models` rewritten in plain words (models_step.py publishes it verbatim, so no lane IDs or tool names); text step names GPT 6.3 Astra's cuts; kind judgement now names the cross-family check (Claude Opus 5.5, stays [bug:low]) instead of unknown | none: one proof link, the one in `proof` |
| grub#49 | same rewrite; a `patch` key added because the body says the AI wrote the two diffs (session not recorded) | models_step.py repoints only the folder in `proof` (issue-49-qemu). The second link, proofs/TrenchBoot__grub__issue-49/README.md, needs pointing at the same commit after the run (URL commit only, no text change) |
| kloak#59 | same rewrite | same: the second link, proofs/Whonix__kloak__issue-59/README.md, needs pointing at the commit models_step.py makes for Whonix__kloak__60 |
| landing-zone#78 | same rewrite | none: one proof link, the one in `proof` |

anon-gw-anonymizer-config#10 stays held by the orchestrator (superseded by the withdrawal of PR #11); it isn't touched.

Model record for this pass: reading the holds, attribution.json, SEC-KIND-XFAM and the council records, and rewriting the four records, by Claude Opus 5.5 (this session); no refusal fallback answered.
