# RESUBMIT-V3-core-admin-4-PR-1025: posted

- time: 2026-12-16T09:43:10Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-4-PR-1025.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1025
- body sha256: 3741cc28c4e77b4892e836c895216da3d2c87e2ed545e98c8dc009f6bfe69c6a
- new head: 46d4f21927bea383d7685cf196775ccdb10e1b60

pushed signed 46d4f21927be (tree 5faa45102323) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 46d4f21927bea383d7685cf196775ccdb10e1b60, tree 5faa45102323a06f4dcb519afae1453f47b8c6f8
- pushed 46d4f21927bea383d7685cf196775ccdb10e1b60 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/created-by-removed-qube (lease bc55cf91dba9c4b28ac34f69a7c41f9a56e27db7)
- PATCHed body, title
- logged with log_action.sh: pushed signed 46d4f21927be (tree 5faa45102323) and set the body and title

style-check output:

    INFO title: 47 characters before the tag
    WARN lead: the first sentence names code: 'qubesd can't create a disposable when its template has a `created-by-*'
    INFO words: 165 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 1: "is removed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is added" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 5: "The commit" -> state what changes: `qubesd now refuses X`
    result: 0 failures, 2 warnings
