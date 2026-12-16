# RESUBMIT-V3-core-admin-client-2-PR-548: posted

- time: 2026-12-16T09:45:01Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-client-2-PR-548.json
- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/548
- body sha256: ac9db328e9a5155fc639c35201b78a3ce44a06b81f594d2480aaaf297b66bafa
- new head: 45e09f3540a8aaf8a13dd9a99d95355ab037a8cd

pushed signed 45e09f3540a8 (tree dfe11166f22d) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head 45e09f3540a8aaf8a13dd9a99d95355ab037a8cd, tree dfe11166f22d1c088b3d47a8f38ae51d4cce5453
- pushed 45e09f3540a8aaf8a13dd9a99d95355ab037a8cd to https://github.com/faycalbaklouti/qubes-core-admin-client.git branch qvm-device-ls-s-filter (lease 55c137579d3aed72cf2d9c643f2844d6e86dd2b5)
- PATCHed body
- logged with log_action.sh: pushed signed 45e09f3540a8 (tree dfe11166f22d) and set the body

style-check output:

    INFO title: 53 characters before the tag
    WARN lead: the first sentence names code: '`qvm-pci ls -s QUBE` lists every qube's assignments instead of just QU'
    INFO words: 130 visible words; QubesOS/qubes-core-admin-client non-empty merged PRs: median 23, p75 45, p90 88; reference 80 typical, 130 long (information, never a gate)
    WARN W12 possessive: [high] line 1: "`qvm-pci ls -s QUBE` lists every qube's assignments instead of just..." -> keep one; turn the rest into `of` phrases or compounds
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 3: "is assigned" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
