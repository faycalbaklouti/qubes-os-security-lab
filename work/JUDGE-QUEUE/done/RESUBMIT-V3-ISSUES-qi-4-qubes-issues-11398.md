# RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398: posted

- time: 2026-12-16T06:22:03Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11398
- result: https://github.com/QubesOS/qubes-issues/issues/11398
- title: A Split GPG client can make the backend trust any key in its keyring for all clients [sec:low]
- body sha256: 2b6153abe9e5c66ff7ee23c3462d0c83f10cceeb60aa5d9e2d4c31659b270934

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11398

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 84 characters before the tag
    INFO words: 349 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 44: "is left" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
