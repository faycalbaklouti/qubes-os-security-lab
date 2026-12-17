# RESUBMIT-V3-core-admin-1029-ben2-pr1029: posted

- time: 2026-12-17T20:04:44Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-ben2-pr1029.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1029
- body sha256: fb8b5c5903782951d2ebfd482556a112743dc8de7a46a81588f90fceea8c4ddf
- new head: 016c4090c83829c33b0c4dbebd00a228b5540b48

pushed signed 016c4090c838 (tree a5de6b3fc841) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head 016c4090c83829c33b0c4dbebd00a228b5540b48, tree a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc
- pushed 016c4090c83829c33b0c4dbebd00a228b5540b48 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/hvm-stubdom-netvm-change (lease 5d9c809f59a57f924d07349a27c15309374d53d5)
- PATCHed body, title
- logged with log_action.sh: pushed signed 016c4090c838 (tree a5de6b3fc841) and set the body and title

style-check output:

    INFO title: 36 characters before the tag
    INFO words: 270 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A running HVM that uses its emulated network card" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 3: "Untrusted software in an HVM that uses its emulated network card (n..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 7: "A Windows qube with the Qubes Windows Tools network driver" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 70: "Written with AI assistance: Claude Opus 5.5 wrote the tests and thi..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
