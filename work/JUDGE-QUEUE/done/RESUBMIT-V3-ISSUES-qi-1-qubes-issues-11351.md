# RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351: posted

- time: 2026-12-16T09:04:43Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11351
- result: https://github.com/QubesOS/qubes-issues/issues/11351
- title: A qube can cover its own window's title bar and coloured frame [sec:high]
- body sha256: 27f1693a6529a443b558d5cbe5e6afbd4cbb663389cfbf6641e65c8a1acbafd3

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11351

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 62 characters before the tag
    INFO words: 406 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "A compromised qube, which controls its own GUI agent," -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 19: "In one write, send `MSG_MAP` without override-redirect, then `MSG_U..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 40: "Written with AI assistance: the AI found the bug, ran the tests on ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
