# RESUBMIT-V3-gui-daemon-2-PR-195: posted

- time: 2026-12-16T09:48:52Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-gui-daemon-2-PR-195.json
- PR: https://github.com/QubesOS/qubes-gui-daemon/pull/195
- body sha256: a465322737e36068e848e2835803e635ddcbaa8dc2c1e8be4d0fa7ae5166639a
- new head: 0f748a000d5cd35e8fb35ac44f9aed75c9af7e2e

pushed signed 0f748a000d5c (tree 6b441e872beb) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 0f748a000d5cd35e8fb35ac44f9aed75c9af7e2e, tree 6b441e872bebee568b240fe0330a9d90d1b922a2
- pushed 0f748a000d5cd35e8fb35ac44f9aed75c9af7e2e to https://github.com/faycalbaklouti/qubes-gui-daemon.git branch fix/selinux-optional-qubes-var-run (lease 987b810bc7aa8b7aa70926595a5ee96979b6880c)
- PATCHed body
- logged with log_action.sh: pushed signed 0f748a000d5c (tree 6b441e872beb) and set the body

style-check output:

    INFO title: 48 characters before the tag
    WARN lead: the first sentence names code: 'Installing or upgrading `qubes-gui-daemon-selinux` in dom0 prints this'
    INFO words: 117 visible words; QubesOS/qubes-gui-daemon non-empty merged PRs: median 24, p75 49, p90 98; reference 90 typical, 130 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 8: "isn't installed" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 10: "Move the five `filetrans_pattern` rules for this type into an `opti..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
