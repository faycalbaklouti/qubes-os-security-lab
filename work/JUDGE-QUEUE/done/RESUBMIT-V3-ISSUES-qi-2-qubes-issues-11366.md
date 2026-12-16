# RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366: posted

- time: 2026-12-16T07:21:54Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11366
- result: https://github.com/QubesOS/qubes-issues/issues/11366
- title: split-gpg2 lets a client qube sign with an RSA subkey by requesting decryption [sec:mid]
- body sha256: 5c14f853cd9b127a5a6f94368bfd8910596194126ad6d6c69aa94933d8fc9cf9

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11366

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 78 characters before the tag
    INFO words: 312 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "A compromised client qube allowed by policy to use split-gpg2" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S11 parenthetical: [high] line 11: "In the vault, create an RSA key with signing (`[S]`) and encryption..." -> keep one, move the rest out
    INFO W7 unclear_anaphora: [low] line 12: "It" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 17: "split-gpg2 refuses `SETKEY`/`PKDECRYPT` for a key that can't encryp..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
