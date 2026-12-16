# RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330: posted

- time: 2026-12-16T10:02:52Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11330
- result: https://github.com/QubesOS/qubes-issues/issues/11330
- title: qubes-guid aborts if a -p cardinal list is long or has an empty element [bug:low]
- body sha256: 98e593a3aa8a3463bef4909dead694547f31054682755247124cb37e869e312b

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11330

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 71 characters before the tag
    WARN lead: the first sentence names code: 'qubes-guid aborts before showing any qube window when a `-p NAME=c:...'
    INFO words: 228 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 26: "It" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 1 warnings
