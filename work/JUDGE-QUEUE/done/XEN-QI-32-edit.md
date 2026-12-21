# XEN-QI-32-edit: posted

- time: 2026-12-21T09:49:45Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-32-edit.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11369
- result: https://github.com/QubesOS/qubes-issues/issues/11369
- title: Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:low]
- body sha256: 1455b5420f5aebacf3261b2b9acb3aae855e4df2a34afacdbee2a7d8bbc89795

set the body of https://github.com/QubesOS/qubes-issues/issues/11369

Already done:
- PATCHed body
- logged with log_action.sh

style-check output:

    INFO title: 73 characters before the tag
    INFO words: 706 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 8: "With `spec-ctrl=eager-fpu=1` on the Xen command line, none of 11,15..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 9: "With eager switching, none of 7,954,615,477 reads in 18 runs" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 14: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 37: "Turn on eager FPU switching by default in the R4.3 Xen" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 37: "Two got faster: the pinned qube-to-qube qrexec ping-pong by 2.6 to ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 44: "Users of AMD systems on R4.3 and of 12th-gen and later Intel hybrid..." -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
