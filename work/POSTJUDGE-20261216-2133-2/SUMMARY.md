# POSTJUDGE-20261216-2133-2

skills loaded: qubes-description-quality, qubes-code-quality (C8, repos/qubes-vmm-xen.md listed), qubes-maintainer-review and qubes-submission-council rules from the brief, 2026-12-16T21:39:47Z

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-vmm-xen-pr | hold | The literal STUBDOM_PR_URL placeholder is still in the body (twice) and the companion PR isn't open. The final body bytes aren't the prose council's clean cut (run-2 traces and sentence edits came after it). The plan council ended blocking and the patch council ran past round 3 under new ids, with no orchestrator decision. The proof page's model line leaves out the Opus 5.5 span. Fix: writer lane RESUBMIT-V3-core-admin-1029 (open the companion PR first, fill in its URL, run a cut-only round on the final bytes, fix the model line), plus an orchestrator decision on the council rounds. | pr-body: 0 FAIL, 1 WARN (S6 long sentence: the disclosure sentence, a fixed form); commit-msg: 0 FAIL, 0 WARN; shape: 0 FAIL, 0 WARN (tree 6f801749) |

The code itself checks out: head 6c740959, tree 6f801749, base 9b0525df = upstream main, our author identity, no trailer, diff sha bf7e0e18 equal to what the shape round said 'ship' on. Grounds pass; priority sec:mid agreed.

## Steps and models (from transcripts)

| step | model | source |
|---|---|---|
| finding | users (QubesOS/qubes-issues#6829) | issue |
| design, libxl patch, test scripts, proof README, body draft, run-2 trace substitution into body.md | Claude Fable 5.1 (1355 anthropic + 5 ai-gateway-anthropic assistant messages) | aws2 /srv/lanes/RESUBMIT-V3-core-admin-1029/out.jsonl |
| queue placement, check-ignore, and 6 single turns earlier | Claude Opus 5.5 (75 assistant messages) | same transcript (lines 99733-102858 and scattered) |
| plan, patch, shape critique; prose cut | GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-core-admin-1029-{plan,xen,xen-v2,xen-v3,vmm-xen-body} |
| this judgement | Claude Opus 5.5 (27+ assistant messages, all anthropic/claude-opus-5-5) | /srv/lanes/POSTJUDGE-20261216-2133-2/out.jsonl |

lanes4 not resolvable from aws2; this lane's transcript is on aws2, so nothing was missing.
No mail items. No council.py round was re-run.
Check outputs: checks/style-pr-body.txt, checks/style-commit-msg.txt, checks/style-shape.txt.
