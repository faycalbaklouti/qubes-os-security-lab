# RESUBMIT-V3-core-qrexec-2-PR-263: posted

- time: 2026-12-16T08:19:06Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-qrexec-2-PR-263.json
- PR: https://github.com/QubesOS/qubes-core-qrexec/pull/263
- body sha256: 25373321e3e7bb180669270d2bd38dbc0191dbd567d48f3ddd93632e0ce2d06a
- new head: b21d985c14713a1fe88fc6149beb3d53b4702e38

pushed signed b21d985c1471 (tree ce404c673990) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head b21d985c14713a1fe88fc6149beb3d53b4702e38, tree ce404c673990757b8aa7b1de00735face6451a8a
- pushed b21d985c14713a1fe88fc6149beb3d53b4702e38 to https://github.com/faycalbaklouti/qubes-core-qrexec.git branch fix/remotevm-transport-target (lease ff1fdbdfaf54db9a6678c319241a3709b1ee7045)
- PATCHed body
- logged with log_action.sh: pushed signed b21d985c1471 (tree ce404c673990) and set the body

style-check output:

    INFO title: 58 characters before the tag
    INFO words: 211 visible words; QubesOS/qubes-core-qrexec non-empty merged PRs: median 23, p75 50, p90 90; reference 80 typical, 120 long (information, never a gate)
    WARN W12 possessive: [high] line 1: "The caller's choice overrode the user's selection in the dom0 `ask`..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S2 heavy_subject: [low] line 1: "An explicit `deny` for the caller's target" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 dash_semicolon: [high] line 1: ";" -> end the sentence at the semicolon
    INFO S2 heavy_subject: [low] line 3: "`qvm-copy <file>` with a RemoteVM picked in the prompt" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 3: "is told" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 5: "`AllowResolution.execute()` now uses the resolved target's name ins..." -> keep one; turn the rest into `of` phrases or compounds
    result: 0 failures, 3 warnings
