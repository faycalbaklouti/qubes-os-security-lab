# RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418: posted

- time: 2026-12-16T08:10:35Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11418
- result: https://github.com/QubesOS/qubes-issues/issues/11418
- title: Whonix and Kicksecure tags change before a new template takes effect [bug:low]
- body sha256: 2fc338185c92236d6ed1e5be8ffc44087eda9d6612dd3298a77f6369e155afa1

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11418

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 68 characters before the tag
    INFO words: 364 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 47: "is affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
