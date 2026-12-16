# RESUBMIT-V3-core-admin-4-PR-1022: posted

- time: 2026-12-16T09:42:07Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-4-PR-1022.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1022
- body sha256: 4eb7a19208e1763a41cf7616c4a73deafc1ab116594ea43e656756349698e6d9
- new head: 90b9655c34e175bd1effdd19ae63e73404e1a133

pushed signed 90b9655c34e1 (tree 6b71803cc508) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 90b9655c34e175bd1effdd19ae63e73404e1a133, tree 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265
- pushed 90b9655c34e175bd1effdd19ae63e73404e1a133 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/admin-events-features-request (lease c15d3ca229fe20f78dc8081f69bd0a73686f367f)
- PATCHed body, title
- logged with log_action.sh: pushed signed 90b9655c34e1 (tree 6b71803cc508) and set the body and title

style-check output:

    INFO title: 55 characters before the tag
    WARN lead: the first sentence names code: 'A qube can stop `qvm-start-daemon` in dom0 with one `qubes.FeaturesReq'
    INFO words: 146 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 9: "is affected" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 9: "The fix" -> state what changes: `qubesd now refuses X`
    WARN S6 long_sentence: [high] line 61: "Written with AI assistance: AI models found the bug in a code audit..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
