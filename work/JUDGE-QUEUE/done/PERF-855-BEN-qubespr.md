# PERF-855-BEN-qubespr: posted

- time: 2026-12-18T00:43:36Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-855-BEN-qubespr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-core-admin/issues/1047
- result: https://github.com/QubesOS/qubes-core-admin/pull/1047
- title: Speed up PCI and block device listings [perf:low]
- body sha256: b20584d180c326f13bfd032ba0a0917b3377b52d44fe4d46616bb91bf5f384d8
- new head: 52ee00ac558633a23111cd9e1b62e1ab2a24de8b

opened https://github.com/QubesOS/qubes-core-admin/pull/1047 (head 52ee00ac5586, tree d6eadb989b99)

Already done:
- carried 1 commit(s) by others from QubesOS/qubes-core-admin#855, authors kept, signed by us as committer: 60df4331989d180b7253d1e2e284250e9e9fb5ba (original fe4b39ea34aaa0253c4ad8a160cd2ed35e53024f)
- rebuilt 11 signed commit(s) locally, head 52ee00ac558633a23111cd9e1b62e1ab2a24de8b, tree d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7
- pushed 52ee00ac558633a23111cd9e1b62e1ab2a24de8b to faycalbaklouti/qubes-core-admin branch device-listing-caches
- opened https://github.com/QubesOS/qubes-core-admin/pull/1047
- logged with log_action.sh

style-check output:

    INFO title: 38 characters before the tag
    WARN lead: the first sentence names code: 'On main, `qvm-block ls` slows down with many devices on one backend.'
    INFO words: 283 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On main," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W12 possessive: [high] line 1: "qubesd scans running qubes' libvirt XML for each device's frontend." -> keep one; turn the rest into `of` phrases or compounds
    INFO S2 heavy_subject: [low] line 3: "Ben's "Cache libvirt device nodes" and "Cache PCI devices"" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "are rebased" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 3: "qubesd caches dom0's PCI device list and node data for its lifetime..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 5: "was halted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 12: "is not cached" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 115: "Written with AI assistance: Ben Grande wrote his two commits; Claud..." -> split after the main clause; one proposition per sentence
    WARN W12 possessive: [high] line 115: "Written with AI assistance: Ben Grande wrote his two commits; Claud..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S6 dash_semicolon: [high] line 115: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 115: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 115: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 115: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 115: ";" -> end the sentence at the semicolon
    result: 0 failures, 11 warnings
