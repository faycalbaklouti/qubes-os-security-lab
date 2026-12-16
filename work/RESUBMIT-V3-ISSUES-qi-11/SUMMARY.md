# RESUBMIT-V3-ISSUES-qi-11: summary

All five issues were rewritten to the 15/16 Dec standard and queued as in-place edits. None was skipped: no maintainer disputes any of the findings, and none of the five issues has a comment, so no quoted sentence had to be kept. No mention was added.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| QubesOS/qubes-issues#11389 | written; new title (render failure, without the code-first wording); new proof folder with the 14 Dec run of the steps | plan blocked (2, answered); prose round 2 blocked by reader point 3 (body fixed, title points rejected under D3.3); round 3 clean; 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389.json |
| QubesOS/qubes-issues#11390 | written; new title without the component prefix; new pasteable steps, run as written on 16 Dec (new proof folder) | plan blocked (2, answered); round 2 body clean, title points rejected under D3.3; round 3 clean; 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390.json |
| QubesOS/qubes-issues#11393 | written; title stays | plan blocked (2, answered); round 2 clean; 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11393.json |
| QubesOS/qubes-issues#11394 | written; title stays; PR offer removed | plan blocked (2, answered; critic Gemini 4 Neon because GPT 6.3 Astra failed); round 2 clean; 0 FAIL, 0 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11394.json |
| QubesOS/qubes-issues#11395 | written; new title without the "Qube Settings:" prefix form; unsupported unit-test claim dropped | plan blocked (2, answered); round 2 blocked by reader point 3 (body fixed, title points rejected under D3.3); round 3 clean; 0 FAIL, 0 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-<number>/round-N (each with RESPONSES.md). Facts, plans, bodies, titles and style-check output: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-11/ISSUE-qubes-issues-<number>/.

## Proof folders to publish

- /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-11/proof-for-publish/QubesOS__qubes-issues__11389-steps/ (README.md, run.log): the 14 Dec run of the #11389 steps in a Qubes OS 4.3.2 test install. The run was made by RESUBMIT-ISSUES-qi-5, which never queued it. It is the PROOF_URL of #11389.
- /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-11/proof-for-publish/QubesOS__qubes-issues__11390-steps/ (README.md, run.log, steps.sh): this lane's 16 Dec run of the #11390 steps against stock update-rpmbuildinfo 12fc331 on aws2 (outside Qubes OS, throwaway GnuPG key, deleted afterwards). It is the PROOF_URL of #11390.
- `git check-ignore` reports none of these files as ignored. Both READMEs pass style-check (--kind issue on the tracker repo: 0 FAIL, 0 WARN).

## Style-check WARNs (one sentence each)

- 11389 lead: the first sentence names the `qubes` group and the `!!` field, which are the precondition a maintainer needs to reproduce it; it names no file, function or variable.
- 11390 lead: the first sentence names the `.buildinfo` file and its `Checksums-Sha256:` field, which is where a maintainer looks; it names no function or variable.
- 11393 W11 (Expected line): the line names the two places a user checks, /tmp and ~/QubesUntrustedPDFs, and the exact success line of the tool.

## Decisions a judge should know

- In round 1 every critic asked for a per-step model list on the proof pages. I rejected that point: the brief says the pipeline writes that table from the item's models field before the pre-judge.
- In round 2, the title readers marked "what the change does" (and, for #11390, "who is affected") as not stated. I rejected those points under D3.3: an issue title is the symptom, never the fix, and the Brief summary says who is affected. So round 3 ran on the bodies only, and the titles are the round-2 cut texts.
- #11389: round 3 cut the PR's new result for an empty field (`!` instead of the hash of `123456`). I restored it, because the round-2 reader asked for it and it is a behaviour change.
- #11389, #11390 and #11395: after round 2 I restored code-free first sentences (round 2 RESPONSES.md).
- Kind and priority: all five stay `[bug:low]`, which matches SEC-KIND-SWEEP-20261214. I propose no tag change.

## Model record

| step | model |
|---|---|
| finding (earlier) | unknown for all five (RESUBMIT-ATTRIB/attribution.json) |
| verification (earlier) | Claude Opus 5.5 for 11389, 11390, 11393 and 11394; unknown for 11395; the 14 Dec re-run of the 11389 steps by Claude Fable 5.2 (that proof README) |
| verification (this lane) | Claude Opus 5.5 re-ran the 11390 steps on 16 Dec |
| review (earlier) | unknown for all five (attribution.json) |
| kind judgement | SEC-KIND-SWEEP-20261214 (lane configured for Claude Opus 5.5 and GPT 6.3 Astra), which kept bug:low |
| fact sheets, plans, restorations, RESPONSES, proof READMEs, queue items (this lane) | Claude Opus 5.5 (PI_MODEL claude-opus-5-5; no refusal fallback was seen in this session) |
| issue text (prose_writer.py, clean context) | Claude Opus 5.5 for all five (writer.log: model=claude-opus-5-5) |
| plan critique, round 1 | GPT 6.3 Astra for 11389, 11390, 11393 and 11395; Gemini 4 Neon for 11394, after GPT 6.3 Astra failed |
| cut-only edits and reader, rounds 2 and 3 | GPT 6.3 Astra |

No lab VMs or remote jobs were started. The only test ran on aws2 in a scratch folder, and that folder was removed afterwards.

## Resume, 16 Dec 10:2xZ: second edit of #11389 (RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2)

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| QubesOS/qubes-issues#11389 | written: one-sentence deletion ("It also gives `!` instead of the hash of `123456` for an empty field, and explains why."), because the queued #101 revision now only adds the quoting; body only, title unchanged | r2 round 1 (--kind issue): clean, reader 0 points; 4 wording cuts rejected because only this change was asked (ISSUE-qubes-issues-11389-r2/RESPONSES.md) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2.json |

Style-check WARN: the lead names the sys-gui-vnc pillar, the `qubes` group and the `!!` field, which are the precondition a maintainer needs to reproduce it. The sentence is the same as in the judged text.

Models for this step: Claude Opus 5.5 made the deletion, the RESPONSES and the item (PI_MODEL claude-opus-5-5, and no refusal fallback was seen). GPT 6.3 Astra did the council cut and the reader. No VMs or remote jobs were started.

