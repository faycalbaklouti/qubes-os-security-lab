# RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388: posted

- time: 2026-12-16T08:09:45Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11388
- result: https://github.com/QubesOS/qubes-issues/issues/11388
- title: Copying from a Wayland qube can corrupt the text or close its windows [bug:low]
- body sha256: cdedd77ddae0275d5ba652d30ec66c7113a0d1b4a89ed1bdb252ff58bf8b5e6a

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11388

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 69 characters before the tag
    INFO words: 349 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W12 possessive: [high] line 13: "In dom0, focus the app's window and press Ctrl+Shift+C. Use `cmp` t..." -> keep one; turn the rest into `of` phrases or compounds
    WARN W12 possessive: [high] line 20: "The dom0 clipboard matches the app's text exactly, and the app's wi..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 24: "isn't updated" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
