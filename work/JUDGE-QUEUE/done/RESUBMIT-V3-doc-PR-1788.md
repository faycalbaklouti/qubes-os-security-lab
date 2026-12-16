# RESUBMIT-V3-doc-PR-1788: posted

- time: 2026-12-16T07:28:24Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-doc-PR-1788.json
- PR: https://github.com/QubesOS/qubes-doc/pull/1788
- body sha256: 3af687cab14aaabf764ee3e8df2da1eb1671e087be49ddcf903d2e8d41455aa0

set the body

Already done:
- PATCHed body
- logged with log_action.sh: set the body

style-check output:

    INFO title: 49 characters before the tag
    INFO words: 185 visible words; QubesOS/qubes-doc non-empty merged PRs: median 14, p75 28, p90 54; reference 60 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "An attacker who can modify a Qubes 4 backup in storage or transit" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "are "encrypted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 1: "is affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 1: "'s rarely used" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
