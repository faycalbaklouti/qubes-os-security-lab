# RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11397: posted

- time: 2026-12-16T08:10:05Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11397.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11397
- result: https://github.com/QubesOS/qubes-issues/issues/11397
- title: qvm-convert-pdf --password fails because qubes-pdf-converter doesn't depend on qpdf [bug:low]
- body sha256: 88901899b93b15bce1a64e9d3249655c48d5b7c15e0be23e00cab711e9830f19

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11397

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 83 characters before the tag
    WARN lead: the first sentence names code: '`qvm-convert-pdf --password` fails on password-protected PDFs in qubes'
    INFO words: 212 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 5: "isn't installed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 12: "is created" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 15: "is written" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 21: "The client runs `qpdf --encrypt` to restore the password (https://g..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
