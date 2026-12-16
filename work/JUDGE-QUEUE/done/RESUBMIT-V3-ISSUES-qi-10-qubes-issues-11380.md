# RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380: posted

- time: 2026-12-16T09:04:55Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11380
- result: https://github.com/QubesOS/qubes-issues/issues/11380
- title: Qubes Video Companion streams video for an unsupported webcam port [bug:low]
- body sha256: 42a803e62062d22311b64f9c622513981fa8869894ca2d001091ec92e3ae7a71

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11380

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 66 characters before the tag
    WARN lead: the first sentence names code: 'Qubes Video Companion supports only one webcam port, `dev-video0`.'
    INFO words: 260 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "isn't affected" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 11: "In `webcam-qube`, install `qubes-video-companion` and provide a web..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
