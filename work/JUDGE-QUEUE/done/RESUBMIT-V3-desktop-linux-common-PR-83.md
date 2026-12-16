# RESUBMIT-V3-desktop-linux-common-PR-83: posted

- time: 2026-12-16T12:15:02Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-desktop-linux-common-PR-83.json
- PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83
- body sha256: ba72ce35128ed216e30683e322e7020d6fc469f161e7573cbcb1d9956e29c9fe
- new head: 2bd6048fa75444ac6a23c7d66b63e6b1054d0e26

pushed signed 2bd6048fa754 (tree 7a92541d4b31) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 2bd6048fa75444ac6a23c7d66b63e6b1054d0e26, tree 7a92541d4b316c516328f37c9cf65568dc28d0cd
- pushed 2bd6048fa75444ac6a23c7d66b63e6b1054d0e26 to https://github.com/faycalbaklouti/qubes-desktop-linux-common.git branch appmenus-skip-auto-cleanup-dispvm (lease 9428ee94454517e6479777f2d3780efd2c2e42fa)
- PATCHed body, title
- logged with log_action.sh: pushed signed 2bd6048fa754 (tree 7a92541d4b31) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 152 visible words; QubesOS/qubes-desktop-linux-common non-empty merged PRs: median 11, p75 26, p90 36; reference 60 typical, 100 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "Before starting a disposable with auto_cleanup," -> lead with the main clause (what breaks or what changes), then the condition
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 5: "`qvm-appmenus --update` used to copy the template's `default-menu-i..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 23: "Written with AI assistance: AI models found the problem, wrote the ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
