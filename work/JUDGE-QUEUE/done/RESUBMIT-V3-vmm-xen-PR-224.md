# RESUBMIT-V3-vmm-xen-PR-224: posted

- time: 2026-12-16T09:17:00Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-vmm-xen-PR-224.json
- PR: https://github.com/QubesOS/qubes-vmm-xen/pull/224
- body sha256: bb8dc07179982bc7323cb65236ba328b500c7312e6c3d3220fd34f11651b61ee
- new head: c37f36cf32942353822d6c3acda1f680903164ed

pushed signed c37f36cf3294 (tree d2559619c6bf) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head c37f36cf32942353822d6c3acda1f680903164ed, tree d2559619c6bf6a5df135fbdef484d079b324d393
- pushed c37f36cf32942353822d6c3acda1f680903164ed to https://github.com/faycalbaklouti/qubes-vmm-xen.git branch fix/libxenvchan-init-failure (lease dcfefe003d03213ad9b07398bd94eebd921cbf50)
- PATCHed body, title
- logged with log_action.sh: pushed signed c37f36cf3294 (tree d2559619c6bf) and set the body and title

style-check output:

    INFO title: 44 characters before the tag
    INFO words: 166 visible words; QubesOS/qubes-vmm-xen non-empty merged PRs: median 14, p75 27, p90 46; reference 60 typical, 100 long (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 1: "Event channel setup or sharing the first ring page" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "qvm-run and other dom0-to-qube qrexec calls" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "are set" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "is affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
