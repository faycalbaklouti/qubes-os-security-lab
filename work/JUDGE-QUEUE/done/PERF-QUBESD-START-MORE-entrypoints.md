# PERF-QUBESD-START-MORE-entrypoints: posted

- time: 2026-12-18T13:51:25Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-QUBESD-START-MORE-entrypoints.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-core-admin/issues/1050
- result: https://github.com/QubesOS/qubes-core-admin/pull/1050
- title: Read each entry point group once [perf:low]
- body sha256: 269a275587bdc55fa19eb26abfe498df0498f2af4722407c3398e0da00480c7f
- new head: 0c4f844373459615b584fcb4aa87de0a81d5d185

opened https://github.com/QubesOS/qubes-core-admin/pull/1050 (head 0c4f84437345, tree af23c83d4b5c)

Already done:
- rebuilt 2 signed commit(s) locally, head 0c4f844373459615b584fcb4aa87de0a81d5d185, tree af23c83d4b5c61fe638c9f0e7eff7ca4a85f438c
- pushed 0c4f844373459615b584fcb4aa87de0a81d5d185 to faycalbaklouti/qubes-core-admin branch entry-points-once
- opened https://github.com/QubesOS/qubes-core-admin/pull/1050
- logged with log_action.sh

style-check output:

    INFO title: 32 characters before the tag
    INFO words: 148 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 5: "New VM classes, device classes and pool drivers" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 89: "Written with AI assistance: Claude Opus 5.5 wrote the code, the tes..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
