# RESUBMIT-V3-ISSUES-other-4-sdwdate-60: posted

- time: 2026-12-16T07:21:03Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-4-sdwdate-60.json
- kind: issue-edit
- target: https://github.com/Kicksecure/sdwdate/issues/60
- result: https://github.com/Kicksecure/sdwdate/issues/60
- title: Time accepted inside the valid-until grace is persisted as the replay-protection floor [bug:low]
- body sha256: 917c66bfc5bf5c8c2f612c504e76d5adbc95cfabfb48a41b39d343c5f7f0ec70

set the body and title of https://github.com/Kicksecure/sdwdate/issues/60

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 86 characters before the tag
    WARN lead: the first sentence names code: 'If sdwdate accepts a time several hours ahead, subsequent runs reject '
    INFO words: 360 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W8 vague_quantifier: [low] line 1: "several" -> give the number if it is known
    WARN W11 identifier_density: [high] line 3: "After a successful run, `time_replay_protection_file_write()` store..." -> name the behaviour in words; keep one identifier
    WARN S6 dash_semicolon: [high] line 8: ";" -> end the sentence at the semicolon
    INFO S3 agentless_passive: [low] line 12: "is rejected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 46: "a time accepted only through the 8-hour grace" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 48: "Written with AI assistance: AI models found the bug, ran the harnes..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 48: ";" -> end the sentence at the semicolon
    result: 0 failures, 5 warnings
