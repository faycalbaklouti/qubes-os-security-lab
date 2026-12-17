# OPENQA-UPDATE-20261217-dispvm-pr: posted

- time: 2026-12-17T22:11:24Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/OPENQA-UPDATE-20261217-dispvm-pr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-core-admin/issues/1045
- result: https://github.com/QubesOS/qubes-core-admin/pull/1045
- title: Wait for a start in progress in DispVM.cleanup() [bug:mid]
- body sha256: 7145703f56f991ec37a46cbd72d985dbefb0f860c575e0f1558ac7536d58326e
- new head: dbd18cfb7625bd94cad52a79e3a3fab28b1eb031

opened https://github.com/QubesOS/qubes-core-admin/pull/1045 (head dbd18cfb7625, tree 23f57aaf3d33)

Already done:
- rebuilt 2 signed commit(s) locally, head dbd18cfb7625bd94cad52a79e3a3fab28b1eb031, tree 23f57aaf3d3363d80e07861b4572fba37be0612f
- pushed dbd18cfb7625bd94cad52a79e3a3fab28b1eb031 to faycalbaklouti/qubes-core-admin branch release4.3-dispvm-cleanup-lock
- opened https://github.com/QubesOS/qubes-core-admin/pull/1045
- logged with log_action.sh

style-check output:

    INFO title: 48 characters before the tag
    INFO words: 182 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "be removed" -> name the actor as subject: `qubesd removes the rule`
    INFO W3 light_verb: [low] line 3: "took "Skip cleanup" -> use the verb the noun names (cleanup)
    WARN S6 long_sentence: [high] line 82: "Written with AI assistance: AI models traced the failure, wrote the..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
