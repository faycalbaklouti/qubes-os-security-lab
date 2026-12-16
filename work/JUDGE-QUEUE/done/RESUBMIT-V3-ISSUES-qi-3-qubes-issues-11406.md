# RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406: posted

- time: 2026-12-16T09:39:05Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11406
- result: https://github.com/QubesOS/qubes-issues/issues/11406
- title: Installer default boot entry runs /ks.cfg and unsigned driver updates from any OEMDRV-labelled volume [sec:mid]
- body sha256: c470901345eecbe53ec60417cce6d6a4f8cbad843c921840a34fc09034ed1b16

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11406

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 101 characters before the tag
    INFO words: 435 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "A malicious qube with a USB drive or second disk attached" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "was ignored" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 41: "Explicit `inst.ks=` and `inst.dd=` pointing to `OEMDRV` still work,..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 1 warnings
