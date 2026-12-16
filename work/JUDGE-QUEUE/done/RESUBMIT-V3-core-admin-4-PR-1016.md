# RESUBMIT-V3-core-admin-4-PR-1016: posted

- time: 2026-12-16T09:41:11Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-4-PR-1016.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1016
- body sha256: 0310b1597420a1537859b5d660bfb5451544a11accfda6be4b07afb3dedba498
- new head: 36aed8f1b2664ed134b9115d764a313fdf0e3986

pushed signed 36aed8f1b266 (tree 8e99ab47c6b7) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 36aed8f1b2664ed134b9115d764a313fdf0e3986, tree 8e99ab47c6b7a3ba9fb8089619dd075f93744a87
- pushed 36aed8f1b2664ed134b9115d764a313fdf0e3986 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/getdate-timeout-and-singleflight (lease d70e16bf6c64a1f7998ccf8fe920928e2cabef39)
- PATCHed body, title
- logged with log_action.sh: pushed signed 36aed8f1b266 (tree 8e99ab47c6b7) and set the body and title

style-check output:

    INFO title: 45 characters before the tag
    INFO words: 193 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 9: "is affected" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 9: "The fix" -> state what changes: `qubesd now refuses X`
    WARN S6 long_sentence: [high] line 56: "Written with AI assistance: AI models found the bug in a code audit..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
