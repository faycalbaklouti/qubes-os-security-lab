# RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403: posted

- time: 2026-12-16T08:10:15Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11403
- result: https://github.com/QubesOS/qubes-issues/issues/11403
- title: PCI device in an HVM qube answers at the old address after a BAR write [bug:low]
- body sha256: e59588ccf944ea963fb897a53d9ee63d704d99da4e837c696c1f22949a399849

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11403

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 70 characters before the tag
    INFO words: 491 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 19: "In the qube, as root, unbind the device's driver, then read BAR0: `..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 36: "For a 4-byte register this shifts an int by 32 bits, undefined in C..." -> split after the main clause; one proposition per sentence
    WARN S6 long_sentence: [high] line 56: "Written with AI assistance: AI models found the bug, ran the test o..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
