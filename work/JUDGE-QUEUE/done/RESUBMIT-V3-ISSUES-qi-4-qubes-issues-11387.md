# RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387: posted

- time: 2026-12-16T06:21:53Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11387
- result: https://github.com/QubesOS/qubes-issues/issues/11387
- title: Gentoo overlay checks any tag on the commit instead of the requested tag [sec:low]
- body sha256: 4e2be6ea405deca97f4fba10e060749453ec50240a317b18e87e722d3e67ba08

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11387

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 72 characters before the tag
    INFO words: 260 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker controlling the Git server supplying Qubes sources for ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 44: "are affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
