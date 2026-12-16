# RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376: posted

- time: 2026-12-16T07:23:26Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376.json
- kind: issue-edit
- target: https://github.com/QubesOS/qubes-issues/issues/11376
- result: https://github.com/QubesOS/qubes-issues/issues/11376
- title: A net qube keeps sending DNS queries from an open socket to the old server after a DNS change [bug:mid]
- body sha256: 9c4d9bd8155fd6a80a46ebc7a19c5c88a027107447353b6882edc4aa68de576d

set the body and title of https://github.com/QubesOS/qubes-issues/issues/11376

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 93 characters before the tag
    INFO words: 485 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S2 heavy_subject: [low] line 7: "Client queries on existing UDP sockets or TCP/53 connections" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 21: "the entry for 192.0.2.53 disappears and new packets" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 31: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 35: "The steps, script and full log of this run" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
