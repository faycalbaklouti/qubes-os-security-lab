# RESUBMIT-V3-ISSUES-other-3-reply-128: posted

- time: 2026-12-16T13:30:33Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-3-reply-128.json
- kind: comment
- target: https://github.com/mirage/mirage-net-xen/issues/128
- result: https://github.com/mirage/mirage-net-xen/issues/128#issuecomment-7772386082
- body sha256: 60e27c1f580ca5bd8c19ee28c39cfd8bc73a6d62bec4596e308a2fffc90f39b4

posted the comment https://github.com/mirage/mirage-net-xen/issues/128#issuecomment-7772386082

Already done:
- posted https://github.com/mirage/mirage-net-xen/issues/128#issuecomment-7772386082
- logged with log_action.sh

style-check output:

    INFO words: 205 visible words; replies maintainers approved: median 13 words (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "Point 1: with shared-memory-ring 554881e the oversized RX batch and..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S11 parenthetical: [high] line 3: "Only an unknown TX response status still does: `TX.Response.read` r..." -> keep one, move the rest out
    WARN W11 identifier_density: [high] line 3: "Only an unknown TX response status still does: `TX.Response.read` r..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 4: "Point 2: on a grant copy failure, the backend replies ERROR for tha..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 4: "This" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 5: "`check_reply` matches DROPPED, NULL and ERROR and calls failwith ([..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 5: "This" -> repeat the noun: `this check`, `the timer`
    WARN S6 dash_semicolon: [high] line 9: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 9: ";" -> end the sentence at the semicolon
    result: 0 failures, 5 warnings
