# RESUBMIT-V3-core-admin-3-issue-11371: posted

- time: 2026-12-16T09:40:42Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-3-issue-11371.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11371
- result: https://github.com/QubesOS/qubes-issues/issues/11371
- title: Disposables get the default GUI and audio qube's tags, which policy rules match [sec:low]
- body sha256: 1df59319200a3b5bf43854da1f9ac2fe18739284a0644abcc415c886f411a72c

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11371

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 79 characters before the tag
    INFO words: 353 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "A compromised system default GUI qube (opt-in)" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 9: "Named and unnamed disposables get both the template's and the syste..." -> keep one; turn the rest into `of` phrases or compounds
    WARN W11 identifier_density: [high] line 25: "`test-disp` has `guivm-gui-test` and `audiovm-gui-test` but neither..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 29: "`test-disp` also has `guivm-dom0` and `audiovm-dom0`, although both..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 35: "are cloned" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 37: "was refused" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 3 warnings
