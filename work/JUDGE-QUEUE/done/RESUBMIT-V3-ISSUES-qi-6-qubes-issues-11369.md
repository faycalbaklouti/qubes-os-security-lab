# RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369: posted

- time: 2026-12-16T07:22:55Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11369
- result: https://github.com/QubesOS/qubes-issues/issues/11369
- title: Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]
- body sha256: 72d1e5448ec847c8418b4c72f341a083096a523d9ca576e12902de4fc7fd35a3

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11369

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 73 characters before the tag
    INFO words: 552 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 8: "With eager switching, none of 7,954,615,477 reads in 18 runs" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 13: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 36: "Turn on eager FPU switching by default in the R4.3 Xen" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 43: "Users of AMD systems on R4.3 and of 12th-gen and later Intel hybrid..." -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
