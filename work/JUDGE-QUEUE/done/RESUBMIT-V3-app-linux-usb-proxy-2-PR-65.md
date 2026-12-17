# RESUBMIT-V3-app-linux-usb-proxy-2-PR-65: posted

- time: 2026-12-17T20:12:51Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65.json
- PR: https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65
- body sha256: f235e660cf45b152746993203f1ff189c3f277e96f7ce9fda24913014eb775c3
- new head: c86fed600aa62be71ed0981930b30fb01da626c4

pushed signed c86fed600aa6 (tree 642897d89227) and set the body

Already done:
- rebuilt 3 signed commit(s) locally, head c86fed600aa62be71ed0981930b30fb01da626c4, tree 642897d892276198766e2c2bbf492238a79b32f6
- pushed c86fed600aa62be71ed0981930b30fb01da626c4 to https://github.com/faycalbaklouti/qubes-app-linux-usb-proxy.git branch fix/attached-device-backend-port (lease 227e4adc95eee1a292a3d31cfb4ed9e96c27f78a)
- PATCHed body
- logged with log_action.sh: pushed signed c86fed600aa6 (tree 642897d89227) and set the body

style-check output:

    INFO title: 44 characters before the tag
    INFO words: 225 visible words; QubesOS/qubes-app-linux-usb-proxy non-empty merged PRs: median 20, p75 34, p90 75; reference 70 typical, 110 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 5: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 6: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 10: "A second attach or detach of a port" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 10: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 11: "Restore fbe494a with the correct backend in the listed Port" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 11: "be reverted" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
