# RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402: posted

- time: 2026-12-16T09:05:43Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11402
- result: https://github.com/QubesOS/qubes-issues/issues/11402
- title: qvm-backup-restore exits 0 when a qube archive fails to extract [bug:low]
- body sha256: b995b906737002220b29e6c41e662f03cfeaa7dbf5999c65bbfe727f10d49421

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11402

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 63 characters before the tag
    WARN lead: the first sentence names code: 'When tar can't extract one of a qube's archives, `qvm-backup-restore` '
    INFO words: 322 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 47: "are done" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
