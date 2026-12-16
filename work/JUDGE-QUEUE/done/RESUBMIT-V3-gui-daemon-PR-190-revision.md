# RESUBMIT-V3-gui-daemon-PR-190-revision: posted

- time: 2026-12-16T10:04:45Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-gui-daemon-PR-190-revision.json
- PR: https://github.com/QubesOS/qubes-gui-daemon/pull/190
- body sha256: 57f8d08f14f6e5df12f9088f1e451cfdf5b0fe5c7257e3e0b358faa4251d6687
- new head: a3b86af8859ab407d095bfbf90b1047ea02744bc

pushed signed a3b86af8859a (tree c1befca76dec) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head a3b86af8859ab407d095bfbf90b1047ea02744bc, tree c1befca76decfd4527265f5349873d4be543a8ee
- pushed a3b86af8859ab407d095bfbf90b1047ea02744bc to https://github.com/faycalbaklouti/qubes-gui-daemon.git branch fix/double-buffer-image-max (lease f14872854767c358e0fd8c4f3e67f612cc1d06ae)
- PATCHed body
- logged with log_action.sh: pushed signed a3b86af8859a (tree c1befca76dec) and set the body

style-check output:

    INFO title: 57 characters before the tag
    INFO words: 157 visible words; QubesOS/qubes-gui-daemon non-empty merged PRs: median 24, p75 49, p90 98; reference 90 typical, 130 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Pasting an image larger than about 10 MB into a qube" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "stay gone" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 1: "is affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
