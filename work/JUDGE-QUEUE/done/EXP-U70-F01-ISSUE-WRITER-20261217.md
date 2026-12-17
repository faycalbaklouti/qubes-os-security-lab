# EXP-U70-F01-ISSUE-WRITER-20261217: posted

- time: 2026-12-17T18:28:14Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U70-F01-ISSUE-WRITER-20261217.json
- kind: new-issue
- target: https://github.com/QubesOS/qubes-issues/issues/11422
- result: https://github.com/QubesOS/qubes-issues/issues/11422
- title: PV dom0 can map a qube's ioreq page over its own RAM on the qubes-dev kernel [sec:low]
- body sha256: 01ca41e2f94a26ebf39b4cf7259a5c5e54f1b74003a7a022f97d79be23b9481e

opened https://github.com/QubesOS/qubes-issues/issues/11422 with the Bug report (Markdown template)

Already done:
- opened https://github.com/QubesOS/qubes-issues/issues/11422
- logged with log_action.sh

style-check output:

    INFO title: 76 characters before the tag
    INFO words: 579 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "isn't used" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 21: "is gone" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 30: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 31: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 31: "is untested" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 33: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 33: "was [dropped" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 90: "Written with AI assistance: Claude Opus 5.5 found the bug and wrote..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
