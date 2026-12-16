# RESUBMIT-V3-app-linux-split-gpg2-PR-43: posted

- time: 2026-12-16T03:12:25Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-app-linux-split-gpg2-PR-43.json
- PR: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
- body sha256: b799bfe59f52bea8ef2ce449746d5d5729534aac389e1fd9b6fe1dbe8a5d38ce
- new head: ec918f1642d786442e52e5975a54739402d6a650

pushed signed ec918f1642d7 (tree cebb9a7ef9a8) and set the body and title

Already done:
- rebuilt 3 signed commit(s) locally, head ec918f1642d786442e52e5975a54739402d6a650, tree cebb9a7ef9a86da0a785fa02c7d4e98b763c670d
- pushed ec918f1642d786442e52e5975a54739402d6a650 to https://github.com/faycalbaklouti/qubes-app-linux-split-gpg2.git branch fix/enforce-openpgp-key-usage (lease e1983c03b8c3d1dfc2d233dc1d00a394dade4d02)
- PATCHed body, title
- logged with log_action.sh: pushed signed ec918f1642d7 (tree cebb9a7ef9a8) and set the body and title

style-check output:

    INFO title: 48 characters before the tag
    WARN lead: the first sentence names code: 'A client qube allowed by qrexec policy to call `qubes.Gpg2`, for examp'
    INFO words: 245 visible words; QubesOS/qubes-app-linux-split-gpg2 non-empty merged PRs: median 23, p75 30, p90 45; reference 60 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A client qube allowed by qrexec policy to call `qubes.Gpg2`, for ex..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 3: "is shown" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 5: "PKSIGN requires `s`, `c` or `a`." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
