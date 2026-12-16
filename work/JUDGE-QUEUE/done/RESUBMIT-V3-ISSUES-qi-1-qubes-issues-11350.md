# RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11350: posted

- time: 2026-12-16T09:04:32Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11350.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11350
- result: https://github.com/QubesOS/qubes-issues/issues/11350
- title: Published Arch Linux template contains its pacman master secret key [sec:high]
- body sha256: 1c0ce6d7f7c746a9ee5a286262290c0f3935a01eb46b19a548ae0ae6306fa61b

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11350

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 67 characters before the tag
    INFO words: 344 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "An attacker controlling an Arch Linux template update mirror" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 7: "was refused" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 57: "Written with AI assistance: the AI ran the tests and wrote this tex..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
