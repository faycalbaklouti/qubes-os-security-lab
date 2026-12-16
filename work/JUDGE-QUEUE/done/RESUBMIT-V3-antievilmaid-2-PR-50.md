# RESUBMIT-V3-antievilmaid-2-PR-50: posted

- time: 2026-12-16T09:06:20Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-antievilmaid-2-PR-50.json
- PR: https://github.com/QubesOS/qubes-antievilmaid/pull/50
- body sha256: dc52ceecb978b0b3f94809a13e46d19cf1f1d02313b1ec0b152feb38ef29c1ed
- new head: dbf9ad04d074e6393ce43d8658473c73812d0fe5

pushed signed dbf9ad04d074 (tree 448417784ed0) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head dbf9ad04d074e6393ce43d8658473c73812d0fe5, tree 448417784ed0aec99668919ade69992e9e74c1d7
- pushed dbf9ad04d074e6393ce43d8658473c73812d0fe5 to https://github.com/faycalbaklouti/qubes-antievilmaid.git branch grub-version-sort (lease ab6385a0481355ea407110dae1e6c7e63f8cd2d7)
- PATCHed body
- logged with log_action.sh: pushed signed dbf9ad04d074 (tree 448417784ed0) and set the body

style-check output:

    INFO title: 46 characters before the tag
    WARN lead: the first sentence names code: 'On R4.4 with anti-evil-maid installed, `grub2-mkconfig` warns on every'
    INFO words: 137 visible words; QubesOS/qubes-antievilmaid non-empty merged PRs: median 16, p75 38, p90 69; reference 80 typical, 100 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "On R4.4 with anti-evil-maid installed," -> lead with the main clause (what breaks or what changes), then the condition
    INFO S2 heavy_subject: [low] line 3: "Menu order changes only for names Qubes packages don't install:" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W8 vague_quantifier: [low] line 3: "multiple" -> give the number if it is known
    result: 0 failures, 2 warnings
