# RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368: posted

- time: 2026-12-16T04:51:24Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11368
- result: https://github.com/QubesOS/qubes-issues/issues/11368
- title: Qube can keep recording from a detached microphone by reading slowly [sec:mid]
- body sha256: 1bae5688a6bf4433493433379c0308699d95bb3ebdf47e4f1fece59c027dbdf2

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11368

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 68 characters before the tag
    INFO words: 340 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 19: "No audio recorded after the detach reaches the qube, and" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 23: "s played" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 50: "Full logs, other cases and runs with the PR" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
