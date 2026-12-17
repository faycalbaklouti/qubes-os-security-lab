# EXP-U52-ver-qubes-salt-config-grpcproxy-bypass: posted

- time: 2026-12-17T03:16:08Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U52-ver-qubes-salt-config-grpcproxy-bypass.json
- kind: new-issue
- target: https://github.com/slchris/qubes-salt-config/issues/98
- result: https://github.com/slchris/qubes-salt-config/issues/98
- title: Allowed callers can bypass RemoteVM policy via the relay gRPC service [sec:low]
- body sha256: c981d79d9e6733f7309ced0d09a256e310bcebb703d78eab0a317269289f0e4c

opened https://github.com/slchris/qubes-salt-config/issues/98

Already done:
- opened https://github.com/slchris/qubes-salt-config/issues/98
- logged with log_action.sh

style-check output:

    INFO title: 69 characters before the tag
    INFO words: 685 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 3: "isn't affected" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 306: "Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neo..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
