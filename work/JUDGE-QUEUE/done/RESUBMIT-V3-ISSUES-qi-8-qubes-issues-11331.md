# RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331: posted

- time: 2026-12-16T08:11:06Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11331
- result: https://github.com/QubesOS/qubes-issues/issues/11331
- title: qrexec-daemon logs the wrong ident when no pending call matches [bug:low]
- body sha256: 825f0163a315a23cb35aa22a76dd73cace785921c5828b3da01e68db27f78d08

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11331

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 63 characters before the tag
    INFO words: 206 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 40: "Only a UBSan harness using R4.3's qrexec" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 40: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 40: "be reached" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
