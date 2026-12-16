# RESUBMIT-V3-core-admin-PR-1000: posted

- time: 2026-12-16T08:15:01Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-PR-1000.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1000
- body sha256: f5b8a31cb67df40c25e3cf616b466654622c0c56e0737cb52f6dda66691202f9
- new head: 04f9be8b0c1f7d0fbd56b4de1dfc47d020bde8b0

pushed signed 04f9be8b0c1f (tree f8a23152675d) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 04f9be8b0c1f7d0fbd56b4de1dfc47d020bde8b0, tree f8a23152675d8f26384a7054a3f8053ad809068f
- pushed 04f9be8b0c1f7d0fbd56b4de1dfc47d020bde8b0 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/dispvm-persist-firewall (lease 50ef69c4f4054eda0b85b16f1230fd767728b5b7)
- PATCHed body, title
- logged with log_action.sh: pushed signed 04f9be8b0c1f (tree f8a23152675d) and set the body and title

style-check output:

    INFO title: 55 characters before the tag
    INFO words: 222 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "its named disposable listed `accept`, the firewall qube's QubesDB" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 3: "`DispVM.__init__()` clones the template's rules in memory before th..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S6 dash_semicolon: [high] line 5: ";" -> end the sentence at the semicolon
    INFO S3 agentless_passive: [low] line 5: "be set" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
