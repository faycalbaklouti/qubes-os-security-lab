# RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399: posted

- time: 2026-12-16T09:05:19Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11399
- result: https://github.com/QubesOS/qubes-issues/issues/11399
- title: A qrexec call gets no answer if a signal kills its policy handler [bug:low]
- body sha256: fadc6cfad985ccef33e8c93134ccd34a0688b3e7535d4afaa6c59399e2bf48e2

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11399

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 65 characters before the tag
    INFO words: 280 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN S6 long_sentence: [high] line 50: "The daemon appears to refuse pending calls when the handler exits w..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 50: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
