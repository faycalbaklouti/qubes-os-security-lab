# RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320: posted

- time: 2026-12-16T06:22:35Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11320
- result: https://github.com/QubesOS/qubes-issues/issues/11320
- title: Net qubes forward unsolicited uplink packets to non-vif interfaces [bug:mid]
- body sha256: c914326a2e163f748525e185443ef6c742c7bbfd93bdca804e1dbde8ecf1ddfb

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11320

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 66 characters before the tag
    INFO words: 324 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "are filtered" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
