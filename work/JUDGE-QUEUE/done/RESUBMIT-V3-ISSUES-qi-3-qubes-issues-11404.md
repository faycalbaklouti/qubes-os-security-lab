# RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404: posted

- time: 2026-12-16T07:22:25Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11404
- result: https://github.com/QubesOS/qubes-issues/issues/11404
- title: Fresh R4.3 installs trust the devel and community templates RPM keys in dom0 [sec:mid]
- body sha256: 16741cd4a8521fb89466f961f17405afd86208179441bfcf56428b109f04da08

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11404

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 76 characters before the tag
    INFO words: 488 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 14: "Download the devel build of `qubes-rpm-oxide` from https://yum.qube..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 14: "Download the devel build of `qubes-rpm-oxide` from https://yum.qube..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 53: "This" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 1 warnings
