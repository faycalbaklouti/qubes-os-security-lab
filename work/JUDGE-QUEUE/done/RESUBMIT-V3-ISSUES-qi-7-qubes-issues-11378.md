# RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378: posted

- time: 2026-12-16T07:23:37Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11378
- result: https://github.com/QubesOS/qubes-issues/issues/11378
- title: qrexec refuses calls after a qube registers an argument for a service name containing '+' [bug:mid]
- body sha256: fdc32c74e8e8bc4f6177382b6a84093b39c32da10997c5d31200542860211857

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11378

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 89 characters before the tag
    WARN lead: the first sentence names code: 'If a qube registers an argument for a service name containing `+`, the'
    INFO words: 393 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "If a qube registers an argument for a service name containing `+`, ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 22: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO W3 light_verb: [low] line 36: "has the steps" -> use the verb the noun names (step)
    result: 0 failures, 1 warnings
