# RESUBMIT-V3-mgmt-salt-PR-50: posted

- time: 2026-12-16T03:19:37Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-mgmt-salt-PR-50.json
- PR: https://github.com/QubesOS/qubes-mgmt-salt/pull/50
- body sha256: 23ad91e028e189521546093b81cd522e5923289071b7b66ddb120d808017519d
- new head: 68feb57d6806663e02d8fdfe222e8724b49c86f9

pushed signed 68feb57d6806 (tree 2875bb75a128) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 68feb57d6806663e02d8fdfe222e8724b49c86f9, tree 2875bb75a1282568a1adaedbe63baedab71cf04f
- pushed 68feb57d6806663e02d8fdfe222e8724b49c86f9 to https://github.com/faycalbaklouti/qubes-mgmt-salt.git branch fix/unique-disp-mgmt-qube (lease 81774bc788505c8347a6a9b626f45010e80535fe)
- PATCHed body
- logged with log_action.sh: pushed signed 68feb57d6806 (tree 2875bb75a128) and set the body

style-check output:

    INFO title: 37 characters before the tag
    WARN lead: the first sentence names code: 'Whoever prepared an untrusted backup restored with `qvm-backup-restore'
    INFO words: 258 visible words; QubesOS/qubes-mgmt-salt non-empty merged PRs: median 29, p75 53, p90 82; reference 90 typical, 120 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Whoever prepared an untrusted backup restored with `" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "is taken" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "stays fixed" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
