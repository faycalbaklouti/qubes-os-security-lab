# RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383: posted

- time: 2026-12-16T07:23:47Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11383
- result: https://github.com/QubesOS/qubes-issues/issues/11383
- title: qvm-backup-restore --verify-only passes a backup that is missing a VM volume [bug:mid]
- body sha256: 4681006bede3b4cddae7f7eac77b9cf3f876b4deab9362532f8f5ac2d75b0464

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11383

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 76 characters before the tag
    WARN lead: the first sentence names code: '`qvm-backup-restore --verify-only` reports success without warning if '
    INFO words: 333 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 58: "were seen" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
