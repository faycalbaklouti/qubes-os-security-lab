# RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377: posted

- time: 2026-12-16T10:02:42Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11377
- result: https://github.com/QubesOS/qubes-issues/issues/11377
- title: A qube loses qrexec after a call with a long service argument [bug:low]
- body sha256: 8682cf64ebce41c4f12766d2815ed958c2de01c31174af7216d8feff5c2ee7a2

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11377

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 61 characters before the tag
    INFO words: 327 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 40: "The long call is refused, caller's qrexec-daemon exits" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 40: "is refused" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
