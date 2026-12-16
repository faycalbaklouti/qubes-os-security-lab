# RESUBMIT-V3-ISSUES-other-3-rust-vmm-221: posted

- time: 2026-12-16T08:08:11Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-3-rust-vmm-221.json
- kind: issue-edit
- target: https://github.com/rust-vmm/rust-vmm/issues/221
- result: https://github.com/rust-vmm/rust-vmm/issues/221
- title: vm-memory: accessing lazy Xen grant mappings can crash the process [bug:mid]
- body sha256: a15d784d8bd98aea7af59a7ef291647b07262d6109e95cc10872201d8b90b8b0

set the body and title of https://github.com/rust-vmm/rust-vmm/issues/221

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    WARN title: issue titles carry no component prefix; maintainers set the C: label
    INFO title: 66 characters before the tag
    WARN lead: the first sentence names code: 'With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, grant pages are mapped on'
    INFO words: 293 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "are mapped" -> name the actor as subject: `qubesd removes the rule`
    INFO W8 vague_quantifier: [low] line 1: "Several" -> give the number if it is known
    WARN W11 identifier_density: [high] line 5: "`VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 6: "`get_host_address` returns `Ok(placeholder + offset)` instead of `E..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 8: "A vhost-user backend that maps guest memory" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 10: "a Fedora 44 guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6)" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 43: "Written with AI assistance: AI models found these bugs by code read..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 5 warnings
