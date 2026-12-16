# RESUBMIT-V3-core-admin-PR-1015: posted

- time: 2026-12-16T08:15:29Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-PR-1015.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1015
- body sha256: 66529a8ff21782012bc98810d407dfad06dab756ffd639227433eaa874b6a39a
- new head: 329c4285e0b1fa61d9b4f75c8a0d522ba8e5dde9

pushed signed 329c4285e0b1 (tree e5f5982c9f76) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 329c4285e0b1fa61d9b4f75c8a0d522ba8e5dde9, tree e5f5982c9f76e4bcc771abc1b3c15f988cb38728
- pushed 329c4285e0b1fa61d9b4f75c8a0d522ba8e5dde9 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/preload-dispvm-refresh-firewall-tags (lease cf724bf8ea182be208de3eee8b24445757da0271)
- PATCHed body, title
- logged with log_action.sh: pushed signed 329c4285e0b1 (tree e5f5982c9f76) and set the body and title

style-check output:

    INFO title: 58 characters before the tag
    INFO words: 303 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Untrusted content or code in a disposable, such as a file or link" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 1: "Untrusted content or code in a disposable, such as a file or link t..." -> split after the main clause; one proposition per sentence
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 1: "were answered" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 1: "was answered" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 9: "Template tag changes remain unhandled, the other half of Q" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 1 warnings
