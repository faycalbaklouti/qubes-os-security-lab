# RESUBMIT-V3-core-admin-PR-1032: posted

- time: 2026-12-16T07:26:34Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-PR-1032.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1032
- body sha256: f79c5916eda59593d1d0ef48904b96661e4b758e57293671a3c891e638b0e694
- new head: 7864b2439795721ed1916189510a1ad1f73e43dd

pushed signed 7864b2439795 (tree cae9b0d63e92) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 7864b2439795721ed1916189510a1ad1f73e43dd, tree cae9b0d63e92ae0fae5527dd2afe06afd3a0707d
- pushed 7864b2439795721ed1916189510a1ad1f73e43dd to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/protect-backup-restore-tags (lease 7b820853b6ca84bfd2667c3b28c3c27196770a41)
- PATCHed body, title
- logged with log_action.sh: pushed signed 7864b2439795 (tree cae9b0d63e92) and set the body and title

style-check output:

    INFO title: 42 characters before the tag
    WARN lead: the first sentence names code: 'A malicious backup, restored with `qvm-backup-restore --paranoid-mode`'
    INFO words: 275 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A malicious backup, restored with `qvm-backup-restore --paranoid-mo..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 5: "are refused" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
