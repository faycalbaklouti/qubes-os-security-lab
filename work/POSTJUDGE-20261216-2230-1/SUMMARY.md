# POSTJUDGE-20261216-2230-1

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, all 55+ assistant messages of session 01a280fa on aws2). No refusal fallback answered. No council round re-run, no subagents, nothing posted or edited.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-vmm-xen-pr (new-pr, QubesOS/qubes-vmm-xen, "Add and remove the stubdomain's vif on NIC hotplug [sec:mid]") | post | The body is the clean prose round-2 cut (cfe6b60e) with only PROOF_URL and STUBDOM_PR_URL (x2, now QubesOS/qubes-vmm-xen-stubdom-linux#78, open since 22:30:28Z) filled, as decision 22:20Z (i) requires. Bundle head 6c740959 has the shape-reviewed tree 6f801749 on current upstream main 9b0525df. It answers marmarek's request on QubesOS/qubes-core-admin#1029. | pr-body 0 FAIL, 2 WARN; commit-msg 0/0; shape 0/0 |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-vmm-xen-pr.json` (body_sha256 74d517e1..., head 6c740959, tree 6f801749, grounds_check pass, priority sec:mid agrees). Style-check outputs: `checks/sc-*.txt` in this dir.

## WARN answers

- W12 possessive (line 3, "the stubdomain's vif, which carries the emulated NIC's traffic"): the cut round wrote this sentence, and the cut text ships byte for byte. It reads fine, so it's not worth another round.
- S6 long sentence (the disclosure): the rule fixes this form, and it has to name every model.

## Notes for the orchestrator (not blocking)

- The commit is unsigned. The item leaves signing to the executor, which mustn't change the tree (6f801749). If signing changes the commit id, the executor should check the tree instead of head_commit.
- The proof page's per-step tables (models_step.py output) show internal paths (`/srv/qubes-lab/runs/completion-20261212/COUNCIL/...`) in the "text review" rows. They are already public at tracker 1dd6aa83. That's a follow-up for the pipeline, not for this item.
- The patch is numbered 0631 because 0630 is taken by our open QubesOS/qubes-vmm-xen#224. A maintainer merging one of the two may renumber.

## Steps and models (from the transcripts on aws2)

| step | model |
|---|---|
| finding | users (QubesOS/qubes-issues#6829, labelled security by maintainers) |
| design, patch, test scripts, reading the runs, first PR text, proof page | Claude Fable 5.1 (attempt-1/out.jsonl: 1355 anthropic + 5 ai-gateway-anthropic messages) |
| queue placement after the Fable 5.1 routes returned 404, hold fixes to the text and the proof model line | Claude Opus 5.5 (attempt-1: 75 messages; hold-fix out.jsonl: 310 messages) |
| plan, patch, shape and cut-only prose critique | GPT 6.3 Astra (actual model in every council SUMMARY) |
| this judgement | Claude Opus 5.5 |

lanes4 doesn't resolve, but this lane's transcripts are all on aws2, so nothing depends on it.
