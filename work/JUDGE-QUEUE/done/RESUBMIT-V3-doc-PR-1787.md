# RESUBMIT-V3-doc-PR-1787: posted

- time: 2026-12-16T07:28:12Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-doc-PR-1787.json
- PR: https://github.com/QubesOS/qubes-doc/pull/1787
- body sha256: b1aa4d9f4682c00c9af390ad6ef244b437553083d858c37f5cee2a1a99833577

set the body

Already done:
- PATCHed body
- logged with log_action.sh: set the body

style-check output:

    INFO title: 43 characters before the tag
    INFO words: 137 visible words; QubesOS/qubes-doc non-empty merged PRs: median 14, p75 28, p90 54; reference 60 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "are affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 3: "Example 3's `+445` rule now handles port 445 even below example 1's..." -> keep one; turn the rest into `of` phrases or compounds
    result: 0 failures, 1 warnings
