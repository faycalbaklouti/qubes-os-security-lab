# RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319: posted

- time: 2026-12-16T09:04:21Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11319
- result: https://github.com/QubesOS/qubes-issues/issues/11319
- title: Firewall rules still apply after they expire if qubesd restarts first [sec:mid]
- body sha256: 52e0f8ad86df216e4e2f24f97d398c1a1b8424cfa27f2ff3f04144be5b8e4a5b

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11319

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 69 characters before the tag
    INFO words: 390 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "are also affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 34: "are answered" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 63: "Written with AI assistance: the AI found the bug, ran the live test..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
