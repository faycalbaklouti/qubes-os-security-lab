# EXP-U52-ver-qubes-air-sshproxy-bypass: posted

- time: 2026-12-17T03:28:46Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U52-ver-qubes-air-sshproxy-bypass.json
- kind: new-issue
- target: https://github.com/slchris/qubes-air/issues/123
- result: https://github.com/slchris/qubes-air/issues/123
- title: Security: a remote-work qube can bypass local RemoteVM policy via the relay SSH service [sec:low]
- body sha256: 3e0154e0acb297bfc4327a9f32573e4e4fdbe0eea450171d4494f677e2963306

opened https://github.com/slchris/qubes-air/issues/123

Already done:
- opened https://github.com/slchris/qubes-air/issues/123
- logged with log_action.sh

style-check output:

    WARN title: issue titles carry no component prefix; maintainers set the C: label
    INFO title: 87 characters before the tag
    INFO words: 692 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "`唯一可信授权决策点 = 本地 dom0`](https://github.com/slchris/qubes-air/blob/0f..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 140: "Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neo..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
