# RESUBMIT-V3-core-admin-2-PR-1041: posted

- time: 2026-12-16T09:11:31Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-2-PR-1041.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1041
- body sha256: 7d650d06b9f8c4613c87c9964d26521f631517843a7eb4163ed03e320991239b

set the body

Already done:
- PATCHed body
- logged with log_action.sh: set the body

style-check output:

    WARN testing-visible: move testing and verification details out of bare visible text into a bold <details><summary><strong>Testing and verification</strong></summary> spoiler above the raw trace folds (D2.6): 'I reproduced it on Qubes OS 4.4.1 (development). Right after a running'
    WARN testing-visible: move testing and verification details out of bare visible text into a bold <details><summary><strong>Testing and verification</strong></summary> spoiler above the raw trace folds (D2.6): 'I installed `qubes-core-dom0` built from `main` with and without this '
    INFO title: 43 characters before the tag
    INFO words: 283 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "was switched" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is meant" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "isn't affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "is still refused" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
