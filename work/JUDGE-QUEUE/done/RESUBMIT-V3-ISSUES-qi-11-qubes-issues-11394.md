# RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11394: posted

- time: 2026-12-16T06:21:31Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11394.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11394
- result: https://github.com/QubesOS/qubes-issues/issues/11394
- title: PDF converter fails on a PDF whose title contains "Pages:" [bug:low]
- body sha256: b466b4cf916d96bb086fdf9e813d38b259b88404897aa0a64067c0f316779fa8

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11394

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 58 characters before the tag
    INFO words: 177 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "be converted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 20: "is created" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 30: "Matching only the line that starts with `" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 30: "A plain PDF, a three-page PDF and a password-protected PDF with `" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
