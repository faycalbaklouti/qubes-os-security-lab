# RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364: posted

- time: 2026-12-16T09:38:54Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11364
- result: https://github.com/QubesOS/qubes-issues/issues/11364
- title: qubes.OpenInVM runs batch files in Windows qubes with Qubes Windows Tools [sec:mid]
- body sha256: 24ddd1d1df4cf0e1d17b6fb184047e6e4ee024876e2ac3c2e4a862d4f2557f50

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11364

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 73 characters before the tag
    INFO words: 402 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 9: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 25: "are refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 25: "are placed" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 39: "To deny `qubes.OpenInVM` to Windows qubes, add a rule such as `qube..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 41: "How to keep documents opening in their usual applications" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 1 warnings
