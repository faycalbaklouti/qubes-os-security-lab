# RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390: posted

- time: 2026-12-16T07:21:44Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11390
- result: https://github.com/QubesOS/qubes-issues/issues/11390
- title: qubes-builderv2 signs checksums of files outside the build directory [bug:low]
- body sha256: c4283f57a4d3ffaa9a1ec6ef2d66924d7884c3b476921a861524b563763fdff8

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11390

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 68 characters before the tag
    WARN lead: the first sentence names code: 'qubes-builderv2 signs the checksum and size of every file listed under'
    INFO words: 182 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "was shown" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
