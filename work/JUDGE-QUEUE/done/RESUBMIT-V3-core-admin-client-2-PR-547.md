# RESUBMIT-V3-core-admin-client-2-PR-547: posted

- time: 2026-12-16T09:44:34Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-client-2-PR-547.json
- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/547
- body sha256: b2258b01f762318c975a157d41f298f059849a6a5670ce78e14b001357f528eb
- new head: 357d672f02541a999b34d6b8ee9f2d8f7f38bbed

pushed signed 357d672f0254 (tree 3df6793cc90d) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head 357d672f02541a999b34d6b8ee9f2d8f7f38bbed, tree 3df6793cc90d36c313ef67f2d8a07b9a035f53af
- pushed 357d672f02541a999b34d6b8ee9f2d8f7f38bbed to https://github.com/faycalbaklouti/qubes-core-admin-client.git branch vm-klass-dom0 (lease c12b4e7f907ed53c02ce76db3e5545977192eca4)
- PATCHed body
- logged with log_action.sh: pushed signed 357d672f0254 (tree 3df6793cc90d) and set the body

style-check output:

    INFO title: 44 characters before the tag
    WARN lead: the first sentence names code: 'If a later qube is still in use, `qvm-remove` crashes with an Assertio'
    INFO words: 137 visible words; QubesOS/qubes-core-admin-client non-empty merged PRs: median 23, p75 45, p90 88; reference 80 typical, 130 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "is used" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 34: "Written with AI assistance: a user reported the crash, and AI model..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
