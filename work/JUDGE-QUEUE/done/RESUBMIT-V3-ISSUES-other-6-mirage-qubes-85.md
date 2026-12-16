# RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85: posted

- time: 2026-12-16T08:09:25Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85.json
- kind: issue-edit
- target: https://github.com/mirage/mirage-qubes/issues/85
- result: https://github.com/mirage/mirage-qubes/issues/85
- title: Which checks do you want for malformed messages (size caps, start_connection errors, dom0 messages)? [feat:low]
- body sha256: a152a59843ba3db37f70671be0e8cb29399f365d090e7a9edee7cfa399d3bb99

set the body and title of https://github.com/mirage/mirage-qubes/issues/85

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 100 characters before the tag
    INFO words: 398 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN S6 long_sentence: [high] line 3: "`Msg_chan.recv` reads whatever body length the header announces, so..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 3: ";" -> end the sentence at the semicolon
    WARN W11 identifier_density: [high] line 3: "Options: a cap for qrexec data only (for example 65536 plus the hea..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 5: "It runs under `Lwt.async`, so an exception there (a short or unsupp..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 7: "is buffered" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 7: "#84's" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
    INFO S3 agentless_passive: [low] line 11: "was buffered" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 5 warnings
