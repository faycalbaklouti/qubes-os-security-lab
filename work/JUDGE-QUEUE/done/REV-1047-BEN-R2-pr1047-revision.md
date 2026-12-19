# REV-1047-BEN-R2-pr1047-revision: posted

- time: 2026-12-19T04:42:06Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REV-1047-BEN-R2-pr1047-revision.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1047
- body sha256: a1182b6eab9755b996dea1103a61655fec3e279b45e569a3a71b418b3552b363
- new head: b66215b560135f31c2ac1a6002d8f92e9641a404

pushed signed b66215b56013 (tree 2cd663345232) and set the body

Already done:
- carried 1 commit(s) by others from QubesOS/qubes-core-admin#855, authors kept, signed by us as committer: 03698a4e98f8a92647ac3248f4e136ac3ec7aebd (original fe4b39ea34aaa0253c4ad8a160cd2ed35e53024f)
- rebuilt 12 signed commit(s) locally, head b66215b560135f31c2ac1a6002d8f92e9641a404, tree 2cd6633452328da91302d525adca556e6f17c4a5
- pushed b66215b560135f31c2ac1a6002d8f92e9641a404 to https://github.com/faycalbaklouti/qubes-core-admin.git branch device-listing-caches (lease 93d29d8ec9affe2cfddd06ff52917add021d5023)
- PATCHed body
- logged with log_action.sh: pushed signed b66215b56013 (tree 2cd663345232) and set the body

style-check output:

    INFO title: 38 characters before the tag
    WARN lead: the first sentence names code: 'On main, `qvm-block ls` slows down with many devices on one backend.'
    INFO words: 334 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On main," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W12 possessive: [high] line 1: "qubesd scans running qubes' libvirt XML for each device's frontend." -> keep one; turn the rest into `of` phrases or compounds
    INFO S2 heavy_subject: [low] line 3: "Ben's "Cache libvirt device nodes" and "Cache PCI devices"" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "are rebased" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 3: "qubesd caches dom0's PCI device list and node data for its lifetime..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 5: "was halted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 12: "is not cached" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 117: "Written with AI assistance: Ben Grande wrote his two commits; Claud..." -> split after the main clause; one proposition per sentence
    WARN W12 possessive: [high] line 117: "Written with AI assistance: Ben Grande wrote his two commits; Claud..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S6 dash_semicolon: [high] line 117: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 117: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 117: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 117: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 117: ";" -> end the sentence at the semicolon
    result: 0 failures, 11 warnings
