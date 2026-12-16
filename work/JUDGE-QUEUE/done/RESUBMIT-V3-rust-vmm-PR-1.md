# RESUBMIT-V3-rust-vmm-PR-1: posted

- time: 2026-12-16T11:48:05Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-rust-vmm-PR-1.json
- PR: https://github.com/QubesOS/rust-vmm/pull/1
- body sha256: fc665539930383f53bb476b97470d62f884c61a352d5b2e3bf2d7983c8f45bad
- new head: 58da88d8447234a34673b6c0f47a0a8b2623b6d4

pushed signed 58da88d84472 (tree 39d6c238565b) and set the body and title

Already done:
- rebuilt 7 signed commit(s) locally, head 58da88d8447234a34673b6c0f47a0a8b2623b6d4, tree 39d6c238565bd47029e57145c600ebc5c8ff3639
- pushed 58da88d8447234a34673b6c0f47a0a8b2623b6d4 to https://github.com/faycalbaklouti/rust-vmm.git branch fix/vm-memory-lazy-xen-grant-safety (lease 14af3454e61b36c5cc2005a609ba8d685ebde7d6)
- PATCHed body, title
- logged with log_action.sh: pushed signed 58da88d84472 (tree 39d6c238565b) and set the body and title

style-check output:

    INFO title: 54 characters before the tag
    WARN lead: the first sentence names code: 'With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, a lazy region has no host'
    INFO words: 207 visible words; no length reference for QubesOS/rust-vmm (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W11 identifier_density: [high] line 3: "`get_atomic_ref()`, `aligned_as_ref()` and `aligned_as_mut()` retur..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 3 warnings
