# RESUBMIT-V3-core-admin-1029-ben3-pr1044: posted

- time: 2026-12-17T23:13:44Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-ben3-pr1044.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1044
- body sha256: 56daa896da989c01f55898b18d9ccad8c2b4b809fda69a4403558dfbdacc5686
- new head: 21dfb6c818c4cd2f3c6c942f7ed91c7b1b0170d7

pushed signed 21dfb6c818c4 (tree 6ffe600d050a) and set the body

Already done:
- rebuilt 3 signed commit(s) locally, head 21dfb6c818c4cd2f3c6c942f7ed91c7b1b0170d7, tree 6ffe600d050a9c3662df6133b439c9e4a441a8e8
- pushed 21dfb6c818c4cd2f3c6c942f7ed91c7b1b0170d7 to https://github.com/faycalbaklouti/qubes-core-admin.git branch netvm-detach-on-set (lease 1a23f94e7da882e89570fdbee2085ba682903392)
- PATCHed body
- logged with log_action.sh: pushed signed 21dfb6c818c4 (tree 6ffe600d050a) and set the body

style-check output:

    INFO title: 45 characters before the tag
    INFO words: 271 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "is saved" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "is saved" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 9: "This" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 9: "Whether a failed detach should block traffic through the old net qube" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
