# RESUBMIT-V3-ISSUES-qi-3: summary (hold fixes, 16 Dec)

The pre-judges held all five items on 16 Dec. Each item file was updated in place at 05:02 UTC, later than its hold. Four holds are fully answered. On #11406 the title still needs an orchestrator decision, because a fourth council round needs a grant this lane may not give itself.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| QubesOS/qubes-issues#11372 | written; body and title unchanged; RESPONSES.md added to rounds 1 and 2 | rounds 1 and 2 clean; style 0 FAIL, 0 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372.json |
| QubesOS/qubes-issues#11392 | written; caveat from PR #102 restored (`maintainers.asc` comes from the same clone, so the printed key still has to be checked out of band); new title | round 1 clean, round 2 (plan) clean, round 3 (exact title and body) clean; style 0 FAIL, 0 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392.json |
| QubesOS/qubes-issues#11404 | written; title unchanged (no cut in round 2); three small body cuts taken | rounds 1 and 2 clean, round 2 on the exact title and body; style 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404.json |
| QubesOS/qubes-issues#11406 | body written and unchanged; RESPONSES.md added to rounds 1-3, recording the lead rewrite; **title needs an orchestrator decision** | round 1 incomplete, rounds 2 and 3 clean; round 4 refused by the round cap; style 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406.json |
| QubesOS/qubes-issues#11407 | written; body and title unchanged; RESPONSES.md added to round 1 | round 1 clean; style 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-<number>/round-N/ (SUMMARY.md and RESPONSES.md in every round). Bodies, titles, facts and style output: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-3/ISSUE-qubes-issues-<number>/.

## Decision left to the orchestrator

- #11406 title: council.py refuses round 4 without `COUNCIL/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406/GRANT-ROUND-4` (council-round-4.out shows COUNCIL-ROUND-CAP). Option (a): grant round 4, and this lane runs one prose round on title.txt with the unchanged body. Option (b): apply the body only and keep the live title, which still has the `installer:` prefix that D3.3 rules out. I recommend (a).

## What changed in the texts

- #11392: Expected behavior now says only what the fix does. Additional information carries the caveat from PR #102. The title became `qvm-create-windows-qube/install.sh installs code from an unsigned commit into dom0 after "Good signature" [sec:mid]` (cut taken in round 3). I rejected two cuts because they removed security grounds: that even a user who checks the output sees a good signature, and the run on bare-metal Qubes OS 4.3.2 through the README's install path.
- #11404: three round-2 cuts taken (the UpdateVM sentences and "Then bind-mount"). I rejected five cuts because each dropped or changed a fact, or added a second possessive (W12).

## Style-check WARNs (one sentence each)

- 11404 W11, line 14: the step names the package and URL a maintainer has to paste, so the identifiers stay.
- 11406 W11, line 41: the sentence names the two boot options that still work, which is the behaviour change itself.
- 11407 lead: the first sentence names the `qvm-block attach` command, because that attach is the precondition of the security grounds.

## Model record

| step | model |
|---|---|
| finding, verification, review (earlier steps) | from RESUBMIT-ATTRIB/attribution.json, as in each item's `models`. For 11392, verification is now named per the orchestrator's decision: GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, judged the live bare-metal proof as security) and Claude Opus 5.5 (SEC-KIND-XFAM, [sec:mid]) |
| issue text (prose_writer.py, clean context) | Claude Opus 5.5 |
| cut-only edits, reader tests, plan critique (11392 round 2) | GPT 6.3 Astra; 11406 round 1: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon failed with no text |
| hold-fix plan, caveat restoration, answers to cuts, RESPONSES.md, queue items (this session) | Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; no refusal fallback seen) |

No lab VMs, builds or jobs were started, so nothing needs removing. Nothing was posted.
