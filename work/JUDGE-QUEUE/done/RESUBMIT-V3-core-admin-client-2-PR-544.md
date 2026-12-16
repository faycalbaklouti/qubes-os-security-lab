# RESUBMIT-V3-core-admin-client-2-PR-544: posted

- time: 2026-12-16T09:43:36Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-client-2-PR-544.json
- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/544
- body sha256: 180b8746c275e2bf9fa1a19ffcb014611d3a4e5b4cdffa8ccf3a53870ea0dcfc
- new head: cd14c5f52132a6f4c77a5950fa37d0401dcdeb50

pushed signed cd14c5f52132 (tree 9b6534d2e73b) and set the body and title

Already done:
- rebuilt 3 signed commit(s) locally, head cd14c5f52132a6f4c77a5950fa37d0401dcdeb50, tree 9b6534d2e73bbbe617ddc56a038ec62ce7d42058
- pushed cd14c5f52132a6f4c77a5950fa37d0401dcdeb50 to https://github.com/faycalbaklouti/qubes-core-admin-client.git branch fix/qvm-start-daemon-audio-only-spawn (lease 9b36a8a3d863c0791b70cabcb91929a39e2519b4)
- PATCHed body, title
- logged with log_action.sh: pushed signed cd14c5f52132 (tree 9b6534d2e73b) and set the body and title

style-check output:

    INFO title: 53 characters before the tag
    INFO words: 153 visible words; QubesOS/qubes-core-admin-client non-empty merged PRs: median 23, p75 45, p90 88; reference 80 typical, 130 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Starting a qube that uses a separate audio qube" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO W3 light_verb: [low] line 3: "make the unnecessary call" -> use the verb the noun names (call)
    WARN S6 long_sentence: [high] line 32: "Written with AI assistance: a user reported the problem and its cau..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
