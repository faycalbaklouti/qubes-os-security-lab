# RESUBMIT-V3-core-admin-5-PR-1026: posted

- time: 2026-12-16T09:12:04Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-5-PR-1026.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1026
- body sha256: cd60b324d95162f6503849a6a62573c9371f3f8f13e4dac3ab26d2c747dcd62c
- new head: 8e5c51d89aa4f5403c998154745169d22ea71351

pushed signed 8e5c51d89aa4 (tree 5adf741151a9) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 8e5c51d89aa4f5403c998154745169d22ea71351, tree 5adf741151a9fb1be858a96f92f698c48936e01a
- pushed 8e5c51d89aa4f5403c998154745169d22ea71351 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/paranoid-restore-policy (lease 08850ae9fd628031bb7f063fcfee0081625cd306)
- PATCHed body, title
- logged with log_action.sh: pushed signed 8e5c51d89aa4 (tree 5adf741151a9) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 170 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "Before applying `--ignore-missing` or `--skip-broken`, the restore ..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "is affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
