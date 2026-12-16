# RESUBMIT-V3-Gizooyx-qubes-os-helper-2: posted

- time: 2026-12-16T07:20:12Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-Gizooyx-qubes-os-helper-2.json
- PR: https://github.com/Gizooyx/qubes-os-helper/pull/2
- body sha256: 0ed20156d42054b8d0abbb0c74ccfbbc9f26a74e510d5f88437a5431e17938b4
- new head: e297c88485faf7e4f9084b76ea2242ad6efdddf7

pushed signed e297c88485fa (tree cf56cba5ea1b) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head e297c88485faf7e4f9084b76ea2242ad6efdddf7, tree cf56cba5ea1b05585bf85f11b8e9682cb06c2303
- pushed e297c88485faf7e4f9084b76ea2242ad6efdddf7 to https://github.com/faycalbaklouti/qubes-os-helper.git branch fix/harden-tar-copy-and-formula-names (lease ddc2c72b49029fa0d15bf046dc3d1365103b48a4)
- PATCHed body, title
- logged with log_action.sh: pushed signed e297c88485fa (tree cf56cba5ea1b) and set the body and title

style-check output:

    INFO title: 53 characters before the tag
    INFO words: 299 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    WARN S11 parenthetical: [high] line 3: "Affected actions: File transfer (qube to dom0) and Salt formulas (D..." -> keep one, move the rest out
    INFO W7 unclear_anaphora: [low] line 8: "It" -> repeat the noun: `this check`, `the timer`
    WARN W5 intensifier: [high] line 9: "underscores" -> use the plain verb or adjective
    INFO W7 unclear_anaphora: [low] line 11: "It" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 2 warnings
