# RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19: posted

- time: 2026-12-16T08:07:51Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19.json
- kind: issue-edit
- target: https://github.com/reynir/qubes-mirage-ssh-agent/issues/19
- result: https://github.com/reynir/qubes-mirage-ssh-agent/issues/19
- title: Agent refuses calls from qubes on Qubes OS 4.1+ [bug:mid]
- body sha256: fd9ee87fc555ea27785f889a03f7c35cc27fd661ea5bd79c6fd7000eb71029ac

set the body and title of https://github.com/reynir/qubes-mirage-ssh-agent/issues/19

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 47 characters before the tag
    WARN lead: the first sentence names code: 'On Qubes OS 4.1+, `ssh-add` in a client qube reports `communication wi'
    INFO words: 186 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "On Qubes OS 4.1+, `ssh-add` in a client qube reports `communication..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 4: "are not bounded" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 5: "A short qrexec command such as `user:id` makes `String.sub` raise `..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 7: "On bare-metal Qubes OS 4.3.2 with master `d25eb2a`, `ssh-add` faile..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 7: "a header announcing 40 MiB followed by 25 MiB of data" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 9: "were added" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 9: "was rejected" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 26: "Written with AI assistance: AI models found the bugs by code readin..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 5 warnings
