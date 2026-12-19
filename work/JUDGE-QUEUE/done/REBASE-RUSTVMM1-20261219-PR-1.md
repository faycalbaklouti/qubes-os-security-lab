# REBASE-RUSTVMM1-20261219-PR-1: posted

- time: 2026-12-19T04:14:05Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REBASE-RUSTVMM1-20261219-PR-1.json
- PR: https://github.com/QubesOS/rust-vmm/pull/1
- body sha256: 5ba73c902c955783971da1c736693524aaa02cd67410c887cb176ce0bfb7d295
- new head: 24561f8863cdd45d85bf84302314bad07f892ed3

pushed signed 24561f8863cd (tree 39d6c238565b) and set the body

Already done:
- rebuilt 7 signed commit(s) locally, head 24561f8863cdd45d85bf84302314bad07f892ed3, tree 39d6c238565bd47029e57145c600ebc5c8ff3639
- pushed 24561f8863cdd45d85bf84302314bad07f892ed3 to https://github.com/faycalbaklouti/rust-vmm.git branch fix/vm-memory-lazy-xen-grant-safety (lease 58da88d8447234a34673b6c0f47a0a8b2623b6d4)
- PATCHed body
- logged with log_action.sh: pushed signed 24561f8863cd (tree 39d6c238565b) and set the body

style-check output:

    INFO title: 54 characters before the tag
    WARN lead: the first sentence names code: 'With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, a lazy region has no host'
    INFO words: 227 visible words; no length reference for QubesOS/rust-vmm (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W11 identifier_density: [high] line 3: "`get_atomic_ref()`, `aligned_as_ref()` and `aligned_as_mut()` retur..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 62: "Written with AI assistance: AI models found the bugs, wrote the pat..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 62: ";" -> end the sentence at the semicolon
    result: 0 failures, 5 warnings
