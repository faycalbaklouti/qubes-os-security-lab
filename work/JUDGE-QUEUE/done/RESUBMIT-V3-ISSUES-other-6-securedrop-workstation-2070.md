# RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070: posted

- time: 2026-12-16T09:38:44Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070.json
- kind: issue-edit
- target: https://github.com/freedomofpress/securedrop-workstation/issues/2070
- result: https://github.com/freedomofpress/securedrop-workstation/issues/2070
- title: Public key export to USB fails if the folder path has a space [bug:low]
- body sha256: 48918bb00866544020c7ba8eeeb5b9103197eef6b627b23c027c0ab7408a37ab

set the body and title of https://github.com/freedomofpress/securedrop-workstation/issues/2070

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 61 characters before the tag
    WARN lead: the first sentence names code: '`securedrop-submission-key export --target usb` rejects USB folders wi'
    INFO words: 252 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 23: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 23: "is written" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
