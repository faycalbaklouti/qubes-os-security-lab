# RESUBMIT-V3-video-companion-2-PR-49: posted

- time: 2026-12-16T12:39:49Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-video-companion-2-PR-49.json
- PR: https://github.com/QubesOS/qubes-video-companion/pull/49
- body sha256: 329d0ed91e75bdfbe9a8c6a760d57eab26b93435416b656f8be7e8795b2a78fc
- new head: 5c0db562a804c4179f295d25685da487f265b71c

pushed signed 5c0db562a804 (tree 7d9f2b5ade4b) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 5c0db562a804c4179f295d25685da487f265b71c, tree 7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be
- pushed 5c0db562a804c4179f295d25685da487f265b71c to https://github.com/faycalbaklouti/qubes-video-companion.git branch fix/core3ext-qdb-hardening (lease 8cc65e2e89a6a01e84e127f322589a84a7e7016d)
- PATCHed body, title
- logged with log_action.sh: pushed signed 5c0db562a804 (tree 7d9f2b5ade4b) and set the body and title

style-check output:

    INFO title: 49 characters before the tag
    WARN lead: the first sentence names code: 'A webcam qube can make `qvm-device webcam list` in dom0 fail with "Fai'
    INFO words: 231 visible words; QubesOS/qubes-video-companion non-empty merged PRs: median 19, p75 39, p90 93; reference 70 typical, 130 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "is removed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is decoded" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "are treated" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "are ignored" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 5: "are decoded" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 57: "Written with AI assistance: AI models found the bug, wrote the fix,..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
