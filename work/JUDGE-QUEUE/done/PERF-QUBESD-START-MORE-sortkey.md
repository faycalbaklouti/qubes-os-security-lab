# PERF-QUBESD-START-MORE-sortkey: posted

- time: 2026-12-18T13:51:44Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-QUBESD-START-MORE-sortkey.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-core-admin/issues/1051
- result: https://github.com/QubesOS/qubes-core-admin/pull/1051
- title: Sort qubes by a key instead of comparisons [perf:low]
- body sha256: 3e7561a87b04b710a0ed180b7d3bb3854f9629d676d311f6cb2a9cad77f08b98
- new head: 2acbbdfb866d2ec8d322100217bc3f74f3ddf635

opened https://github.com/QubesOS/qubes-core-admin/pull/1051 (head 2acbbdfb866d, tree cd15dcee21f5)

Already done:
- rebuilt 3 signed commit(s) locally, head 2acbbdfb866d2ec8d322100217bc3f74f3ddf635, tree cd15dcee21f5c88c4714e8beb0e838685f9c7f4d
- pushed 2acbbdfb866d2ec8d322100217bc3f74f3ddf635 to faycalbaklouti/qubes-core-admin branch domains-sort-key
- opened https://github.com/QubesOS/qubes-core-admin/pull/1051
- logged with log_action.sh

style-check output:

    INFO title: 42 characters before the tag
    INFO words: 215 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is merged" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    WARN S6 long_sentence: [high] line 106: "Written with AI assistance: Claude Opus 5.5 wrote the code, the tes..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
