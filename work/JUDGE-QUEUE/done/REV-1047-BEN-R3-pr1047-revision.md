# REV-1047-BEN-R3-pr1047-revision: posted

- time: 2026-12-19T07:44:51Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REV-1047-BEN-R3-pr1047-revision.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1047
- body sha256: 28495868964289b6d6c7c12174d52c1c3e1dc4926e26555b818a3ec2df12c6c2
- new head: 6685ba96df75cace62985e5423e9776afae5fb75

pushed signed 6685ba96df75 (tree 2cd663345232) and set the body

Already done:
- rebuilt 9 signed commit(s) locally, head 6685ba96df75cace62985e5423e9776afae5fb75, tree 2cd6633452328da91302d525adca556e6f17c4a5
- pushed 6685ba96df75cace62985e5423e9776afae5fb75 to https://github.com/faycalbaklouti/qubes-core-admin.git branch device-listing-caches (lease b66215b560135f31c2ac1a6002d8f92e9641a404)
- PATCHed body
- logged with log_action.sh: pushed signed 6685ba96df75 (tree 2cd663345232) and set the body

style-check output:

    INFO title: 38 characters before the tag
    WARN lead: the first sentence names code: 'On main, `qvm-block ls` slows down with many devices on one backend.'
    INFO words: 359 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On main," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W12 possessive: [high] line 1: "qubesd scans running qubes' libvirt XML for each device's frontend." -> keep one; turn the rest into `of` phrases or compounds
    WARN W12 possessive: [high] line 3: "qubesd caches dom0's PCI device list and each device's node XML str..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 5: "was halted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 11: "is not cached" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 145: "Written with AI assistance: Ben Grande wrote the first version of t..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 145: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 145: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 145: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 145: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 145: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 145: ";" -> end the sentence at the semicolon
    result: 0 failures, 11 warnings
