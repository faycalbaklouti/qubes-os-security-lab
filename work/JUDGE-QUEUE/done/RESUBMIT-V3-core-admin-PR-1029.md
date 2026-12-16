# RESUBMIT-V3-core-admin-PR-1029: posted

- time: 2026-12-16T08:16:03Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-PR-1029.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1029
- body sha256: dc3bf206caf01b6f7de4f03f1c20d72c9e76e941ea226892f453846657ab9b2c
- new head: 5d9c809f59a57f924d07349a27c15309374d53d5

pushed signed 5d9c809f59a5 (tree 655b64f80aa1) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 5d9c809f59a57f924d07349a27c15309374d53d5, tree 655b64f80aa12ca887177435cf811490ce41c748
- pushed 5d9c809f59a57f924d07349a27c15309374d53d5 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/hvm-stubdom-netvm-change (lease 639dab77fb273c6e889cbef09beca2af23e4404c)
- PATCHed body, title
- logged with log_action.sh: pushed signed 5d9c809f59a5 (tree 655b64f80aa1) and set the body and title

style-check output:

    INFO title: 50 characters before the tag
    INFO words: 298 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Untrusted software in an HVM without a Xen PV network driver, such ..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 1: "Untrusted software in an HVM without a Xen PV network driver, such ..." -> split after the main clause; one proposition per sentence
    INFO S3 agentless_passive: [low] line 1: "is cut" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 3: "Until the toolstack moves the stubdomain's interface too, qubesd re..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 7: "is refused" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
