# RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408: posted

- time: 2026-12-16T06:22:13Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11408
- result: https://github.com/QubesOS/qubes-issues/issues/11408
- title: Initial setup ignores unticking "Automatically accept USB keyboard" [sec:mid]
- body sha256: 00a9a085e92d0b4731bf887dbd24aa2da41b51a69a16f52cef72860eb062f318

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11408

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 67 characters before the tag
    INFO words: 356 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker who controls sys-usb, for example through a malicious U..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 39: "wasn't tested" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
