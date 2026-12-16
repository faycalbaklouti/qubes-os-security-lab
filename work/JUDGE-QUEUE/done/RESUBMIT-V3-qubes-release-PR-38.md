# RESUBMIT-V3-qubes-release-PR-38: posted

- time: 2026-12-16T06:25:55Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-qubes-release-PR-38.json
- PR: https://github.com/QubesOS/qubes-qubes-release/pull/38
- body sha256: 0596f187c1c700a84af2b81afc67852ed0c9060eba04457383d7c546fdac5e19
- new head: c88b133ecbe9afcb4065466b8ea5a56d0e10de3b

pushed signed c88b133ecbe9 (tree f125f30369e0) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head c88b133ecbe9afcb4065466b8ea5a56d0e10de3b, tree f125f30369e0e294111d8100699cbc6c733e71b2
- pushed c88b133ecbe9afcb4065466b8ea5a56d0e10de3b to https://github.com/faycalbaklouti/qubes-qubes-release.git branch fix/remove-extra-rpm-keys (lease b15804d8c85a8284884bb9496abf098b635af454)
- PATCHed body, title
- logged with log_action.sh: pushed signed c88b133ecbe9 (tree f125f30369e0) and set the body and title

style-check output:

    INFO title: 37 characters before the tag
    INFO words: 341 visible words; QubesOS/qubes-qubes-release non-empty merged PRs: median 5, p75 21, p90 30; reference 60 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "is installed" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 9: "was installed" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 11: "The intended R4.3 backport cherry-picks onto `" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
