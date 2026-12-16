# RESUBMIT-V3-core-admin-3-PR-1014: posted

- time: 2026-12-16T10:24:56Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-3-PR-1014.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1014
- body sha256: 9d052e8fb01351d915988b24d5981da0e9910ca09112e36bc3dcedaf02939922
- new head: 3b0a581bb75c66a65c94ac6005cf432abce0e9a9

pushed signed 3b0a581bb75c (tree 6481b6cfc5c1) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 3b0a581bb75c66a65c94ac6005cf432abce0e9a9, tree 6481b6cfc5c12111088e94703c57c7fae01bc475
- pushed 3b0a581bb75c66a65c94ac6005cf432abce0e9a9 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/dispvm-sync-audiovm-guivm-tags (lease 2e89e6fd39d43f5c2b0946dc061078a65109c60f)
- PATCHed body, title
- logged with log_action.sh: pushed signed 3b0a581bb75c (tree 6481b6cfc5c1) and set the body and title

style-check output:

    INFO title: 52 characters before the tag
    WARN lead: the first sentence names code: 'A compromised GUI domain controls the calls that policy grants it for '
    INFO words: 207 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "the system default GUI qube (opt-in), even a disposable whose templ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "was refused" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
