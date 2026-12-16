# RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400: posted

- time: 2026-12-16T07:23:57Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11400
- result: https://github.com/QubesOS/qubes-issues/issues/11400
- title: qubesd on main rejects an empty firewall rule list and empty notes [bug:mid]
- body sha256: ab2cc58d975e50dfb69f2a073581855c7e11ed14c641478a2b8bcd7c571fcfba

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11400

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 66 characters before the tag
    WARN lead: the first sentence names code: 'Deleting a qube's last firewall rule fails, as does clearing its notes'
    INFO words: 216 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is not affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 7: "Cloning or restoring a qube with an empty rule list" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 36: "are shortened" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 dash_semicolon: [high] line 36: ";" -> end the sentence at the semicolon
    result: 0 failures, 2 warnings
