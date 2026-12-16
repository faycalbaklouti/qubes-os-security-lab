# RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412: posted

- time: 2026-12-16T06:22:24Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11412
- result: https://github.com/QubesOS/qubes-issues/issues/11412
- title: Untrusted backup qube named disp-mgmt-<target> gets root in <target> [sec:mid]
- body sha256: ec1d7ef9d66feb2666c63018603fa3fa22a4881617fa534c5c0cf7498137e0db

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11412

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 68 characters before the tag
    INFO words: 317 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 36: "is managed" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
