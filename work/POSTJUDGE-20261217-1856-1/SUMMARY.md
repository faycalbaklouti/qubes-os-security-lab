# POSTJUDGE-20261217-1856-1: summary

skills used: the checks of the brief and of JUDGE-QUEUE/README.md step 3 (qubes-code-quality C8 and C3.1, qubes-description-quality D0-D6 via style-check, qubes-submission-council record check) 2026-12-17T19:00Z
Judge host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Judge model: anthropic/claude-opus-5-5 (all 35+ assistant messages of this session's out.jsonl).

| Item | Decision | Reason | Style check |
|---|---|---|---|
| OPENQA-VERSION-CHECK-20261217-pr (new-pr, QubesOS/openqa-tests-qubesos, "Add a job checking component versions across qubes [feat:mid]") | post | marmarek asked for it on 17 Dec at 14:27Z. The council is complete: round 4 shape review on tree 9cdb003 is clean under GRANT-ROUND-4 and ORCHESTRATOR-DECISIONS.md, and the prose round is clean. The body is the cut text with only the proof permalink filled in, the bundle head and tree match, and every claim is on the published proof page (tracker 0fef38f). The earlier hold (16:00:18Z, round 4 missing) is settled. | pr-body 0 FAIL, 1 WARN W12; commit-msg 0/0; shape 0/0, tree 9cdb0035012e1b9f26af5af7583493e7f7fed0df |

WARN W12 (two possessives, "the parent's sut_packages.txt ... the reporting script's component mapping"): it reads naturally, and the council's cut wrote it. Rewording would change the approved text, so it stays.
Shape size line: the checker counts the Perl .pm diff as 0 code lines. The real change is +66 lines in a new module, +3 in main.pm and +1 in README. That's the requested feature itself, and the PR's first paragraph gives the reason (C3.1).

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/OPENQA-VERSION-CHECK-20261217-pr.json (written via a temp file and mv; the earlier hold verdict is kept by the launcher as .prev-20261217T185226Z).

## Steps and models (from transcripts and council records)

| Step | Model |
|---|---|
| investigation, code, commit message, tests, PR text, proof page (writer lane OPENQA-VERSION-CHECK-20261217) | Claude Opus 5.5 (aws2 out.jsonl, attempt-1, attempt-2: only anthropic/claude-opus-5-5) |
| plan, patch and shape reviews, rounds 1-4 | GPT 6.3 Astra (actual gpt-6.3-astra per council SUMMARY.md) |
| prose cuts and reader test | GPT 6.3 Astra (configured critic) |
| priority second judgement | Gemini 4 Neon (per ORCHESTRATOR-DECISIONS.md 18:16Z) |
| this judgement | Claude Opus 5.5 |

Not checked: Matrix messages after 14:27Z (the inbox isn't reachable from this host). No GitHub thread exists yet for a new PR.
