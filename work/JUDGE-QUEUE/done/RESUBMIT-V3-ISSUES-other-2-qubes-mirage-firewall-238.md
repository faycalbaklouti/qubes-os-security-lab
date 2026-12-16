# RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238: posted

- time: 2026-12-16T08:07:32Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238.json
- kind: issue-edit
- target: https://github.com/mirage/qubes-mirage-firewall/issues/238
- result: https://github.com/mirage/qubes-mirage-firewall/issues/238
- title: A DNS-only rule with proto= lets a qube send to any address and port [sec:mid]
- body sha256: 9f8ac17bb510b1e3fc765b42f27fd0ac8f8d84bf191e33bc7841960ff842de89

set the body and title of https://github.com/mirage/qubes-mirage-firewall/issues/238

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 68 characters before the tag
    INFO words: 322 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Only users who add a DNS rule with `" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "are affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 26: "is prohibited" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 26: "be denied" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
