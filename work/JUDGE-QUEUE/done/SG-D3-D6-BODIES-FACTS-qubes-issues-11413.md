# SG-D3-D6-BODIES-FACTS-qubes-issues-11413: posted

- time: 2026-12-17T03:34:30Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/SG-D3-D6-BODIES-FACTS-qubes-issues-11413.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11413
- result: https://github.com/QubesOS/qubes-issues/issues/11413
- title: Btrfs installs have no LVM devices file, so a qube can block an LVM pool added later [sec:low]
- body sha256: 6333deaca8e72fd45f97306456e41fc0c85fe728db784dee9f70fed6f6e793c1

set the body of https://github.com/QubesOS/qubes-issues/issues/11413

Already done:
- PATCHed body
- logged with log_action.sh

style-check output:

    INFO title: 84 characters before the tag
    INFO words: 499 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 7: "is meant" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 9: "While the compromised qube runs, qubes in that pool" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 9: "be created" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 9: "be resized" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 31: "is used" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
