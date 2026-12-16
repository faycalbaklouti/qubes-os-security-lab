# RESUBMIT-V3-core-agent-windows-PR-20-body: posted

- time: 2026-12-16T11:36:32Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-windows-PR-20-body.json
- PR: https://github.com/QubesOS/qubes-core-agent-windows/pull/20
- body sha256: 5560fd7578a01bfec0e7de4c2a7d5206f1de15f9ba767116b31453ebb4248a07

set the body

Already done:
- PATCHed body
- logged with log_action.sh: set the body

style-check output:

    INFO title: 55 characters before the tag
    WARN lead: the first sentence names code: 'A compromised qube allowed by qrexec policy to call `qubes.OpenURL` on'
    INFO words: 244 visible words; QubesOS/qubes-core-agent-windows non-empty merged PRs: median 10, p75 17, p90 56; reference 70 typical, 100 long (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "I showed this with NUL-terminated requests naming `calc.exe` and `c..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 5: "It accepts only the schemes allowed on Linux (`http://`, `https://`..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 3 warnings
