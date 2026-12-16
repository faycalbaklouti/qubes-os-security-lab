# RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83: posted

- time: 2026-12-16T08:09:15Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83.json
- kind: issue-edit
- target: https://github.com/mirage/mirage-qubes/issues/83
- result: https://github.com/mirage/mirage-qubes/issues/83
- title: Parsing bugs in read_line, clipboard data, QubesDB paths and message lengths [bug:low]
- body sha256: 62368dc71764056744b36b0b6b0c1b0c182706b3491782403a2ab6e26de3c6d7

set the body and title of https://github.com/mirage/mirage-qubes/issues/83

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 76 characters before the tag
    INFO words: 246 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 6: "If the decoded length is negative, `Msg_chan.recv` passes it to `St..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 1 warnings
