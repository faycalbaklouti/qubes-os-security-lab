# RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405: posted

- time: 2026-12-16T08:10:25Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11405
- result: https://github.com/QubesOS/qubes-issues/issues/11405
- title: Copying a folder from a Windows qube follows directory links inside it [bug:low]
- body sha256: b0de566ef29032fd23b6d3b11be26c3142e3e7a470a8bb6380c078d7837ae795

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11405

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 70 characters before the tag
    INFO words: 508 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: ""Copy to other qube" in a Windows qube" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 44: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 44: "was never ported" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
