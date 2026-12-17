# REBASE-GUI-DAEMON-201-20261217: posted

- time: 2026-12-17T17:00:40Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REBASE-GUI-DAEMON-201-20261217.json
- PR: https://github.com/QubesOS/qubes-gui-daemon/pull/201
- body sha256: d55ed9a7a43f508b4f7c60366eee29fc99307b3680191858b577a452266d151f
- new head: d17e88f6e854e406b22ed7af76486110b318df02

pushed signed d17e88f6e854 (tree 972b95cfc5d4) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head d17e88f6e854e406b22ed7af76486110b318df02, tree 972b95cfc5d430a80ad695a7662a637d977c19b9
- pushed d17e88f6e854e406b22ed7af76486110b318df02 to https://github.com/faycalbaklouti/qubes-gui-daemon.git branch guid-xfce4-screensaver (lease 3ff5bfcc27134a9ae412d931b5135a3663c1c278)
- PATCHed body
- logged with log_action.sh: pushed signed d17e88f6e854 (tree 972b95cfc5d4) and set the body

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 217 visible words; QubesOS/qubes-gui-daemon non-empty merged PRs: median 24, p75 49, p90 98; reference 90 typical, 130 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A qube's override-redirect windows, such as menus," -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 5: "isn't drawn" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 47: "Written with AI assistance: AI agents wrote the patch and this text..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
