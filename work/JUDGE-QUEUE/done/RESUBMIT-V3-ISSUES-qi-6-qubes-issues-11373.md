# RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373: posted

- time: 2026-12-16T07:23:05Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11373
- result: https://github.com/QubesOS/qubes-issues/issues/11373
- title: Unanswered time requests to the clock qube leave processes running in dom0 [bug:mid]
- body sha256: 43f04eec710f0d2ea99599cba58da42a5b1f47b777a8db8ac1d34418b9d5bd28

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11373

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 74 characters before the tag
    INFO words: 348 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 34: "To clean up, run `qvm-kill clock caller`, set `clockvm` back to the..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 1 warnings
