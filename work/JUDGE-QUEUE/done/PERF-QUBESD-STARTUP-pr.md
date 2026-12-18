# PERF-QUBESD-STARTUP-pr: posted

- time: 2026-12-18T00:03:32Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-QUBESD-STARTUP-pr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-core-admin/issues/1046
- result: https://github.com/QubesOS/qubes-core-admin/pull/1046
- title: Look up qubes by name without sorting them [perf:low]
- body sha256: 8b1e3e4368629a3e93f72c70fb85dae59c4c7fd5bd92308f77bf6fa4d4331156
- new head: f191e17f304bcb18e9dd80d31a338938b06d11e4

opened https://github.com/QubesOS/qubes-core-admin/pull/1046 (head f191e17f304b, tree 12a7c7a700e7)

Already done:
- rebuilt 3 signed commit(s) locally, head f191e17f304bcb18e9dd80d31a338938b06d11e4, tree 12a7c7a700e7b0fb700ef17fb63f81c75d287e11
- pushed f191e17f304bcb18e9dd80d31a338938b06d11e4 to faycalbaklouti/qubes-core-admin branch lookup-without-sorting
- opened https://github.com/QubesOS/qubes-core-admin/pull/1046
- logged with log_action.sh

style-check output:

    INFO title: 42 characters before the tag
    INFO words: 173 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO W3 light_verb: [low] line 1: "makes about ten lookups" -> use the verb the noun names (lookup)
    WARN S6 long_sentence: [high] line 89: "Written with AI assistance: Claude Opus 5.5 wrote the code, the tes..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
