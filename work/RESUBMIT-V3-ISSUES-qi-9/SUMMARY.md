# RESUBMIT-V3-ISSUES-qi-9: five qubes-issues bodies brought to the 15/16 Dec standard

Four of the five issues have a new body in the judge queue. #11365 passed the fourth round the orchestrator granted. #11362 has no text, because the writer model declined it four times (the last at 06:21Z on 16 Dec). This lane didn't post, edit or comment on anything, and no titles change.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11355](https://github.com/QubesOS/qubes-issues/issues/11355) `[bug:low]` | Written; title unchanged. A short pointer to the open fix QubesOS/qubes-notification-proxy#24. The steps are the two `gdbus` calls of the 16 Dec bare-metal run, and the fold holds its stock lines. The old nested-lab fold, which also covered an unrelated PipeWire check, is gone. | Plan round 1 (GPT 6.3 Astra, 1 blocking point, answered) and prose round 2 clean (GPT 6.3 Astra) | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11355.json` |
| [QubesOS/qubes-issues#11356](https://github.com/QubesOS/qubes-issues/issues/11356) `[bug:low]` | Written; title unchanged (a change tried in round 2 was dropped). Points to the open fix QubesOS/qubes-gui-daemon#196. The screenshots stay on the proof page; the fold holds the stderr of the shipped daemon. | Plan round 1 (GPT 6.3 Astra, 2 blocking, answered), round 2 blocking on the title only (dropped), round 3 prose clean (GPT 6.3 Astra). One lane fix after round 3: the lead sentence was split so it names no code (D6 row 3), recorded in round-3/RESPONSES.md | `RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356.json` |
| [QubesOS/qubes-issues#11362](https://github.com/QubesOS/qubes-issues/issues/11362) `[bug:low]` | **Skipped: the writer declined.** prose_writer.py (Claude Opus 5.5, the writer the gate picked) refused three times, and a fourth time on 16 Dec 06:21:55Z after the resume (the gate again picked Claude Opus 5.5, not Fable 5.1: `/srv/lanes/.fable.state` said `anthropic/claude-opus-5-5` at 06:21:31Z) under its provider's cyber-safeguard filter. Gemini may not write submitted prose, so the live body stays. PLAN.md, the plan round and FACTS.md (with the decided title "A standard user in a Windows qube can make qrexec-client-vm run its local command as SYSTEM [bug:low]") are ready for a writer that accepts it. See `ISSUE-qubes-issues-11362/SKIPPED.md`. | Plan round 1 only (GPT 6.3 Astra, 3 blocking, answered) | none |
| [QubesOS/qubes-issues#11365](https://github.com/QubesOS/qubes-issues/issues/11365) `[bug:low]` | Written; title unchanged. Held after round 3 (see `ISSUE-qubes-issues-11365/HELD-round3.md`), then queued after the granted round 4 under `--kind issue`. Its cut removed the sentence on what QubesOS/qubes-core-admin#1011 does, since the PR carries that. Changes after round 4 were spacing only. The body follows marmarek's comments and quotes his 12:50 UTC sentence word for word. The fold summary says that test-firewall stands in for sys-firewall. No sentence of the live body is quoted in the thread. | Plan round 1 (Gemini 4 Neon; GPT 6.3 Astra empty), round 2 blocking on the title only (dropped), round 3 blocking (Gemini 4 Neon reader), round 4 clean (Gemini 4 Neon cut and reader, 0 open points) | `RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365.json` |
| [QubesOS/qubes-issues#11374](https://github.com/QubesOS/qubes-issues/issues/11374) `[bug:low]` | Written; title unchanged. The body drops the deny-rule bypass claim, which was never run (SEC-KIND-XFAM: stays bug), says R4.3 isn't affected (release4.3 lacks the code), and uses the live run with main packages instead of unit tests only. This supersedes the held RESUBMIT-ISSUES-qi-4 item. | Plan round 1 (GPT 6.3 Astra, 2 blocking, answered) and prose round 2 clean (GPT 6.3 Astra); after it, the plain-language lead the cut had removed was restored | `RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374.json` |

## Style check (per queued body, `--kind issue`)
All four have 0 FAIL. Each has two WARNs on the last line (S6 long sentence, S6 semicolon). That line is the one-sentence disclosure, which the standard requires as a single sentence, so it stays. #11365 has two more WARNs (S6 long sentence, W11 identifiers) on its Expected line. The template keeps Expected to one line, and its clause linking marmarek's comment is the source D3.6 requires, so it stays one sentence. Every other WARN was fixed: the lead WARNs on #11356 and #11374 and the possessive WARN on #11356.

## Notes for the orchestrator
- The open PR QubesOS/qubes-core-admin#1017 still claims a deny-rule bypass in its body that was never run. Its tag and its issue say bug.
- The published proof README of QubesOS/qubes-core-admin#1011 shows lab qube names and AWS/KSM host details (Gemini 4 Neon, #11365 plan round). This lane can't edit the tracker.
- No kind changes are proposed. All five keep `[bug:low]`.
- Proof links point at tracker commit aaf9a9ed (origin/main on 16 Dec 03:3x UTC). The pipeline adds the per-step model table to each proof page.

## Models used, per step (from this session's transcript and the council records)
| Step | Model |
|---|---|
| Earlier finding, verification, review and text | from RESUBMIT-ATTRIB/attribution.json, copied into each queue item's `models` field (finding: unknown for all five) |
| Fact sheets, plans, round responses, lane edits | Claude Opus 5.5 (both sessions of this lane, every assistant message, the 16 Dec 06:19Z resume included) |
| Body drafts | Claude Opus 5.5 through prose_writer.py in a clean context (MODEL: claude-opus-5-5); for #11362 it declined all four times |
| Plan critiques (round 1) | GPT 6.3 Astra (#11355, #11356, #11362, #11374); Gemini 4 Neon (#11365, after GPT 6.3 Astra returned nothing) |
| Prose cuts and readers | GPT 6.3 Astra (rounds 2 and 3 of #11355, #11356, #11374, round 2 of #11365); Gemini 4 Neon (rounds 3 and 4 of #11365) |
| Kind judgement | #11362 and #11374: SEC-KIND-XFAM (sweep GPT 6.3 Astra and Gemini 4 Neon, check Claude Opus 5.5); others kept their original tag (original judge unknown) |

Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-<number>/round-N/` (SUMMARY.md, critiques, RESPONSES.md).
## Resume, 16 Dec 2026 09:38Z: #11362 writer run 5 failed
prose_writer.py ran once more with the gate on Claude Fable 5.1. Fable 5.1 returned `400 Operation not allowed` three times. The fallback, Claude Opus 5.5, wrote only a preamble line, then got a 404 and a cyber-safeguard decline (09:40:01Z). Nothing was queued, and the issue stays as first posted. Details: `ISSUE-qubes-issues-11362/STOPPED.md`.

## Resume, 16 Dec 2026 10:0xZ: #11374 moves to [sec:low]
This follows the priority verdict R/PRIORITY-qubes-core-admin-1017/VERDICT.md (line 1 `tag: [sec:low]`). The issue and its fix PR QubesOS/qubes-core-admin#1017 share one tag, so one more issue edit is queued.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11374](https://github.com/QubesOS/qubes-issues/issues/11374) `[bug:low]` -> `[sec:low]` | Written. The title tag becomes [sec:low], and the council cut "suffixes". The Brief summary opens with the four grounds: an attacker in a qube the policy allows to call the method controls the argument; dom0's qrexec policy for the Admin API is the boundary; the precondition is rare (a hand-written per-feature deny list with a wildcard allow, main/R4.4 only); it was shown on an R4.3.2 dom0 with a main build, on both methods. Facts changed two posted lines: the "Limitation" line is gone, because the 14 Dec policy test ran both methods, and the Fix line no longer quotes the old error text. One line links the policy-test proof page. Everything else is as posted. Facts: `ISSUE-qubes-issues-11374/FACTS-sec.md`; text: `ISSUE-qubes-issues-11374/sec/`. | Issue round 1 clean (GPT 6.3 Astra, cut and reader); two restorations and one possessive fix recorded in round-1/RESPONSES.md | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec.json` |

Style check (`--kind issue`, title as queued): 0 FAIL, 4 WARN. The two S6 WARNs are on the one-sentence disclosure, which the standard requires as a single sentence. W11 line 7 names the deny-rule arguments (`+NAME`, `+NAME+deferred`, `*`, `+NAME+x`); the boundary ground can't be stated without them. W11 line 11 lists the tested arguments, which are the "what was shown" ground word for word from the proof page. The draft first FAILed security-grounds (attacker and what was shown missing). The restorations fixed it: "An attacker in a qube ..." and "This was tested on an R4.3.2 dom0 with a main build."

Checked claim: "No shipped policy has one" holds. The only shipped per-feature CheckWithTemplate rules are allow rules (qubes-mgmt-salt-dom0-virtual-machines e0836d5, qvm/sys-audio.sls lines 58-59), and this bug doesn't widen them.

Models for this step: body by prose_writer.py on Claude Opus 5.5 (the writer gate named Opus 5.5; Fable 5.1 wasn't offered at 10:0xZ). Cuts and reader by GPT 6.3 Astra. Facts, restorations, RESPONSES and the queue item by Claude Opus 5.5 (this session, PI_MODEL=claude-opus-5-5). Kind judgement by the priority judge, Claude Opus 5.5 (PRIORITY-qubes-core-admin-1017), which is not a second-family check, as its verdict says.

