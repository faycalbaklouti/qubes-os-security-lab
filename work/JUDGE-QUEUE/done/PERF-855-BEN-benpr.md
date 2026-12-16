# PERF-855-BEN-benpr: posted

- time: 2026-12-16T23:27:41Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-855-BEN-benpr.json
- kind: new-pr
- target: https://github.com/ben-grande/qubes-core-admin/issues/1
- result: https://github.com/ben-grande/qubes-core-admin/pull/1
- title: Replace device caches with one lookup per listing [perf:low]
- body sha256: b8815438e2efa824aae7b521c25178d13079c9b16eea92cfd427f7f647e26195
- new head: 7a7f85792691802aaefa66a51c25020da01b9862

opened https://github.com/ben-grande/qubes-core-admin/pull/1 (head 7a7f85792691, tree 046b8a6630c1)

Already done:
- rebuilt 6 signed commit(s) locally, head 7a7f85792691802aaefa66a51c25020da01b9862, tree 046b8a6630c1444e03b003fa4271c8e2be0a7a54
- pushed 7a7f85792691802aaefa66a51c25020da01b9862 to faycalbaklouti/qubes-core-admin branch cache-devices-xml-one-pass
- opened https://github.com/ben-grande/qubes-core-admin/pull/1
- logged with log_action.sh

style-check output:

    INFO title: 49 characters before the tag
    INFO words: 231 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "Dropping the block attachment caches and the `blockStats` probe" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "isn't cached" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 100: "Written with AI assistance: Claude Fable 5.1 wrote the six commits,..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 100: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 100: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 100: ";" -> end the sentence at the semicolon
    result: 0 failures, 4 warnings
