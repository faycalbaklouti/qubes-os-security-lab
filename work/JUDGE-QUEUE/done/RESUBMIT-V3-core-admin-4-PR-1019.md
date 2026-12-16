# RESUBMIT-V3-core-admin-4-PR-1019: posted

- time: 2026-12-16T09:41:39Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-4-PR-1019.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1019
- body sha256: b33ff536c2cebfb4063c3737631975a638cf63da93b322372b7bfaaf0c5184d2
- new head: b19de0eb97eb362dba4878a5f3724862fa0379db

pushed signed b19de0eb97eb (tree 47280d1d9b50) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head b19de0eb97eb362dba4878a5f3724862fa0379db, tree 47280d1d9b50bb7daa09331e68da5c96b7bbaebe
- pushed b19de0eb97eb362dba4878a5f3724862fa0379db to https://github.com/faycalbaklouti/qubes-core-admin.git branch api-empty-payload-set (lease 4ab58507bd9bac597ef6651150616e58ef10f0b0)
- PATCHed body, title
- logged with log_action.sh: pushed signed b19de0eb97eb (tree 47280d1d9b50) and set the body and title

style-check output:

    INFO title: 49 characters before the tag
    WARN lead: the first sentence names code: 'On main, `qvm-firewall <qube> del` fails with "expected payload" when '
    INFO words: 160 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On main," -> lead with the main clause (what breaks or what changes), then the condition
    INFO S3 agentless_passive: [low] line 3: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 5: "Non-empty payloads, permissions and the other methods" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 2 warnings
