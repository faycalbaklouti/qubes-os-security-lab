# RESUBMIT-V3-ISSUES-qi-10

Rework of our open issues QubesOS/qubes-issues#11377, #11380, #11381, #11384 and #11388 to the 15/16 Dec standard, as their author. skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (writer card /srv/lanes/WRITER-CARD.md) 2026-12-16 03:50 UTC; no context compaction happened in this lane.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [#11377](https://github.com/QubesOS/qubes-issues/issues/11377) | written; new title "A qube loses qrexec after a call with a long service argument [bug:low]"; points to qubes-core-qrexec#261; carries PROOF_URL for proof-for-publish/QubesOS__qubes-issues__11377-steps/ | round 1 plan blocking (answered), round 2 body clean, title reader rejected (D3.3), round 3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377.json |
| [#11380](https://github.com/QubesOS/qubes-issues/issues/11380) | written; new title "Qubes Video Companion streams video for an unsupported webcam port [bug:low]"; points to qubes-video-companion#48 | same pattern; round 3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380.json |
| [#11381](https://github.com/QubesOS/qubes-issues/issues/11381) | written; new title "qvm-device webcam list fails on a malformed entry [bug:low]"; points to qubes-video-companion#49 | same pattern; round 3 clean (critic Gemini 4 Neon, council fallback) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381.json |
| [#11384](https://github.com/QubesOS/qubes-issues/issues/11384) | written; new title "Devices widget shows an empty row for device names with & [bug:low]"; one checked full-screen screenshot; points to qubes-desktop-linux-manager#366 | same pattern; round 3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384.json |
| [#11388](https://github.com/QubesOS/qubes-issues/issues/11388) | written; new title "Copying from a Wayland qube can corrupt the text or close its windows [bug:low]"; points to qubes-gui-agent-wayland#1 | same pattern; round 3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-<N>/round-{1,2,3}/ (SUMMARY.md and RESPONSES.md each). In round 2 the title readers blocked on "what does the change do / who is affected", which an issue title must not state (D3.3, "Never the fix"); the point is rejected with that reason in each round-2 RESPONSES.md, and round 3 judged the final body alone. Every restoration after a cut is quoted in that round's RESPONSES.md.

## Proof to publish

- /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-10/proof-for-publish/QubesOS__qubes-issues__11377-steps/ (steps of #11377 run as written on 14 Dec on a Qubes OS 4.3.2 test system; copied from the held RESUBMIT-ISSUES-qi-4 proof folder, old "Models used" line removed). Every file passed `git check-ignore`. Its README permalink replaces PROOF_URL in #11377's body.
- The other four bodies link proof pages already published in the tracker.

## Style checker (no FAIL anywhere)

- #11377: 0 warnings.
- #11380: WARN lead (names `dev-video0`): the port is what the user types in the call, so it stays. WARN W11 in step 1: the qube name, package and device path are what the reader has to create and type.
- #11381: WARN lead (names `qvm-device webcam list`): it is the command the user runs and the symptom itself.
- #11384: WARN lead (names `&`): the character is the trigger, not code.
- #11388: WARN W12 twice ("the app's window ... the app's text"): the round-3 cut chose this wording, the possessives are on a plain noun, and no program or file name takes one.

## Checks done

- No duplicates: these are edits of our own open issues. The only other issue-edit items for them, RESUBMIT-ISSUES-qi-4-qubes-issues-11377 and -11380, are held and never posted (orchestrator, 16 Dec 00:01 UTC); these items supersede them. RESUBMIT-CODE-desktop-linux-manager-366 is the PR revision, not an issue edit.
- None of the five issues has a comment (snapshot 2026-12-16T03:03Z): no quoted sentence, no dispute. No mentions added.
- Kinds: all stay [bug:low]; no SEC-KIND-XFAM verdict exists for them, and the shown effects are DoS or same-qube effects (reasons in each item's notes). No tag change proposed.
- Fresh live runs were not possible today (aws3 and aws4 lab dom0s unreachable; e2e1 labs about 145 MB free and locked), so the bodies use the published runs of 12, 14 and 15 Dec; every number in each body is on the page it links, and qube names in quoted lines are replaced by roles or `<qube>`.
- Two of my own fact-sheet claims were corrected before the council saw the text: "for any device name with & or <" (#11384, a lone "<" was not tested) and "no R4.3 package ships the Wayland compositor" (#11388, only some repositories checked).

## Models (this lane)

| step | model |
|---|---|
| fact sheets, plans, checks, restorations, queue items | Claude Opus 5.5 (this session; 85 assistant messages, all anthropic/claude-opus-5-5) |
| issue texts | Claude Opus 5.5 via prose_writer.py (WRITER-OUT model=claude-opus-5-5, five runs) |
| plan critiques (round 1) | GPT 6.3 Astra |
| cut and reader rounds | GPT 6.3 Astra (rounds 2 and 3); Gemini 4 Neon through ai-gateway for #11381 round 3 (council.py fallback) |
| earlier steps | from RESUBMIT-ATTRIB/attribution.json, in each item's models field |

## Pre-judge hold answered (16 Dec, 06:20 UTC)

| item | hold | answer |
|---|---|---|
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388 | proof page af08329 has no "Models used for each step of QubesOS/qubes-issues#11388" section; models_step.py should write it and repoint the link | No text, title or council change (the judge says none is needed). The item's models record already has the five step keys, and its proof field and the body's only proof link name the same folder (QubesOS__qubes-gui-agent-wayland__1), so models_step.py can match and repoint it. models_step.py never ran for this item, and its automatic pass now skips it because verdicts/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388.json exists. Orchestrator action needed (it publishes to the tracker, which this lane can't do): run `models_step.py RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388` with the id as argument, then re-judge with a fresh live read. Written into the item's notes; item file updated 06:20 UTC. |

Model for this step: claude-opus-5-5 (hold triage and the item's notes).



## Pre-judge holds answered (16 Dec, 07:30 UTC)

| item | hold | answer |
|---|---|---|
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388 | proof page had no per-step model list | Already answered: the item and body now point at tracker commit 135db2a, whose README has the "Models used for each step of QubesOS/qubes-issues#11388" table. verdicts/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388.json says `post` (07:28:52Z). No change made. |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377 | proof README and run came from lane RESUBMIT-ISSUES-qi-4 (no transcript) | Steps re-run exactly as written in this session on bare-metal Qubes OS 4.3.2 (KSM off, stock qrexec 4.3.15), 16 Dec 07:22Z. The README, scripts and logs were written here and replace proof-for-publish/QubesOS__qubes-issues__11377-steps/ (the old folder is in archive-holdfix/). Same result as on 14 Dec. The body edit is evidence-only: two fold lines from the new run, one unsupported sentence removed, proof link set to PROOF_URL. Item updated in place. council.py refused round 4 (round cap); the orchestrator can grant it. Details in ISSUE-qubes-issues-11377/DECISION.md. |

Proof to publish (replaces the earlier entry): /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-10/proof-for-publish/QubesOS__qubes-issues__11377-steps/ (README.md, steps.txt, checks.txt, run.sh, runsteps.sh, cleanup.sh, run.log, checks.log; `git check-ignore` passed for every file, and no lab host names or IPs appear).

Style check: #11377 body, 0 failures and 0 warnings. Proof README, 0 failures and 0 warnings.

Lab: perf2bm (bare metal). The test qubes caller and target and the test policy were removed afterwards (`CLEAN`, no daemons left).

Models for this step: Claude Opus 5.5 (this session, anthropic/claude-opus-5-5) did the re-run, the proof README, the body edit, DECISION.md and the item update. prose_writer.py made a draft (claude-opus-5-5), which is not used.


## Pre-judge holds answered (16 Dec, 10:01 UTC)

| item | hold | answer |
|---|---|---|
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381 | the proof page's text row says Gemini 4 Neon made round-3 cuts, which were reverted | Fixed as the orchestrator decided at 09:42Z. `models.text` now says the text is Claude Opus 5.5's with GPT 6.3 Astra's round-2 cuts, and that both of Gemini 4 Neon's round-3 cuts were reverted. I checked this with a diff: the final body.md differs from body.round3-input.md only in the proof permalink. Gemini 4 Neon stays in the review key as the round-3 critic and reader. The body, the title and the council record are unchanged, so no new council round was run. The item is updated in place (10:01:21Z, newer than the 08:19Z hold). Orchestrator action: run models_step.py for this id to rewrite the proof page's model table and repoint the link. |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388 | proof page had no per-step model list | Already answered at 07:30Z. The verdict says `post` (07:28:52Z). No change. |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377 | proof README and run came from a lane with no transcript | Already answered at 07:30Z (re-run and README rewritten in this lane). The orchestrator accepted the evidence-only edits at 09:20Z, and the verdict says `post` (09:48:27Z). No change. |

Models for this step: Claude Opus 5.5 (this session, anthropic/claude-opus-5-5) checked the hold against the council files and corrected the item's record.
