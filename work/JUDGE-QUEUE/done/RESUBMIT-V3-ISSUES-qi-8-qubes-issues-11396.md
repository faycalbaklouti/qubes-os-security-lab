# RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396: posted

- time: 2026-12-16T09:39:16Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11396
- result: https://github.com/QubesOS/qubes-issues/issues/11396
- title: split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [sec:mid]
- body sha256: a22bc5e3277611c5d2f6a6e44524153449cea142851b27512a60af4b7b46c7fe

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11396

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 81 characters before the tag
    INFO words: 306 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 40: "was tested" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
