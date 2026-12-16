# REV-193-MARMAREK-A2-revision: posted

- time: 2026-12-16T09:17:32Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REV-193-MARMAREK-A2-revision.json
- PR: https://github.com/QubesOS/qubes-gui-daemon/pull/193
- body sha256: a905125cb9b7f58755eec135a0ee75eb0963d1d006df13a3d87a5f4ad07efde4
- new head: e8336df448c9f2ed1474299b3eebac77db263ecf

pushed signed e8336df448c9 (tree acc76afad3e9) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head e8336df448c9f2ed1474299b3eebac77db263ecf, tree acc76afad3e954f63625a59c3c0e0649288f4e60
- pushed e8336df448c9f2ed1474299b3eebac77db263ecf to https://github.com/faycalbaklouti/qubes-gui-daemon.git branch fix/keep-managed-windows-non-or (lease 63761e0a605abae5f6953e249faac4764a43d88d)
- PATCHed body, title
- logged with log_action.sh: pushed signed e8336df448c9 (tree acc76afad3e9) and set the body and title

style-check output:

    INFO title: 58 characters before the tag
    INFO words: 356 visible words; QubesOS/qubes-gui-daemon non-empty merged PRs: median 24, p75 49, p90 98; reference 90 typical, 130 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 3: "Moves of an override-redirect window bypass the window manager" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 5: "is mapped" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 5: "is framed" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "is still framed" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 9: "The pending flag stays set until the next map" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 9: "is managed" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 38: "Written with AI assistance: AI models found the bug by reading the ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
