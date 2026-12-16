# RESUBMIT-V3-gui-daemon-2-PR-201: posted

- time: 2026-12-16T10:04:20Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-gui-daemon-2-PR-201.json
- PR: https://github.com/QubesOS/qubes-gui-daemon/pull/201
- body sha256: 517c170369fe47c8b99ca2e44e5a2f0e1fe10f7fa4341a22c5a00c1e65e6642a
- new head: 3ff5bfcc27134a9ae412d931b5135a3663c1c278

pushed signed 3ff5bfcc2713 (tree ad887d7d2464) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 3ff5bfcc27134a9ae412d931b5135a3663c1c278, tree ad887d7d2464b44082eb40e3e6312a4f45a7b07f
- pushed 3ff5bfcc27134a9ae412d931b5135a3663c1c278 to https://github.com/faycalbaklouti/qubes-gui-daemon.git branch guid-xfce4-screensaver (lease deb2196a9b7acc65a1bc32ed3274e8e094440f5d)
- PATCHed body, title
- logged with log_action.sh: pushed signed 3ff5bfcc2713 (tree ad887d7d2464) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 252 visible words; QubesOS/qubes-gui-daemon non-empty merged PRs: median 24, p75 49, p90 98; reference 90 typical, 130 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A qube's override-redirect windows, such as menus and tooltips," -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 7: "Notifications drawn by dom0 through the default proxy" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 7: "are covered" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 49: "Written with AI assistance: A user reported the bug, and AI agents ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
