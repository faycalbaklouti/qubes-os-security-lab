# RESUBMIT-V3-core-agent-linux-712: posted

- time: 2026-12-16T06:24:17Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-712.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/712
- body sha256: 4a5027a78d106163bbcc2a220a0ac340ba4daadd21d1fe1675b2fe4ba7420117
- new head: 4545eea08f761c93dad7fe1c609698195f728634

pushed signed 4545eea08f76 (tree a65edfa3e1f2) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head 4545eea08f761c93dad7fe1c609698195f728634, tree a65edfa3e1f2797cc69a39ff010731d0e4d99625
- pushed 4545eea08f761c93dad7fe1c609698195f728634 to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch fix/arch-pacman-keyring-remediation (lease ba4c3a6ed88c3fb2728e885ad72536b93f34971c)
- PATCHed body, title
- logged with log_action.sh: pushed signed 4545eea08f76 (tree a65edfa3e1f2) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 264 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "An attacker controlling an update mirror of a community Arch Linux ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "is deleted" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
