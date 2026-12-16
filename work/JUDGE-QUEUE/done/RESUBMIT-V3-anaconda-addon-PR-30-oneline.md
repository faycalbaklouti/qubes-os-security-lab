# RESUBMIT-V3-anaconda-addon-PR-30-oneline: posted

- time: 2026-12-16T13:30:56Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-anaconda-addon-PR-30-oneline.json
- PR: https://github.com/QubesOS/qubes-anaconda-addon/pull/30
- body sha256: a7e57cc0b0f09e884f23222f6f16f0ae4039d24b6ddeb0f44d046263dbf8b212
- new head: 60965dbc265fd3cca55f0642051eb110052a6fd6

pushed signed 60965dbc265f (tree 543bd61259c6) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 60965dbc265fd3cca55f0642051eb110052a6fd6, tree 543bd61259c6f61196a34863846694f77c2e7501
- pushed 60965dbc265fd3cca55f0642051eb110052a6fd6 to https://github.com/faycalbaklouti/qubes-anaconda-addon.git branch fix/usb-keyboard-choice (lease 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215)
- PATCHed body
- logged with log_action.sh: pushed signed 60965dbc265f (tree 543bd61259c6) and set the body

style-check output:

    INFO title: 45 characters before the tag
    INFO words: 246 visible words; QubesOS/qubes-anaconda-addon non-empty merged PRs: median 17, p75 34, p90 51; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A sys-usb compromised by a malicious USB device" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "That" -> repeat the noun: `this check`, `the timer`
    WARN W12 possessive: [high] line 1: "When sys-usb's keyboard connected, dom0's qrexec log showed it allo..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 3: "is detected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is ticked" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 3: "That" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "is detected" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "was detected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
