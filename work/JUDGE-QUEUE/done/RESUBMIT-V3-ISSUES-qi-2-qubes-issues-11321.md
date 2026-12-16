# RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321: posted

- time: 2026-12-16T09:05:54Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11321
- result: https://github.com/QubesOS/qubes-issues/issues/11321
- title: Existing connections survive a new firewall rule blocking a port range or ICMP [sec:mid]
- body sha256: 9656bd07c628fface3cf0af2dc87536fed694de065ca3d784471cc520fa4bdd5

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11321

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 78 characters before the tag
    INFO words: 301 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN W11 identifier_density: [high] line 3: "R4.3 (`qubes-core-agent-4.3.48` in `sys-firewall`), and the same co..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 7: "was refused" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 29: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 53: "The full log and the run with the fix" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 1 warnings
