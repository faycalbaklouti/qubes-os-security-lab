# REBASE-RUSTVMM1-20261221-PR-1: posted

- time: 2026-12-21T00:46:32Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REBASE-RUSTVMM1-20261221-PR-1.json
- PR: https://github.com/QubesOS/rust-vmm/pull/1
- body sha256: 5ba73c902c955783971da1c736693524aaa02cd67410c887cb176ce0bfb7d295
- new head: 9789b8b7007a6efacb1d8a2043f43cf17577d5c5

pushed signed 9789b8b7007a (tree 89aaaeca2d67) and set the body

Already done:
- rebuilt 7 signed commit(s) locally, head 9789b8b7007a6efacb1d8a2043f43cf17577d5c5, tree 89aaaeca2d67d61d4faca5dd14f0fc25e06337c8
- pushed 9789b8b7007a6efacb1d8a2043f43cf17577d5c5 to https://github.com/faycalbaklouti/rust-vmm.git branch fix/vm-memory-lazy-xen-grant-safety (lease 24561f8863cdd45d85bf84302314bad07f892ed3)
- PATCHed body
- logged with log_action.sh: pushed signed 9789b8b7007a (tree 89aaaeca2d67) and set the body

style-check output:

    INFO title: 54 characters before the tag
    WARN lead: the first sentence names code: 'With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, a lazy region has no host'
    INFO words: 227 visible words; no length reference for QubesOS/rust-vmm (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W11 identifier_density: [high] line 3: "`get_atomic_ref()`, `aligned_as_ref()` and `aligned_as_mut()` retur..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 62: "Written with AI assistance: AI models found the bugs, wrote the pat..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 62: ";" -> end the sentence at the semicolon
    result: 0 failures, 5 warnings
