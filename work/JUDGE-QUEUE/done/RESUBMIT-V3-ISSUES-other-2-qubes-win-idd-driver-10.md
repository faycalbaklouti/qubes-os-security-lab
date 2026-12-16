# RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10: posted

- time: 2026-12-16T10:54:32Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10.json
- kind: issue-edit
- target: https://github.com/arkenoi/qubes-win-idd-driver/issues/10
- result: https://github.com/arkenoi/qubes-win-idd-driver/issues/10
- title: Testbed policy lets win-idd-mgmt open a shell in another qube and capture dom0 windows [sec:low]
- body sha256: fff9d8b8bfd71d77995689806e6bc245177b17a12270f50145bb699b11271691

set the body and title of https://github.com/arkenoi/qubes-win-idd-driver/issues/10

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 86 characters before the tag
    INFO words: 278 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 15: "are refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 18: "is installed" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 20: "It" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 0 warnings
